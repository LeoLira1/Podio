import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controle.dart';
import '../modelo.dart';
import '../podio/calendario.dart' show nomeDoMes;
import '../podio/cenas.dart';
import '../podio/desenhos.dart';
import '../podio/escalada.dart';
import '../podio/montanha.dart' show Cenario, degrausTopo;
import 'pecas.dart';

/// Botão "Escalada", igual no celular e na TV.
class BotaoEscalada extends StatelessWidget {
  const BotaoEscalada({super.key});

  @override
  Widget build(BuildContext context) => Botao(
    altura: 64,
    aoTocar: () => abrirEscalada(context),
    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icone('montanha', lado: 28, cor: amarelo),
      vao,
      Text('Escalada', style: TextStyle(fontSize: 20)),
    ]),
  );
}

void abrirEscalada(BuildContext context) => abrir<void>(context, const EscaladaTela());

/// A montanha do mês. Fica ao vivo e mostra só o que acontece de novo; o filme
/// repete o mês desde o dia 1.
class EscaladaTela extends StatefulWidget {
  const EscaladaTela({super.key, this.de, this.sozinha = false});

  /// Mostra a subida desta posição até a de agora.
  final Escalada? de;

  /// Aberta pelo app, e não pela pessoa: mostra a novidade e volta sozinha.
  final bool sozinha;

  /// Na TV, o mínimo na tela. No celular, volta logo que a sequência acaba.
  static const tempoSozinha = 12.0;

  /// Sequência mais comprida no celular, em segundos.
  static const tempoCelular = 14.0;

  @override
  State<EscaladaTela> createState() => _EscaladaTelaState();
}

enum _Modo { espera, aoVivo, novidade, filme }

class _EscaladaTelaState extends State<EscaladaTela> with SingleTickerProviderStateMixin {
  late final Controle _c = Escopo.ler(context);
  final _motor = MotorEscalada();
  late final Ticker _ticker = createTicker(_quadro);
  Duration _antes = Duration.zero;
  var _modo = _Modo.espera;
  bool _pausado = false, _dica = false, _deitado = false;

  /// No celular, fecha sozinha quando a sequência terminar.
  late bool _fecha = widget.sozinha && !_c.tv;

  /// Está passando a festa do mês que acabou.
  bool _mesPassado = false;

  /// O que está na montanha agora.
  Escalada? _atual;
  Timer? _volta, _someDica;

  @override
  void initState() {
    super.initState();
    if (!_c.tv) SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    _motor.aoTerminar = _acabou;
    Cenario.unico.preparar().then((_) {
      if (mounted) setState(() {});
    });
    _c.addListener(_recebeu);
    _comecar();
    unawaited(_c.abrirEscalada());
    if (_c.tv && !widget.sozinha) {
      _dica = true;
      _someDica = Timer(const Duration(seconds: 6), () => setState(() => _dica = false));
    }
  }

