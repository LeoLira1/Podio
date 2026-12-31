import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../controle.dart';
import '../modelo.dart';
import '../podio/desenhos.dart';
import 'calendario.dart';
import 'desafio.dart';
import 'escalada.dart';
import 'config.dart';
import 'inicio.dart';
import 'pecas.dart';
import 'titulos.dart';

const rotulos = {'treino': 'Treinei', 'doente': 'Doente', 'viagem': 'Viagem', 'preguica': 'Preguiça', null: 'Sem marcação'};

/// Fim de semana ou feriado. Vale também sem internet, com os dados salvos.
bool ehDescanso(Controle c, String data) => c.estado?.descanso(data) ?? DateTime.parse(data).weekday > 5;

/// Marca o dia de hoje e leva para a confirmação.
Future<void> marcarHoje(BuildContext context, String pessoa, String tipo) async {
  final c = Escopo.ler(context);
  final dia = c.demo ? c.estado!.hoje : c.hoje;
  final r = await c.marcar(pessoa, tipo, data: dia);
  if (!context.mounted) return;
  switch (r.situacao) {
    case Situacao.enviado || Situacao.guardado:
      await abrir<void>(context, ConfirmaTela(pessoa: pessoa, tipo: tipo, data: dia, guardado: r.situacao == Situacao.guardado));
    case Situacao.jaMarcado:
      await abrir<void>(context, JaMarcadoTela(pessoa: pessoa, tipo: r.tipo ?? tipo));
    case Situacao.recusado:
      avisar(context, r.mensagem ?? 'Não deu certo.');
  }
}

/// Botões de marcar, iguais no celular e na TV.
class BotoesMarcar extends StatefulWidget {
  const BotoesMarcar(this.pessoa, {super.key});

  final String pessoa;

  @override
  State<BotoesMarcar> createState() => _BotoesMarcarState();
}

class _BotoesMarcarState extends State<BotoesMarcar> {
  String? _enviando;

  Future<void> _marcar(String tipo) async {
    if (_enviando != null) return; // toque duplo
    setState(() => _enviando = tipo);
    await marcarHoje(context, widget.pessoa, tipo);
    if (mounted) setState(() => _enviando = null);
  }

  @override
  Widget build(BuildContext context) {
    final c = Escopo.de(context);
    final tv = c.tv;
    // No descanso ninguém deve treino, então não há preguiça para confessar.
    final descanso = ehDescanso(c, c.demo ? c.estado!.hoje : c.hoje);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Botao(
        autofoco: tv, cor: verde, altura: tv ? 110 : 150, aoTocar: () => _marcar('treino'),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icone('treino', lado: 40, cor: Color(0xFF9FE1CB)),
          vao,
          Flexible(child: Text(_enviando == 'treino' ? 'Marcando...' : 'Fui na academia hoje', style: const TextStyle(fontSize: 26))),
        ]),
      ),
      vao,
      if (!tv) ...[const BotaoCalendario(), vao, const BotaoEscalada(), vao],
      Row(children: [
        for (final tipo in ['doente', 'viagem', if (!descanso) 'preguica']) ...[
          if (tipo != 'doente') vao,
          Expanded(
            child: Botao(
              altura: 76, preenche: const EdgeInsets.all(8), aoTocar: () => _marcar(tipo),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icone(tipo, cor: apagado),
                const SizedBox(height: 4),
                Text(rotulos[tipo]!, style: const TextStyle(fontSize: 16)),
              ]),
            ),
          ),
        ],
      ]),
      vao,
      Botao.texto('Corrigir um dia', aoTocar: () => abrir<void>(context, CorrigirTela(widget.pessoa))),
    ]);
  }
}

class Rodape extends StatelessWidget {
  const Rodape({super.key});

  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: Botao.texto('Títulos', altura: 48, aoTocar: () => abrir<void>(context, const TitulosTela()))),
    vao,
    Expanded(child: Botao.texto('Configurações', altura: 48, aoTocar: () => abrir<void>(context, const ConfigTela()))),
  ]);
}

/// TV: depois de escolher quem é.
class PessoaTela extends StatelessWidget {
  const PessoaTela(this.pessoa, {super.key});

