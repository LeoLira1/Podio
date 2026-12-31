import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controle.dart';

const fundo = Color(0xFF14161C);
const cinza = Color(0xFF343844);
const verde = Color(0xFF085041);
const amarelo = Color(0xFFFAC775);
const vermelho = Color(0xFFA32D2D);
const claro = Color(0xFFF1F1F1);
const apagado = Color(0xFFB3B3B3);

/// Entrega o [Controle] às telas.
class Escopo extends InheritedNotifier<Controle> {
  const Escopo({super.key, required Controle controle, required super.child}) : super(notifier: controle);

  static Controle de(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Escopo>()!.notifier!;
  static Controle ler(BuildContext c) => c.getInheritedWidgetOfExactType<Escopo>()!.notifier!;
}

/// Nas telas em que o avatar aparece sempre acordado, só o velhinho o substitui.
int faltasDoAvatar(BuildContext c, String id) =>
    id != 'sofa' && (Escopo.de(c).estado?.velhinho(id) ?? false) ? 3 : 0;

Future<T?> abrir<T>(BuildContext c, Widget tela) =>
    Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => tela));

void aoPodio(BuildContext c) => Navigator.of(c).popUntil((r) => r.isFirst);

void avisar(BuildContext c, String texto) => ScaffoldMessenger.of(c)
  ..clearSnackBars()
  ..showSnackBar(SnackBar(
    backgroundColor: cinza,
    content: Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, color: claro)),
  ));

/// Botão que funciona no toque e no controle remoto, com foco bem visível.
class Botao extends StatefulWidget {
  const Botao({
    super.key, required this.aoTocar, required this.child, this.cor = cinza, this.texto = claro,
    this.autofoco = false, this.altura = 56, this.preenche = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.marcado = false,
  });

  Botao.texto(String t, {
    super.key, required this.aoTocar, this.cor = cinza, this.texto = claro, this.autofoco = false,
    this.altura = 56, double tamanho = 18, this.preenche = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.marcado = false,
  }) : child = Text(t, textAlign: TextAlign.center, style: TextStyle(fontSize: tamanho));

  final VoidCallback? aoTocar;
  final Widget child;
  final Color cor, texto;
  final bool autofoco, marcado;
  final double altura;
  final EdgeInsets preenche;

  @override
  State<Botao> createState() => _BotaoState();
}

class _BotaoState extends State<Botao> {
  bool _foco = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: widget.marcado,
    child: FocusableActionDetector(
      autofocus: widget.autofoco,
      onShowFocusHighlight: (v) => setState(() => _foco = v),
      onFocusChange: (v) {
        if (!v) return;
        // O foco inicial chega antes de a tela ser medida: rola só depois.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Scrollable.ensureVisible(context, alignment: 0.5, duration: const Duration(milliseconds: 150));
        });
      },
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.aoTocar?.call())},
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.aoTocar,
        child: AnimatedScale(
          scale: _foco ? 1.03 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            constraints: BoxConstraints(minHeight: widget.altura),
            padding: widget.preenche,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: widget.cor, borderRadius: BorderRadius.circular(12)),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: _foco
                  ? Border.all(color: Colors.white, width: 4)
                  : widget.marcado
                  ? Border.all(color: amarelo, width: 2)
                  : null,
            ),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: widget.texto, fontSize: 18, fontWeight: FontWeight.w500),
              child: widget.child,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Moldura das telas de menu: título e conteúdo centralizado, com rolagem.
class Tela extends StatelessWidget {
  const Tela({super.key, required this.titulo, required this.filhos, this.rodape, this.largura, this.voltar = true});

  final String titulo;
  final List<Widget> filhos;
  final Widget? rodape;
  final double? largura;
  final bool voltar;

  @override
  Widget build(BuildContext context) {
    final tv = Escopo.ler(context).tv;
    final mostraVoltar = voltar && !tv && Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: fundo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: largura ?? (tv ? 840 : 560)),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(8, tv ? 24 : 12, 8, 8),
                  child: Row(children: [
                    SizedBox(
                      width: 48,
                      child: mostraVoltar
                          ? IconButton(
                              tooltip: 'Voltar',
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: const Icon(Icons.arrow_back, color: claro),
                            )
                          : null,
                    ),
                    Expanded(
                      child: Text(titulo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500, color: claro)),
                    ),
                    const SizedBox(width: 48),
                  ]),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: filhos),
                    ),
                  ),
                ),
                if (rodape != null) Padding(padding: EdgeInsets.fromLTRB(16, 4, 16, tv ? 24 : 12), child: rodape),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Texto extends StatelessWidget {
  const Texto(this.t, {super.key, this.tamanho = 17, this.cor = apagado, this.alinhar = TextAlign.center});

  final String t;
  final double tamanho;
  final Color cor;
  final TextAlign alinhar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Text(t, textAlign: alinhar, style: TextStyle(fontSize: tamanho, color: cor)),
  );
}

const vao = SizedBox(height: 10, width: 10);

/// Marca as telas para olhar com calma: na TV, esperam 2 minutos.
class EsperaLonga extends StatelessWidget {
  const EsperaLonga({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Cartões ou colunas lado a lado, com um espaço entre eles.
class LadoALado extends StatelessWidget {
  const LadoALado(this.filhos, {super.key});

  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    for (final (i, f) in filhos.indexed) ...[if (i > 0) vao, Expanded(child: f)],
  ]);
}

/// Na TV, 15 segundos sem mexer no controle voltam para o pódio.
class Inatividade extends StatefulWidget {
  const Inatividade({super.key, required this.navegador, required this.child});

  final GlobalKey<NavigatorState> navegador;
  final Widget child;

  static const espera = Duration(seconds: 15);

  @override
  State<Inatividade> createState() => _InatividadeState();
}

class _InatividadeState extends State<Inatividade> {
  Timer? _t;

  bool _tecla(KeyEvent _) {
    _reiniciar();
    return false;
  }

  void _reiniciar() {
    _t?.cancel();
    // O teclado da TV não avisa o app a cada letra; quem escreve ganha tempo.
    final foco = FocusManager.instance.primaryFocus?.context;
    final calma = foco?.findAncestorWidgetOfExactType<EditableText>() != null || foco?.findAncestorWidgetOfExactType<EsperaLonga>() != null;
    _t = Timer(calma ? const Duration(minutes: 2) : Inatividade.espera, () {
      widget.navegador.currentState?.popUntil((r) => r.isFirst);
    });
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_tecla);
    FocusManager.instance.addListener(_reiniciar);
  }

  @override
  void dispose() {
    _t?.cancel();
    HardwareKeyboard.instance.removeHandler(_tecla);
    FocusManager.instance.removeListener(_reiniciar);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(onPointerDown: (_) => _reiniciar(), child: widget.child);
}
