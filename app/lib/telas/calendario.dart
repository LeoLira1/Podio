import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controle.dart';
import '../demo.dart';
import '../modelo.dart';
import '../podio/calendario.dart';
import '../podio/desenhos.dart';
import 'pecas.dart';

/// Botão "Calendário", igual no celular e na TV.
class BotaoCalendario extends StatelessWidget {
  const BotaoCalendario({super.key});

  @override
  Widget build(BuildContext context) => Botao(
    altura: 64,
    aoTocar: () => abrirCalendario(context),
    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icone('calendario', lado: 28, cor: amarelo),
      vao,
      Text('Calendário', style: TextStyle(fontSize: 20)),
    ]),
  );
}

void abrirCalendario(BuildContext context) => abrir<void>(context, const CalendarioTela());

/// O mês de todos. No celular troca de mês arrastando ou pelas setas do topo;
/// na TV, tudo pelas setas do controle.
class CalendarioTela extends StatefulWidget {
  const CalendarioTela({super.key});

  @override
  State<CalendarioTela> createState() => _CalendarioTelaState();
}

class _CalendarioTelaState extends State<CalendarioTela> {
  late final Controle _c = Escopo.ler(context);
  late String _mes = _c.mesAtual;
  late int _foco = int.parse((_c.demo ? hojeDemo : _c.hoje).substring(8));

  /// Página 0 = mês mais novo ao abrir; as seguintes vão para o passado.
  late String _ultimo = _mes;
  final _paginas = PageController();

  @override
  void initState() {
    super.initState();
    unawaited(_c.abrirMes(_mes));
  }

  @override
  void dispose() {
    unawaited(_c.abrirMes(null));
    _paginas.dispose();
    super.dispose();
  }

  bool _existe(String mes) => mes.compareTo(_c.primeiroMes) >= 0 && mes.compareTo(_c.mesAtual) <= 0;

  void _mostrar(String mes) {
    setState(() => _mes = mes);
    unawaited(_c.abrirMes(mes));
  }

  /// Muda [n] meses, se esse mês existir.
  bool _mudar(int n) {
    final novo = somarMes(_mes, n);
    if (!_existe(novo)) return false;
    if (_c.tv) {
      _mostrar(novo);
    } else {
      final d = const Duration(milliseconds: 250);
      n < 0 ? _paginas.nextPage(duration: d, curve: Curves.easeOut) : _paginas.previousPage(duration: d, curve: Curves.easeOut);
    }
    return true;
  }

  void _andar(int passo) {
    final total = diasNoMes(_mes);
    final alvo = _foco + passo;
    if (alvo >= 1 && alvo <= total) {
      setState(() => _foco = alvo);
    } else if (alvo > total) {
      if (_mudar(1)) _foco = alvo - total;
    } else if (passo == -7) {
      setState(() => _foco = 0); // sobe para o título
    } else if (_mudar(-1)) {
      _foco = diasNoMes(_mes);
    }
  }

  KeyEventResult _tecla(FocusNode _, KeyEvent e) {
    final passo = {
      LogicalKeyboardKey.arrowLeft: -1, LogicalKeyboardKey.arrowRight: 1,
      LogicalKeyboardKey.arrowUp: -7, LogicalKeyboardKey.arrowDown: 7,
    }[e.logicalKey];
    final ok = {LogicalKeyboardKey.select, LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter, LogicalKeyboardKey.gameButtonA}.contains(e.logicalKey);
    if (passo == null && !ok) return KeyEventResult.ignored;
    if (e is KeyUpEvent) return KeyEventResult.handled;
    if (ok) {
      if (e is KeyDownEvent && _foco > 0) _abrirDia(_mes, _foco);
    } else if (_foco > 0) {
      _andar(passo!);
    } else if (passo == 7) {
      setState(() => _foco = 1);
    } else if (passo!.abs() == 1) {
      _mudar(passo);
    }
    return KeyEventResult.handled;
  }

  void _abrirDia(String mes, int dia) {
    final dados = _c.calendario(mes);
    if (dados == null) return;
    showDialog<void>(context: context, builder: (_) => EsperaLonga(child: _Quadro(dados.dias[dia - 1], dados.jogam, hoje: _c.demo ? hojeDemo : _c.hoje, tv: _c.tv)));
  }

  static List<String> _jogam(Controle c, String mes) => c.calendario(mes)?.jogam ?? c.estado?.jogam ?? pessoas;

