import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../participantes.dart';
import 'demo.dart';
import 'pecas.dart';

const versao = String.fromEnvironment('VERSAO', defaultValue: 'de teste');

class ConfigTela extends StatelessWidget {
  const ConfigTela({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Escopo.de(context);
    final e = c.estado;
    Future<void> regra(String modo, int meta) async {
      final erro = await c.configurar(modo, meta);
      if (erro != null && context.mounted) avisar(context, erro);
    }

    return Tela(titulo: 'Configurações', filhos: [
      if (e != null) ...[
        const Texto('Como contar as faltas (vale para todos os aparelhos)', alinhar: TextAlign.left),
        Row(children: [
          Expanded(child: Botao.texto('Todo dia\n(seg a sex)', tamanho: 16, altura: 68, autofoco: true, marcado: e.modo == 'diario', aoTocar: () => regra('diario', e.meta))),
          vao,
          Expanded(child: Botao.texto('Meta semanal\n(${e.meta} treinos)', tamanho: 16, altura: 68, marcado: e.modo == 'meta', aoTocar: () => regra('meta', e.meta))),
        ]),
        if (e.modo == 'meta')
          Contador(rotulo: 'Treinos por semana', valor: e.meta, min: 1, max: 5, aoMudar: (v) => regra('meta', v)),
        vao,
        if (desafiosLigados) ...[
          Botao.texto('Lista de desafios', aoTocar: () => abrir<void>(context, const ListaTela('desafio'))),
          vao,
          Botao.texto('Lista de prendas', aoTocar: () => abrir<void>(context, const ListaTela('prenda'))),
          vao,
        ],
        Botao.texto('Prêmios da Escalada', aoTocar: () => abrir<void>(context, const ListaTela('premio'))),
        vao,
        Botao.texto('Abrir a Escalada sozinha: ${c.escaladaSozinha ? 'sim' : 'não'}', marcado: c.escaladaSozinha, aoTocar: () => c.escolherEscaladaSozinha(!c.escaladaSozinha)),
        vao,
      ],
      Botao.texto(
        c.demo ? 'Sair da demonstração' : 'Modo demonstração',
        aoTocar: () {
          if (!c.demo) {
            abrir<void>(context, const DemoTela());
            return;
          }
          c.sairDemo();
          aoPodio(context);
        },
      ),
      if (c.quem != null) ...[
        vao,
        Botao.texto('Sair', cor: vermelho, aoTocar: () => abrir<void>(context, const _SairTela())),
      ],
      Texto('Pódio, versão $versao', tamanho: 14),
    ]);
  }
}

class _SairTela extends StatelessWidget {
  const _SairTela();

  @override
  Widget build(BuildContext context) {
    final c = Escopo.ler(context);
    return Tela(titulo: 'Sair deste aparelho?', filhos: [
      const Texto('Para voltar, será preciso digitar o PIN. Os treinos continuam guardados.'),
      if (c.fila.isNotEmpty) const Texto('Atenção: há marcação esperando a internet. Se sair agora, ela se perde.', cor: amarelo),
      vao,
      Botao.texto('Ficar', autofoco: true, aoTocar: () => Navigator.of(context).pop()),
      vao,
      Botao.texto('Sair', cor: vermelho, aoTocar: () async {
        final n = Navigator.of(context);
        if (c.demo) c.sairDemo();
        await c.sair();
        n.popUntil((r) => r.isFirst);
      }),
    ]);
  }
}

class Contador extends StatelessWidget {
  const Contador({super.key, required this.rotulo, required this.valor, required this.min, required this.max, required this.aoMudar, this.texto});

  final String rotulo;
  final int valor, min, max;
  final String? texto;
  final ValueChanged<int> aoMudar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(children: [
      Expanded(child: Text(rotulo, style: const TextStyle(fontSize: 17, color: claro))),
      SizedBox(width: 60, child: Botao.texto('−', tamanho: 24, altura: 48, aoTocar: () => valor > min ? aoMudar(valor - 1) : null)),
      SizedBox(width: 92, child: Text(texto ?? '$valor', textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, color: claro))),
      SizedBox(width: 60, child: Botao.texto('+', tamanho: 24, altura: 48, aoTocar: () => valor < max ? aoMudar(valor + 1) : null)),
    ]),
  );
}

