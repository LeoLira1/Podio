import 'package:flutter/widgets.dart';

import '../controle.dart';
import '../modelo.dart';
import 'pintor.dart';

/// O pódio na tela. Quando o estado muda, anima a partir do último desenhado e
/// termina no layout aprovado.
class Podio extends StatefulWidget {
  const Podio({super.key, required this.controle, required this.medidas, this.foco = false, this.aoTocar, this.aoTocarDia, this.aoParar});

  final Controle controle;
  final Medidas medidas;
  final bool foco;
  /// Toque na caixa amarela; nulo quando ela é só um texto.
  final VoidCallback? aoTocar;

  /// Toque em um dia da semana, com a data.
  final void Function(String data)? aoTocarDia;

  /// Chamado quando chega um estado e o pódio não está (ou não está mais) animando.
  final VoidCallback? aoParar;

  @override
  State<Podio> createState() => _PodioState();
}

class _PodioState extends State<Podio> with SingleTickerProviderStateMixin {
  late final _anima = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))
    ..addListener(_som);
  Mudanca? _mudanca;
  Estado? _atual;
  bool _tocou = true;

  @override
  void initState() {
    super.initState();
    widget.controle.addListener(_mudou);
    _atual = widget.controle.mostrado ?? widget.controle.estado;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Volta a ficar visível: mostra o que mudou enquanto havia outra tela.
    ModalRoute.of(context);
    _mudou();
  }

  @override
  void dispose() {
    widget.controle.removeListener(_mudou);
    _anima.dispose();
    super.dispose();
  }

  void _som() {
    if (!_tocou && _anima.value >= instanteImpacto) {
      _tocou = true;
      if (_mudanca?.faltou.isNotEmpty ?? false) widget.controle.nativo.tocarFalta();
    }
  }

  void _mudou() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final novo = widget.controle.estado;
    if (novo == null) return;
    final antes = _atual ?? novo;
    if (identical(antes, novo)) {
      setState(() {});
      if (!_anima.isAnimating) widget.aoParar?.call();
      return;
    }
    if (_anima.isAnimating) return; // ao terminar, confere de novo
    final m = Mudanca(antes, novo);
    setState(() {
      _atual = novo;
      _mudanca = m.animar ? m : null;
    });
    if (m.animar) {
      _tocou = false;
      _anima.forward(from: 0).whenComplete(() {
        if (!mounted) return;
        setState(() => _mudanca = null);
        _mudou();
      });
    }
    widget.controle.pintou(novo);
    if (!m.animar) widget.aoParar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final e = _atual;
    if (e == null) return const SizedBox.expand();
    final m = medidasPara(widget.medidas, e);
    return Semantics(
      container: true,
      label: '${e.manchete} ${e.podio.map((p) => '${p.colocacao}º ${p.nome}, ${p.pontos} pontos').join('. ')}. ${e.botao}',
      button: widget.aoTocar != null,
      onTap: widget.aoTocar,
      child: LayoutBuilder(
        builder: (context, limites) {
          final escala = limites.maxWidth / m.tamanho.width;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final p = d.localPosition / escala;
              if (m.botao.contains(p)) widget.aoTocar?.call();
              final i = ((p.dx - m.celulaX) / (m.celula.width + m.vao)).floor();
              if (p.dy > m.dias - 14 && p.dy < m.linhas.last + m.celula.height && i >= 0 && i < 7) {
                widget.aoTocarDia?.call(DateTime.parse('${e.semana}T00:00:00Z').add(Duration(days: i)).toIso8601String().substring(0, 10));
              }
            },
            child: AnimatedBuilder(
              animation: _anima,
              builder: (context, _) => CustomPaint(
                size: m.tamanho * escala,
                painter: PintorPodio(
                  e,
                  medidas: m,
                  mudanca: _mudanca,
                  t: _mudanca == null ? 1 : _anima.value,
                  manchete: widget.controle.avisoDesatualizado,
                  foco: widget.foco,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