  @override
  void dispose() {
    _c.removeListener(_recebeu);
    _volta?.cancel();
    _someDica?.cancel();
    _ticker.dispose();
    _motor.dispose();
    if (!_c.tv) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      if (_deitado) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  void _quadro(Duration agora) {
    final dt = (agora - _antes).inMicroseconds / 1e6;
    _antes = agora;
    // Um engasgo não faz o filme pular.
    _motor.passo(math.min(dt, .05));
  }

  void _rodar(bool v) {
    _pausado = !v;
    if (v && !_ticker.isActive) {
      _antes = Duration.zero;
      _ticker.start();
    } else if (!v) {
      _ticker.stop();
    }
  }

  // ------------------------------------------------------------- o que mostrar

  void _comecar() {
    final e = _c.escalada();
    if (e == null) return;
    _atual = e;
    _c.viuMontanha(e);
    final vitoriaNova = _c.vitoriaNova;
    _c.viuSubida();
    if (vitoriaNova != null && vitoriaNova.mes != e.mes) {
      // O mês virou: primeiro a festa do mês que acabou.
      _c.viuVitoria();
      _mesPassado = true;
      _modo = _Modo.novidade;
      _motor.posicao(vitoria(vitoriaNova), estrelas: _estrelas(vitoriaNova));
    } else if (widget.de case final de?) {
      _mostrar(de, e, inicio: true);
    } else if (vitoriaNova != null) {
      _c.viuVitoria();
      _modo = _Modo.novidade;
      _motor.posicao(vitoria(e), estrelas: _estrelas(e));
    } else {
      _aoVivo(e);
    }
    if (_fecha && _modo == _Modo.aoVivo) _fechar();
    if (widget.sozinha && _c.tv) {
      final tempo = math.max(EscaladaTela.tempoSozinha, (_modo == _Modo.novidade ? _motor.duracao : 0) + 2);
      _voltar(tempo.toDouble());
    }
    _rodar(true);
  }

  void _voltar(double segundos) {
    _volta?.cancel();
    _volta = Timer(Duration(milliseconds: (segundos * 1000).round()), () {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop();
    });
  }

  /// Um instante parado no fim, para dar tempo de olhar.
  void _fechar() => _voltar(1);

  /// A pessoa mexeu na montanha ou no filme: quem manda agora é ela.
  void _ficar() {
    _fecha = false;
    _volta?.cancel();
  }

  static Map<String, int> _estrelas(Escalada e) => {for (final p in e.jogam) p: e.estrelas(p)};

  void _aoVivo(Escalada e) {
    _modo = _Modo.aoVivo;
    _motor.posicao([aoVivo(e)], estrelas: _estrelas(e));
  }

  /// Mostra só o que mudou de [de] para [e].
  void _mostrar(Escalada de, Escalada e, {bool inicio = false, double limite = EscaladaTela.tempoCelular}) {
    var novas = novidades(de, e);
    if (e.vencedor != null && _c.vitoriaNova?.mes == e.mes) {
      _c.viuVitoria();
      novas.addAll(vitoria(e));
    }
    if (_fecha) novas = resumir(novas, limite - 1.4);
    _atual = e;
    _c.viuMontanha(e);
    if (de.mes != e.mes || novas.isEmpty && inicio) return _aoVivo(e);
    _modo = novas.isEmpty ? _Modo.aoVivo : _Modo.novidade;
    // As estrelas novas entram no painel durante a cena delas.
    final estrelas = _estrelas(e);
    for (final p in novas.expand((c) => c.estrelas)) {
      estrelas[p] = estrelas[p]! - 1;
    }
    if (inicio) {
      _motor.posicao([aoVivo(de, dura: 1.4), ...novas], estrelas: estrelas);
    } else {
      _motor.continuar(novas.isEmpty ? [aoVivo(e)] : novas, estrelas: estrelas);
    }
  }

  void _recebeu() {
    if (!mounted) return;
    if (_modo == _Modo.espera) {
      _comecar();
      setState(() {});
    } else if (_modo == _Modo.aoVivo) {
      _acabou();
    }
  }

  /// Fim de uma novidade ou do filme: confere se chegou algo e fica ao vivo.
  void _acabou() {
    if (_fecha) {
      if (_volta != null) return;
      final atual = _atual!, de = widget.de;
      setState(() {
        if (_mesPassado && de != null && de.mes == atual.mes && de.subiuAte(atual)) {
          // Depois da festa do mês que acabou, o que já aconteceu no novo.
          _mesPassado = false;
          _mostrar(de, atual, inicio: true, limite: 4);
        } else {
          _modo = _Modo.aoVivo;
          (_mesPassado ? _motor.posicao : _motor.continuar)([aoVivo(atual)], estrelas: _estrelas(atual));
          _mesPassado = false;
        }
        if (_modo == _Modo.aoVivo) _fechar();
      });
      return;
    }
    final novo = _c.escalada(), atual = _atual!;
    if (novo != null && !identical(novo, atual) && !_mesPassado) {
      setState(() => _mostrar(atual, novo));
      _c.viuSubida();
    } else if (_modo != _Modo.aoVivo) {
      setState(() {
        _modo = _Modo.aoVivo;
        // Depois da festa do mês passado, a montanha recomeça do zero.
        (_mesPassado ? _motor.posicao : _motor.continuar)([aoVivo(atual)], estrelas: _estrelas(atual));
        _mesPassado = false;
      });
    }
  }

  /// Começa o filme do mês; de novo, pausa ou continua.
  void _filme() {
    if (_atual == null) return;
    _ficar();
    setState(() {
      _dica = false;
      _mesPassado = false;
      if (_modo == _Modo.filme) {
        _rodar(_pausado);
      } else {
        _modo = _Modo.filme;
        _motor.filme(filmeDoMes(_atual!));
        _rodar(true);
      }
    });
  }

  KeyEventResult _tecla(FocusNode _, KeyEvent e) {
    final k = e.logicalKey;
    final ok = {LogicalKeyboardKey.select, LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter, LogicalKeyboardKey.gameButtonA, LogicalKeyboardKey.mediaPlayPause}.contains(k);
    final seta = {LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight}.contains(k);
    if (!ok && !seta) return KeyEventResult.ignored;
    _ficar(); // alguém pegou o controle
    if (ok && e is KeyDownEvent) _filme();
    return KeyEventResult.handled;
  }

  // -------------------------------------------------------------------- telas

  Widget _cena() => AspectRatio(aspectRatio: 16 / 9, child: _desenho());

  Widget _desenho() => _modo == _Modo.espera
        ? Center(child: Texto(_c.mesFalhou('esc_${_c.mesAtual}') ? 'Sem internet. A Escalada ainda\nnão foi salva neste aparelho.' : 'Buscando os dados...'))
        : Semantics(
            label: 'Escalada do mês. ${[for (final id in [..._atual!.jogam, 'sofa']) '${nomes[id]}, ${plural(_atual!.degraus[id]!, 'degrau', 'degraus')}'].join('. ')}.',
            child: Stack(fit: StackFit.expand, children: [
              RepaintBoundary(child: CustomPaint(painter: PintorEscalada(_motor, Cenario.unico), willChange: true)),
              if (_pausado) const Center(child: _Selo('Pausado')),
              if (_dica && _modo == _Modo.aoVivo) const Align(alignment: Alignment(0, .94), child: _Selo('Aperte OK para ver o filme do mês')),
            ]),
          );

  @override
  Widget build(BuildContext context) {
    Escopo.de(context);
    if (_c.tv) {
      return Scaffold(
        backgroundColor: fundo,
        body: EsperaLonga(child: Focus(autofocus: true, onKeyEvent: _tecla, child: Center(child: _cena()))),
      );
    }
    final deitado = MediaQuery.orientationOf(context) == Orientation.landscape;
    if (deitado != _deitado) {
      _deitado = deitado;
      SystemChrome.setEnabledSystemUIMode(deitado ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    }
    if (deitado) {
      return Scaffold(backgroundColor: Colors.black, body: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _filme, child: Center(child: _cena())));
    }
    final e = _atual;
    return Scaffold(
      backgroundColor: fundo,
      body: SafeArea(
        child: Column(children: [
          Row(children: [
            IconButton(tooltip: 'Voltar', onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back, color: claro)),
            Expanded(child: Text(e == null ? 'Escalada' : 'Escalada de ${nomeDoMes(e.mes).split(' ').first.toLowerCase()}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: claro))),
            const SizedBox(width: 48),
          ]),
          // A montanha ocupa todo o espaço que sobra; em tela baixa, fica em 16:9 e rola.
          Expanded(
            child: LayoutBuilder(
              builder: (context, area) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: area.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Expanded(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: area.maxWidth * 9 / 16),
                          child: Listener(onPointerDown: (_) => _ficar(), child: _desenho()),
                        ),
                      ),
                      if (e != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Botao.texto(_modo != _Modo.filme ? 'Ver o filme do mês' : _pausado ? 'Continuar o filme' : 'Pausar o filme', cor: verde, aoTocar: _filme),
                            vao,
                            _Placar(e),
                            vao,
                            _Topo(e),
                            const Texto('Deite o celular para ver em tela cheia.', tamanho: 14),
                          ]),
                        ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Selo extends StatelessWidget {
  const _Selo(this.t);

  final String t;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
    decoration: BoxDecoration(color: const Color.fromRGBO(20, 18, 66, .88), borderRadius: BorderRadius.circular(24)),
    child: Text(t, style: const TextStyle(fontSize: 20, color: claro)),
  );
}

/// Degraus e estrelas de cada um.
class _Placar extends StatelessWidget {
  const _Placar(this.e);

  final Escalada e;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    for (final id in [...e.jogam, 'sofa'])
      Expanded(
        child: Column(children: [
          Avatar(id, faltas: faltasDoAvatar(context, id), lado: 64),
          Text('${e.degraus[id]}', style: const TextStyle(fontSize: 32, height: 1.2, fontWeight: FontWeight.w500, color: claro)),
          Text(e.degraus[id] == 1 ? 'degrau' : 'degraus', style: const TextStyle(fontSize: 15, color: apagado)),
          if (id != 'sofa') Text(plural(e.estrelas(id), 'estrela', 'estrelas'), style: const TextStyle(fontSize: 15, color: amarelo)),
        ]),
      ),
  ]);
}

/// O prêmio do topo e, quando houver, quem venceu.
class _Topo extends StatelessWidget {
  const _Topo(this.e);

  final Escalada e;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(color: cinza, borderRadius: BorderRadius.circular(10)),
    child: Row(children: [
      const SizedBox(width: 62, child: Text('Topo', style: TextStyle(fontSize: 18, color: amarelo))),
      Expanded(child: Text(e.premio(degrausTopo), style: const TextStyle(fontSize: 17, color: claro))),
      ConstrainedBox(constraints: const BoxConstraints(maxWidth: 110), child: Text(juntar(vencedores(e.vencedor)), textAlign: TextAlign.right, style: const TextStyle(fontSize: 15, color: Color(0xFF9FE1CB)))),
    ]),
  );
}

/// Bandeira do vencedor do mês, com a cor dele.
class Bandeira extends StatelessWidget {
  const Bandeira(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(26, 32), painter: _PintorBandeira(corDaBandeira[id]!));
}

class _PintorBandeira extends CustomPainter {
  const _PintorBandeira(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(const Offset(4, 2), const Offset(4, 31), Paint()..color = const Color(0xFFEDE7FF)..strokeWidth = 2.5..strokeCap = StrokeCap.round);
    canvas.drawPath(Path()..moveTo(5, 3)..quadraticBezierTo(12, 0, 25, 4)..lineTo(25, 17)..quadraticBezierTo(12, 13, 5, 16)..close(), Paint()..color = cor);
  }

  @override
  bool shouldRepaint(_PintorBandeira o) => o.cor != cor;
}