  final String pessoa;

  @override
  Widget build(BuildContext context) =>
      Tela(titulo: 'Oi, ${nomes[pessoa]}!', rodape: const Rodape(), filhos: [BotoesMarcar(pessoa)]);
}

/// Confirmação com "Desfazer" por 5 segundos; depois abre o pódio ou, no
/// celular, a Escalada com a subida do treino.
class ConfirmaTela extends StatefulWidget {
  const ConfirmaTela({super.key, required this.pessoa, required this.tipo, required this.data, required this.guardado});

  final String pessoa, tipo, data;
  final bool guardado;

  @override
  State<ConfirmaTela> createState() => _ConfirmaTelaState();
}

class _ConfirmaTelaState extends State<ConfirmaTela> {
  late Timer _t;
  int _resta = 5;
  bool _saindo = false;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (--_resta <= 0) {
        _podio();
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  Future<void> _podio() async {
    if (_saindo) return;
    setState(() => _saindo = true);
    _t.cancel();
    final c = Escopo.ler(context), n = Navigator.of(context);
    if (c.tv) return aoPodio(context);
    final de = widget.tipo == 'treino' && !widget.guardado ? await c.subidaDaMarca(widget.pessoa, widget.data) : null;
    if (!mounted) return;
    // O pódio entra por baixo: é para ele que a Escalada volta.
    unawaited(n.pushReplacement(MaterialPageRoute<void>(builder: (_) => const PodioCelular())));
    if (de != null) unawaited(n.push(MaterialPageRoute<void>(builder: (_) => EscaladaTela(de: de, sozinha: true))));
  }

  Future<void> _desfazer() async {
    if (_saindo) return;
    _saindo = true;
    _t.cancel();
    final c = Escopo.ler(context);
    final navegador = Navigator.of(context);
    final r = await c.desfazer(widget.pessoa, widget.data);
    if (!mounted) return;
    avisar(context, r.situacao == Situacao.recusado ? r.mensagem ?? 'Não deu certo.' : 'Marcação desfeita.');
    navegador.pop();
  }

  @override
  Widget build(BuildContext context) {
    final descanso = ehDescanso(Escopo.de(context), widget.data);
    return Tela(titulo: nomes[widget.pessoa]!, voltar: false, filhos: [
    Center(child: Avatar(widget.pessoa, faltas: faltasDoAvatar(context, widget.pessoa), lado: 130)),
    vao,
    Texto(
      switch (widget.tipo) {
        'treino' => descanso ? 'Treino bônus! Você ganhou uma estrela' : 'Treino marcado! 💪',
        'doente' => 'Marcado como doente. Melhoras!',
        'preguica' => 'Preguiça confessada! O Sofá adorou.',
        _ => 'Marcado como viagem. Boa viagem!',
      },
      tamanho: 26, cor: claro,
    ),
    if (widget.tipo == 'treino' && descanso) const Center(child: Icone('bonus', lado: 56, cor: amarelo)),
    if (widget.tipo == 'preguica') const Texto('Depois da meia-noite vira falta. Ainda dá tempo de treinar!'),
    if (widget.guardado) const Texto('Sem internet: vai enviar quando a internet voltar.', cor: amarelo),
    vao,
    Row(children: [
      Expanded(child: Botao.texto('Desfazer ($_resta)', altura: 64, aoTocar: _desfazer)),
      vao,
      Expanded(child: Botao.texto(widget.tipo == 'treino' && !Escopo.ler(context).tv ? 'Seguir' : 'Ver pódio', altura: 64, cor: amarelo, texto: const Color(0xFF412402), autofoco: true, aoTocar: _podio)),
    ]),
  ]);
  }
}

class JaMarcadoTela extends StatelessWidget {
  const JaMarcadoTela({super.key, required this.pessoa, required this.tipo});

  final String pessoa, tipo;