  Widget _desenho(Controle c, String mes, double largura) {
    final dados = c.calendario(mes);
    final jogam = _jogam(c, mes), m = MedidasCalendario(mes, quantos: jogam.length);
    final escala = largura / MedidasCalendario.largura;
    String resumo(String p) => '${nomes[p]}: ${dados!.faltas(p)} faltas, ${dados.treinos(p)} treinos, ${dados.estrelas(p)} estrelas';
    return Semantics(
      container: true,
      label: '${nomeDoMes(mes)}. ${dados == null ? '' : '${dados.jogam.map(resumo).join('. ')}.'}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: c.tv ? null : (d) {
          final p = d.localPosition / escala;
          if (p.dy < 51) {
            if (p.dx < 90) _mudar(-1);
            if (p.dx > 270) _mudar(1);
          } else if (m.diaEm(p) case final dia?) {
            _abrirDia(mes, dia);
          }
        },
        child: Stack(alignment: Alignment.center, children: [
          c.tv
              ? CustomPaint(size: Size.infinite, painter: PintorCalendarioTv(mes, dados, foco: _foco, jogam: jogam))
              : CustomPaint(size: m.tamanho * escala, painter: PintorCalendario(mes, dados, jogam: jogam)),
          if (dados == null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(12)),
              child: Texto(c.mesFalhou(mes) ? 'Sem internet. Este mês ainda\nnão foi salvo neste aparelho.' : 'Buscando os dados...', cor: claro),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Escopo.de(context);
    if (c.tv) {
      return Scaffold(
        backgroundColor: fundo,
        body: EsperaLonga(
          child: Focus(
            autofocus: true,
            onKeyEvent: _tecla,
            child: Center(
              child: AspectRatio(aspectRatio: MedidasCalendarioTv.tamanho.aspectRatio, child: LayoutBuilder(builder: (context, l) => _desenho(c, _mes, l.maxWidth))),
            ),
          ),
        ),
      );
    }
    if (c.mesAtual != _ultimo && c.mesAtual.compareTo(_ultimo) > 0) {
      // O mês virou com a tela aberta: uma página nova entra no começo.
      final pagina = _paginas.hasClients ? _paginas.page!.round() : 0;
      _ultimo = c.mesAtual;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _paginas.hasClients) _paginas.jumpToPage(pagina + 1);
      });
    }
    var quantos = 1;
    while (somarMes(_ultimo, -quantos).compareTo(c.primeiroMes) >= 0) {
      quantos++;
    }
    return Scaffold(
      backgroundColor: fundo,
      body: SafeArea(
        child: PageView.builder(
          controller: _paginas,
          reverse: true,
          itemCount: quantos,
          onPageChanged: (i) => _mostrar(somarMes(_ultimo, -i)),
          // Preso em cima, para as setas não mudarem de lugar de um mês para o outro.
          itemBuilder: (context, i) => Align(
            alignment: Alignment.topCenter,
            child: LayoutBuilder(builder: (context, l) {
              // Encolhe o que for preciso para o mês caber sem rolar.
              final mes = somarMes(_ultimo, -i), m = MedidasCalendario(mes, quantos: _jogam(c, mes).length).tamanho;
              return _desenho(c, mes, [l.maxWidth, 560.0, l.maxHeight * m.width / m.height].reduce(math.min));
            }),
          ),
        ),
      ),
    );
  }
}

/// O que cada um fez no dia, e o desafio, se houver.
class _Quadro extends StatelessWidget {
  const _Quadro(this.dia, this.jogam, {required this.hoje, required this.tv});

  final Map<String, dynamic> dia;
  final List<String> jogam;
  final String hoje;
  final bool tv;

  static const _dias = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];

  @override
  Widget build(BuildContext context) {
    final data = dia['data'] as String;
    final [a, m, d] = data.split('-');
    final fonte = tv ? 24.0 : 19.0;
    String fez(String s) => switch (s) {
      'treino' => 'Treino',
      'bonus' => 'Treino bônus',
      'falta' => 'Falta',
      'doente' => 'Doente',
      'viagem' => 'Viagem',
      'folga' => 'Descanso',
      'preguica' => 'Preguiça',
      _ => data == hoje ? 'Ainda sem marcação' : data.compareTo(hoje) > 0 ? 'Ainda vai chegar' : 'Antes do primeiro uso',
    };
    return Dialog(
      backgroundColor: const Color(0xFF1F222B),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: tv ? 560 : 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Texto('${_dias[DateTime.parse(data).weekday - 1]}, $d/$m/$a', tamanho: fonte + 2, cor: claro),
            if (dia['feriado'] case final String nome) Texto(nome, tamanho: fonte, cor: amarelo),
            vao,
            for (final p in jogam)
              Builder(builder: (context) {
                final s = dia[p] as String;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: switch (s) { 'falta' => const Color(0xFFE24B4A), 'bonus' => const Color(0xFF633806), 'treino' => participante(p).treino.$1, _ => cinza },
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(children: [
                    Icone(iconeDoDia(s), lado: 28, cor: Colors.white),
                    vao,
                    Expanded(child: Text('${nomes[p]}: ${fez(s)}', style: TextStyle(fontSize: fonte, color: Colors.white))),
                  ]),
                );
              }),
            for (final x in desafiosLigados ? (dia['desafios'] as List).cast<Map<String, dynamic>>() : const <Map<String, dynamic>>[])
              Texto(
                'Desafio para ${artigo(x['desafiado'] as String)} ${nomes[x['desafiado']]}: ${x['desafio']} ou ${x['prenda']}. '
                '${switch (x['situacao']) { 'cumprido' => 'Cumprido!', 'vencido' => 'Não cumpriu.', _ => 'Está valendo.' }}',
                tamanho: fonte - 2, cor: amarelo,
              ),
            vao,
            Botao.texto('Fechar', autofoco: true, aoTocar: () => Navigator.of(context).pop()),
          ]),
        ),
      ),
    );
  }
}
