import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controle.dart';
import '../modelo.dart';
import '../podio/desenhos.dart';
import '../podio/pintor.dart';
import '../podio/podio.dart';
import 'calendario.dart';
import 'config.dart';
import 'entrar.dart';
import 'escalada.dart';
import 'marcar.dart';
import 'pecas.dart';
import 'titulos.dart';

/// Celular: "Oi, Leo!".
class InicioTela extends StatefulWidget {
  const InicioTela({super.key});

  @override
  State<InicioTela> createState() => _InicioTelaState();
}

class _InicioTelaState extends State<InicioTela> {
  late final Controle _c = Escopo.ler(context);

  @override
  void initState() {
    super.initState();
    _c.addListener(_novidade);
    WidgetsBinding.instance.addPostFrameCallback((_) => _novidade());
  }

  @override
  void dispose() {
    _c.removeListener(_novidade);
    super.dispose();
  }

  /// Ao abrir o app, a Escalada mostra o que aconteceu desde a última vez e
  /// volta para cá. Nunca por cima de outra tela.
  void _novidade() {
    final de = _c.novidade;
    if (de == null || !mounted) return;
    _c.novidade = null;
    if (ModalRoute.of(context)?.isCurrent ?? false) abrir<void>(context, EscaladaTela(de: de, sozinha: true));
  }

  @override
  Widget build(BuildContext context) {
    final c = Escopo.de(context);
    final eu = c.quem != null && c.quem != 'tv' ? c.quem! : pessoas.first;
    final faltas = c.estado?.jogam.contains(eu) ?? false ? c.estado!.lugar(eu).faltas : 0;
    final pendentes = c.fila.where((m) => m['pessoa'] == eu).length;
    Widget botao(String t, Widget tela) => Expanded(child: Botao.texto(t, tamanho: 17, aoTocar: () => abrir<void>(context, tela)));
    return Tela(titulo: 'Oi, ${nomes[eu]}!', filhos: [
      Center(child: Avatar(eu, faltas: faltas, lado: 130)),
      if (c.demo) const Texto('Demonstração: nada vai para o banco.', cor: amarelo),
      if (pendentes > 0) const Texto('Marcação guardada: vai enviar quando a internet voltar.', cor: amarelo),
      vao,
      BotoesMarcar(eu),
      vao,
      Row(children: [
        botao('Ver pódio', const PodioCelular()),
        if (desafiosLigados) ...[vao, Expanded(child: Botao.texto('Desafiar', tamanho: 17, aoTocar: () => abrirDesafio(context)))],
      ]),
      vao,
      Row(children: [botao('Títulos', const TitulosTela()), vao, botao('Configurações', const ConfigTela())]),
    ]);
  }
}

/// Celular: o layout aprovado, na largura da tela.
class PodioCelular extends StatelessWidget {
  const PodioCelular({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Escopo.de(context);
    return Scaffold(
      backgroundColor: fundo,
      body: SafeArea(
        child: Center(
          child: c.estado == null
              ? const Texto('Buscando os dados...')
              : SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Podio(
                      controle: c, medidas: medidasCelular, aoTocar: desafiosLigados ? () => abrirDesafio(context) : null,
                      aoTocarDia: (data) {
                        if (c.estado?.feriado(data) case final nome?) avisar(context, '${nomeDoDia(data, '')}: $nome');
                      },
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// TV: o pódio preenche a tela. OK, cima ou baixo abrem "Quem é você?"; direita, o calendário; esquerda, a Escalada.
class PodioTv extends StatefulWidget {
  const PodioTv({super.key});

  @override
  State<PodioTv> createState() => _PodioTvState();
}

class _PodioTvState extends State<PodioTv> {
  bool _foco = false;
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  /// Depois da animação do pódio, mostra a subida na Escalada e volta. Com
  /// alguém mexendo no controle, espera.
  void _subida() {
    final c = Escopo.ler(context);
    if (c.subida == null && c.vitoriaNova == null || c.demo) return;
    if (!c.escaladaSozinha) return c.viuSubida();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _foco || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      final de = c.subida;
      if (de == null && c.vitoriaNova == null) return;
      abrir<void>(context, EscaladaTela(de: de, sozinha: true));
    });
  }

  KeyEventResult _tecla(FocusNode _, KeyEvent e) {
    final k = e.logicalKey;
    final ok = {LogicalKeyboardKey.select, LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter, LogicalKeyboardKey.gameButtonA}.contains(k);
    final vertical = k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.arrowDown;
    final lado = k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowRight;
    if (!ok && !vertical && !lado) return KeyEventResult.ignored;
    if (e is KeyDownEvent) {
      // O contorno aparece enquanto mexem no controle e depois some, para a
      // tela voltar ao desenho aprovado.
      _t?.cancel();
      _t = Timer(const Duration(seconds: 5), () {
        setState(() => _foco = false);
        _subida();
      });
      setState(() => _foco = true);
      if (ok && desafiosLigados) abrirDesafio(context);
      if (k == LogicalKeyboardKey.arrowRight) abrirCalendario(context);
      if (k == LogicalKeyboardKey.arrowLeft) abrirEscalada(context);
      if (vertical || ok && !desafiosLigados) abrir<void>(context, const QuemTela());
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = Escopo.de(context);
    return Scaffold(
      backgroundColor: fundo,
      body: Focus(
        autofocus: true,
        onKeyEvent: _tecla,
        child: Center(
          child: c.estado == null
              ? const Texto('Buscando os dados...', tamanho: 24)
              : AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Podio(controle: c, medidas: medidasTv, foco: _foco, aoTocar: desafiosLigados ? () => abrirDesafio(context) : null, aoParar: _subida),
                ),
        ),
      ),
    );
  }
}

/// TV: escolher quem vai marcar.
class QuemTela extends StatelessWidget {
  const QuemTela({super.key});

  @override
  Widget build(BuildContext context) {
    final e = Escopo.de(context).estado;
    return Tela(titulo: 'Quem é você?', rodape: const Rodape(), filhos: [
      LadoALado([
        for (final id in e?.jogam ?? pessoas)
          CartaoPessoa(id, autofoco: id == pessoas.first, faltas: e?.lugar(id).faltas ?? 0, aoTocar: () => abrir<void>(context, PessoaTela(id))),
      ]),
      vao,
      const BotaoCalendario(),
      vao,
      const BotaoEscalada(),
    ]);
  }
}