  @override
  Widget build(BuildContext context) => Tela(titulo: 'Hoje já está marcado', filhos: [
    Center(child: Avatar(pessoa, faltas: faltasDoAvatar(context, pessoa), lado: 110)),
    Texto(
      switch (tipo) {
        'treino' || 'bonus' => 'O treino de hoje já valeu. Ele não conta duas vezes.',
        _ => 'Hoje está como "${rotulos[tipo]}". Para trocar, use "Corrigir um dia".',
      },
      tamanho: 20, cor: claro,
    ),
    vao,
    Botao.texto('Entendi', autofoco: true, aoTocar: () => Navigator.of(context).pop()),
    vao,
    Botao.texto('Corrigir um dia', aoTocar: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => CorrigirTela(pessoa)))),
  ]);
}

const _dias = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];
String nomeDoDia(String data, String hoje) {
  final d = DateTime.parse(data);
  final curto = '${'${d.day}'.padLeft(2, '0')}/${'${d.month}'.padLeft(2, '0')}';
  return data == hoje ? 'Hoje, $curto' : '${_dias[d.weekday - 1]}, $curto';
}

/// Últimos 7 dias; ao escolher um, mostra as opções.
class CorrigirTela extends StatelessWidget {
  const CorrigirTela(this.pessoa, {super.key});

  final String pessoa;

  @override
  Widget build(BuildContext context) {
    final c = Escopo.de(context);
    final e = c.estado;
    if (e == null) return const Tela(titulo: 'Corrigir um dia', filhos: [Texto('Sem dados ainda. Conecte à internet.')]);
    // Sem internet, a lista mostra também o que está na fila.
    final fila = {for (final m in c.fila.where((m) => m['pessoa'] == pessoa)) m['data']: m['tipo'] ?? 'futuro'};
    final dias = e.ultimos(pessoa).reversed.toList();
    return Tela(titulo: 'Corrigir um dia: ${nomes[pessoa]}', filhos: [
      for (final (i, d) in dias.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Builder(builder: (context) {
            final data = d['data'] as String;
            final s = (fila[data] ?? d['situacao']) as String;
            return Botao(
              autofoco: i == 0, altura: 52,
              aoTocar: () => abrir<void>(context, _EscolherTela(pessoa, data, s, e.hoje)),
              child: Row(children: [
                Expanded(child: Text(nomeDoDia(data, e.hoje))),
                Text(
                  switch (s) { 'falta' => 'Falta', 'folga' => 'Descanso', 'treino' => 'Treinou', 'bonus' => 'Treino bônus', _ => rotulos[s] ?? 'Sem marcação' },
                  style: TextStyle(fontSize: 16, color: switch (s) { 'falta' => const Color(0xFFFF9C9B), 'treino' => const Color(0xFF9FE1CB), 'bonus' => amarelo, _ => apagado }),
                ),
                vao,
                Icone(s, lado: 22, cor: apagado),
              ]),
            );
          }),
        ),
    ]);
  }
}

class _EscolherTela extends StatelessWidget {
  const _EscolherTela(this.pessoa, this.data, this.atual, this.hoje);

  final String pessoa, data, atual, hoje;

  @override
  Widget build(BuildContext context) => Tela(titulo: nomeDoDia(data, hoje), filhos: [
    for (final (i, tipo) in <String?>[for (final t in tipos) if (t != 'preguica' || !ehDescanso(Escopo.ler(context), data)) t, null].indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Botao(
          autofoco: i == 0, altura: 64, cor: tipo == 'treino' ? verde : cinza,
          marcado: atual == tipo || (atual == 'bonus' && tipo == 'treino') || (tipo == null && atual != 'bonus' && !tipos.contains(atual)),
          aoTocar: () async {
            final navegador = Navigator.of(context);
            final r = await Escopo.ler(context).marcar(pessoa, tipo, data: data, corrigir: true);
            if (!context.mounted) return;
            avisar(context, switch (r.situacao) {
              Situacao.guardado => 'Sem internet: vai enviar quando a internet voltar.',
              Situacao.recusado => r.mensagem ?? 'Não deu certo.',
              _ => 'Dia corrigido.',
            });
            navegador.pop();
          },
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (tipo != null) ...[Icone(tipo, cor: claro), vao],
            Text(rotulos[tipo]!),
          ]),
        ),
      ),
  ]);
}

void abrirDesafio(BuildContext context) => abrir<void>(context, const DesafioTela());
