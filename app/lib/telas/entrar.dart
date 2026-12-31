import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../modelo.dart';
import '../podio/desenhos.dart';
import 'demo.dart';
import 'pecas.dart';

class CartaoPessoa extends StatelessWidget {
  const CartaoPessoa(this.id, {super.key, required this.aoTocar, this.faltas = 0, this.autofoco = false});

  final String id;
  final int faltas;
  final bool autofoco;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => Botao(
    autofoco: autofoco,
    aoTocar: aoTocar,
    altura: 200,
    preenche: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      // Com três cartões no celular, o avatar encolhe para caber.
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 112),
        child: AspectRatio(aspectRatio: 1, child: LayoutBuilder(builder: (_, l) => Avatar(id, faltas: faltas, lado: l.maxWidth))),
      ),
      vao,
      FittedBox(child: Text(nomes[id]!, style: const TextStyle(fontSize: 28))),
    ]),
  );
}

/// Primeira vez no aparelho.
class EntrarTela extends StatelessWidget {
  const EntrarTela({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Escopo.de(context);
    final demo = Botao.texto('Ver demonstração', aoTocar: () => abrir<void>(context, const DemoTela()), tamanho: 16, altura: 48);
    if (c.tv) return PinTela('tv', rodape: demo);
    return Tela(titulo: 'Quem é você?', rodape: demo, filhos: [
      LadoALado([
        for (final id in pessoas) CartaoPessoa(id, aoTocar: () => abrir<void>(context, PinTela(id))),
      ]),
    ]);
  }
}

/// Teclado de números próprio: serve para o toque e para o controle remoto.
class PinTela extends StatefulWidget {
  const PinTela(this.quem, {super.key, this.rodape});

  final String quem;
  final Widget? rodape;

  @override
  State<PinTela> createState() => _PinTelaState();
}

class _PinTelaState extends State<PinTela> {
  String _pin = '';
  String? _erro;
  bool _espera = false;

  Future<void> _tecla(String t) async {
    if (_espera) return;
    setState(() {
      _erro = null;
      if (t == '⌫') {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      } else if (_pin.length < 6) {
        _pin += t;
      }
    });
    if (_pin.length < 6 || t == '⌫') return;
    setState(() => _espera = true);
    final navegador = Navigator.of(context);
    final erro = await Escopo.ler(context).entrar(widget.quem, _pin);
    if (!mounted) return;
    if (erro == null) {
      navegador.popUntil((r) => r.isFirst);
    } else {
      setState(() {
        _erro = erro;
        _pin = '';
        _espera = false;
      });
    }
  }

  KeyEventResult _fisico(FocusNode _, KeyEvent e) {
    final n = e.character;
    if (e is KeyDownEvent && n != null && RegExp(r'^\d$').hasMatch(n)) {
      _tecla(n);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final tv = widget.quem == 'tv';
    return Tela(
      titulo: tv ? 'PIN da TV' : 'Oi, ${nomes[widget.quem]}! Seu PIN?',
      largura: 380,
      rodape: widget.rodape,
      filhos: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < 6; i++)
            Container(
              margin: const EdgeInsets.all(7), width: 20, height: 20,
              decoration: BoxDecoration(shape: BoxShape.circle, color: i < _pin.length ? amarelo : cinza),
            ),
        ]),
        SizedBox(
          height: 44,
          child: Center(
            child: Text(
              _erro ?? (_espera ? 'Entrando...' : ''),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.2, color: _erro == null ? apagado : const Color(0xFFFF9C9B)),
            ),
          ),
        ),
        Focus(
          canRequestFocus: false,
          onKeyEvent: _fisico,
          child: Column(children: [
            for (final linha in ['123', '456', '789', ' 0⌫'])
              Row(children: [
                for (final t in linha.split(''))
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: t == ' '
                          ? const SizedBox()
                          : Botao(
                              autofoco: t == '1', altura: tv ? 58 : 68, aoTocar: () => _tecla(t),
                              child: t == '⌫'
                                  ? const Icon(Icons.backspace_outlined, color: claro, semanticLabel: 'Apagar')
                                  : Text(t, style: const TextStyle(fontSize: 26)),
                            ),
                    ),
                  ),
              ]),
          ]),
        ),
      ],
    );
  }
}