class ListaTela extends StatelessWidget {
  const ListaTela(this.tipo, {super.key});

  final String tipo;

  @override
  Widget build(BuildContext context) {
    final e = Escopo.de(context).estado;
    if (tipo == 'premio') {
      return Tela(titulo: 'Prêmios da Escalada', filhos: [
        if (e?.premios.isEmpty ?? true) const Texto('Conecte à internet para ver os prêmios.'),
        for (final (i, p) in (e?.premios ?? []).indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Botao.texto('${p['degrau'] == 16 ? 'Topo' : '${p['degrau']} degraus'}: ${p['texto']}', autofoco: i == 0, aoTocar: () => abrir<void>(context, EditarTela(tipo, item: p))),
          ),
      ]);
    }
    final itens = e?.opcoes(tipo) ?? [];
    return Tela(titulo: tipo == 'desafio' ? 'Lista de desafios' : 'Lista de prendas', filhos: [
      Botao.texto('+ Adicionar', autofoco: true, cor: amarelo, texto: const Color(0xFF412402), aoTocar: () => abrir<void>(context, EditarTela(tipo))),
      for (final o in itens)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Botao.texto(o['texto'] as String, altura: 52, aoTocar: () => abrir<void>(context, EditarTela(tipo, item: o))),
        ),
    ]);
  }
}

class EditarTela extends StatefulWidget {
  const EditarTela(this.tipo, {super.key, this.item});

  final String tipo;
  final Map<String, dynamic>? item;

  @override
  State<EditarTela> createState() => _EditarTelaState();
}

class _EditarTelaState extends State<EditarTela> {
  late final _texto = TextEditingController(text: widget.item?['texto'] as String?);
  late int _dias = widget.item?['dias'] as int? ?? 1;
  late int _treinos = widget.item?['treinos'] as int? ?? 1;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _fazer(Future<String?> f) async {
    final n = Navigator.of(context);
    final erro = await f;
    if (!mounted) return;
    erro == null ? n.pop() : avisar(context, erro);
  }

  @override
  Widget build(BuildContext context) {
    final c = Escopo.ler(context);
    final desafio = widget.tipo == 'desafio';
    final premio = widget.tipo == 'premio';
    final id = widget.item?['id'] as String?;
    return Tela(titulo: desafio ? 'Desafio' : premio ? 'Prêmio' : 'Prenda', filhos: [
      // Dentro do campo, as setas do controle precisam sair dele.
      CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => FocusScope.of(context).nextFocus(),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => FocusScope.of(context).previousFocus(),
        },
        child: TextField(
          controller: _texto,
          autofocus: widget.item == null,
          maxLength: 30,
          textInputAction: TextInputAction.done,
          style: const TextStyle(fontSize: 20, color: claro),
          decoration: InputDecoration(
            hintText: desafio ? 'ex.: treinar amanhã' : premio ? 'ex.: café na cama' : 'ex.: lavar a louça',
            hintStyle: const TextStyle(color: apagado),
            filled: true, fillColor: cinza,
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white, width: 4)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
      ),
      if (desafio) ...[
        Contador(
          rotulo: 'Prazo', valor: _dias, min: 0, max: 6,
          texto: switch (_dias) { 0 => 'hoje', 1 => 'amanhã', _ => '$_dias dias' },
          aoMudar: (v) => setState(() {
            _dias = v;
            _treinos = _treinos.clamp(1, v < 1 ? 1 : v);
          }),
        ),
        Contador(rotulo: 'Treinos para cumprir', valor: _treinos, min: 1, max: _dias < 1 ? 1 : _dias, aoMudar: (v) => setState(() => _treinos = v)),
        const Texto('O app confere sozinho: conta os treinos marcados dentro do prazo.', tamanho: 15),
      ],
      vao,
      Botao.texto('Salvar', cor: verde, aoTocar: () => _fazer(premio ? c.salvarPremio(widget.item!['degrau'] as int, _texto.text) : c.salvarOpcao(id, {
        'tipo': widget.tipo, 'texto': _texto.text, if (desafio) ...{'dias': _dias, 'treinos': _treinos},
      }))),
      if (id != null) ...[
        vao,
        Botao.texto('Apagar', cor: vermelho, aoTocar: () => _fazer(c.apagarOpcao(id))),
      ],
    ]);
  }
}
