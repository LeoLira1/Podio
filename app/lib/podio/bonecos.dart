import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'montanha.dart';
import 'pintor.dart' show PintorPodio;

// Leo, Fran, o Sofá e os objetos da Escalada (docs/escalada.html). Cada um é
// desenhado com os pés em (0, 0).

class _Cores {
  const _Cores(this.roupa, this.escura, this.cabelo, this.calca, this.mochila, this.pele);

  final Color roupa, escura, cabelo, calca, mochila, pele;
}

const _pes = {
  'leo': _Cores(Color(0xFF3D9BEF), Color(0xFF1C5FA8), Color(0xFF2B2B33), Color(0xFF1B3A63), Color(0xFFF5A623), Color(0xFFFFD0B5)),
  'fran': _Cores(Color(0xFFF0525A), Color(0xFFB22E3C), Color(0xFF6B1A22), Color(0xFF5A1D33), Color(0xFF8E6BE0), Color(0xFFFFD0B5)),
};

/// Cores de docs/leo_velhinho.svg.txt e docs/fran_velhinha.svg.txt.
const _velhos = {
  'leo': _Cores(Color(0xFF5DCAA5), Color(0xFF0F6E56), Color(0xFFEFEFEF), Color(0xFF1B3A63), Color(0xFFF5A623), Color(0xFFE8B48E)),
  'fran': _Cores(Color(0xFFAFA9EC), Color(0xFF7F77DD), Color(0xFFEFEFEF), Color(0xFF5A1D33), Color(0xFF8E6BE0), Color(0xFFE8B48E)),
};

const _preto = Color(0xFF2B2B33), _boca = Color(0xFF8E2433), _bota = Color(0xFF3B2A22), _branco = Color(0xFFFFFFFF);

Rect _roda(double x, double y, double r) => Rect.fromCircle(center: Offset(x, y), radius: r);

/// [modo]: vazio (parado), 'anda', 'festa', 'palma' ou 'dorme'.
void desenharGente(Canvas g, String k, String modo, double fase, double tp, double dir, {bool velho = false}) {
  final q = (velho ? _velhos : _pes)[k]!, fran = k == 'fran';
  final an = modo == 'anda', fe = modo == 'festa' || modo == 'palma', dorme = modo == 'dorme';
  final sin = math.sin;
  final pulo = modo == 'festa' ? sin(tp * 7).abs() * 9 : an ? sin(fase).abs() * 3 : 0.0;
  final res = an || fe ? 0.0 : sin(tp * 2.4) * .7;
  oval(g, 0, 1, 14 - pulo * .4, 3.6, const Color.fromRGBO(15, 10, 50, .28));
  g.save();
  g.scale(dir, 1);
  g.translate(0, -pulo + (dorme ? 11 : 0));
  if (an) g.rotate(.09);
  final a = an ? sin(fase) * .75 : 0.0;
  if (fran && !velho) {
    g.save();
    g.translate(0, -50);
    g.rotate(an ? -.12 - sin(fase * 2) * .07 : sin(tp * 2) * .03);
    caixa(g, -12.5, -7, 21, 29, 9, q.cabelo);
    g.restore();
  }
  caixa(g, -15, -38, 10, 20, 4, q.mochila);
  caixa(g, -15, -29, 10, 3, 1, const Color.fromRGBO(0, 0, 0, .18));
  caixa(g, -14, -42, 8, 5, 2.5, const Color(0xFFF3F1FF));
  void perna(double s) {
    if (dorme) {
      risco(g, [(0, -15), (10 + s * 2, -14), (17 + s * 2, -11)], q.calca, 6);
      caixa(g, 15 + s * 2, -16, 5, 8, 2, _bota);
      return;
    }
    final x = sin(a * s) * 13, le = an ? math.max(0.0, math.cos(fase) * s) * 5 : 0.0;
    risco(g, [(0, -17), (x * .5 + 2, -9 - le * .6), (x, -3 - le)], q.calca, 6);
    caixa(g, x - 3, -4 - le, 10, 5, 2, _bota);
  }

  (double, double) braco(double s, Color cor) {
    final p = modo == 'festa'
        ? [(0.0, -33.0), (9 * s, -43.0), (11 * s + sin(tp * 14) * 2, -55.0)]
        : modo == 'palma'
        ? [(0.0, -31.0), (8.0, -27.0), (12 + sin(tp * 16) * 2 * s, -34.0)]
        : dorme
        ? [(0.0, -31.0), (5.0, -23.0), (11.0, -20.0)]
        : [(0.0, -32.0), (-sin(a * s) * 7 + 2, -25.0), (-sin(a * s) * 12 + 5, -20.0)];
    risco(g, p.sublist(0, 2), cor, 5.5);
    risco(g, p.sublist(1), q.pele, 4.4);
    return p[2];
  }

  perna(-1);
  braco(-1, q.escura);
  perna(1);
  caixa(g, -8.5, -37 + res, 17, 22, 7, q.roupa);
  caixa(g, -8.5, -20 + res, 17, 4, 2, q.escura);
  g.save();
  g.translate(1.5, -47 + res + (dorme ? 3 : 0));
  if (dorme) g.rotate(.22 + sin(tp * 2) * .04);
  if (velho && fran) {
    // Coque.
    bola(g, -2, -14, 5.5, const Color(0xFFD1D1D1));
    contorno(g, Path()..moveTo(-5.5, -15)..quadraticBezierTo(-2, -18, 1.5, -15), const Color(0xFFB3B3B3), 1);
  }
  bola(g, 0, 0, 11, q.pele);
  final cabelo = Path();
  if (!fran) {
    cabelo.arcTo(_roda(0, -.5, 11.4), math.pi * .98, math.pi * 1.04, true);
    cabelo
      ..quadraticBezierTo(5, -6, -3, -5.5)
      ..quadraticBezierTo(-8, -4, -11.4, 1);
    cheio(g, cabelo, q.cabelo);
  } else {
    cabelo.arcTo(_roda(0, -.5, 11.6), math.pi * .9, math.pi * 1.12, true);
    cabelo
      ..quadraticBezierTo(7, -7, 2, -8)
      ..quadraticBezierTo(-4, -3, -9, 4)
      ..close();
    cheio(g, cabelo, q.cabelo);
    if (!velho) caixa(g, -13, -2, 6, 16, 3, q.cabelo);
  }
  caixa(g, -11.5, -6.5, 23, 3.6, 1.8, q.mochila);
  final pisca = (tp + (fran ? 1.3 : 0)) % 3.1 < .13;
  if (dorme || pisca || modo == 'festa') {
    for (final x in const [0.0, 6.6]) {
      risco(g, modo == 'festa' ? [(x - 1.8, 1), (x, -1), (x + 1.8, 1)] : [(x - 1.8, 0), (x, 1), (x + 1.8, 0)], _preto, 1.5);
    }
  } else {
    bola(g, 0, 0, 1.8, _preto);
    bola(g, 6.6, 0, 1.8, _preto);
    bola(g, .6, -.6, .6, _branco);
    bola(g, 7.2, -.6, .6, _branco);
  }
  for (final x in const [-3.0, 9.0]) {
    bola(g, x, 3.6, 2, const Color.fromRGBO(240, 82, 90, .35));
  }
  if (fe) {
    cheio(g, Path()..arcTo(_roda(3.4, 3.6, 3.6), 0, math.pi, true)..close(), _boca);
  } else if (dorme) {
    bola(g, 3.4, 5.4, 1.6, _boca);
  } else {
    contorno(g, Path()..arcTo(_roda(3.4, 2.8, 3), .25, math.pi - .5, true), _boca, 1.4);
  }
  if (velho) {
    final armacao = fran ? const Color(0xFF534AB7) : const Color(0xFF2C2C2C);
    contorno(g, Path()..addOval(_roda(-.2, 0, 3))..addOval(_roda(6.8, 0, 3))..moveTo(-3.2, 0)..lineTo(-10, -1), armacao, 1);
    // Bigode.
    if (!fran) cheio(g, Path()..moveTo(3.4, 2.6)..quadraticBezierTo(-1, 2, -2.6, 5.4)..quadraticBezierTo(1, 6.2, 3.4, 4.4)..quadraticBezierTo(6, 6.2, 9.4, 5.4)..quadraticBezierTo(8, 2, 3.4, 2.6)..close(), _branco);
  }
  g.restore();
  final mao = braco(1, q.roupa);
  if (an || (!fe && !dorme)) {
    if (velho) {
      final (x, y) = (mao.$1 + 5, mao.$2);
      contorno(g, Path()..moveTo(x + 1, -1)..lineTo(x, y - 3)..quadraticBezierTo(x - .5, y - 7, x - 3.5, y - 6.5)..quadraticBezierTo(x - 6, y - 6, x - 5.5, y - 3), const Color(0xFF854F0B), 2.6);
    } else {
      risco(g, [(mao.$1 + 1, mao.$2 - 4), (mao.$1 + 7, -1)], const Color(0xFF7A5230), 2);
    }
  }
  g.restore();
  if (dorme) {
    for (var i = 0; i < 3; i++) {
      final u = (tp * .55 + i / 3) % 1;
      letras(g, 'Z', 14 + u * 14 + sin(u * 6) * 3, -46 - u * 28, 8 + u * 9, Color.fromRGBO(255, 255, 255, sin(u * math.pi)), centro: false);
    }
  }
}

/// [modo]: vazio (parado), 'anda', 'chora' ou 'festa' (quando o Sofá vence).
void desenharSofaVivo(Canvas g, String modo, double fase, double tp) {
  final an = modo == 'anda' || modo == 'festa', chora = modo == 'chora', sin = math.sin;
  if (modo == 'festa') fase = tp * 7;
  final q = an ? sin(fase * 2) * .09 : sin(tp * 2) * .02, pu = an ? sin(fase).abs() * 7 : 0.0;
  const sobrancelha = Color(0xFF4A41A8), traco = Color(0xFF26215C);
  oval(g, 0, 1, 27 - pu * .5, 4.4, const Color.fromRGBO(15, 10, 50, .28));
  g.save();
  g.translate(0, -pu);
  if (an) g.rotate(sin(fase) * .08);
  g.scale(1 + q, 1 - q);
  for (final (x, s) in const [(-17.0, 1), (-8.0, -1), (8.0, 1), (17.0, -1)]) {
    risco(g, [(x, -8), (x + (an ? sin(fase) * 4 * s : 0), -1)], const Color(0xFF6B4A2C), 4.4);
  }
  caixa(g, -22, -43, 44, 34, 10, const Color(0xFF9A92EE));
  // Como no navegador, o raio maior que a metade da altura encolhe por igual.
  caixa(g, -22, -43, 44, 12, 6, const Color(0xFFB1AAF6));
  caixa(g, -19, -17, 38, 11, 4, const Color(0xFFD8D4FF));
  risco(g, const [(0, -16), (0, -8)], const Color(0xFFA9A2EE), 1.4);
  for (final x in const [-29.0, 17.0]) {
    caixa(g, x, -28, 12, 23, 6, const Color(0xFF7E75DC));
  }
  for (final x in const [-28.0, 18.0]) {
    caixa(g, x, -28, 10, 7, 3.5, const Color(0xFF968EEA));
  }
  for (final x in const [-8.0, 8.0]) {
    bola(g, x, -31, 4.6, _branco);
    bola(g, x + (an ? 1.6 : sin(tp * .9) * 1.4), -30.5 + (chora ? 1.3 : 0), 2.3, traco);
  }
  if (chora) {
    risco(g, const [(-13, -36), (-5, -39)], sobrancelha, 2.2);
    risco(g, const [(13, -36), (5, -39)], sobrancelha, 2.2);
    contorno(g, Path()..arcTo(_roda(0, -19, 4.5), math.pi * 1.15, math.pi * .7, true), traco, 2);
    for (final s in const [-1, 1]) {
      final u = (tp * 1.1 + (s > 0 ? .5 : 0)) % 1;
      bola(g, s * (10 + u * 5), -27 + u * 22, 2.2, Color.fromRGBO(143, 211, 255, 1 - u));
    }
  } else {
    risco(g, const [(-13, -39), (-5, -35.5)], sobrancelha, 2.4);
    risco(g, const [(13, -39), (5, -35.5)], sobrancelha, 2.4);
    final boca = Path()..arcTo(_roda(0, -25, an ? 6.5 : 5), .1, math.pi - .2, true);
    if (an) {
      cheio(g, boca..close(), const Color(0xFF4B1528));
      caixa(g, -5, -24.6, 10, 2.4, 1, _branco);
    } else {
      contorno(g, boca, traco, 2);
    }
  }
  g.restore();
}

void desenharEstrela(Canvas g, double r, Color f) => poli(g, [
  for (var i = 0; i < 10; i++) (math.cos(-math.pi / 2 + i * math.pi / 5) * (i.isOdd ? r * .46 : r), math.sin(-math.pi / 2 + i * math.pi / 5) * (i.isOdd ? r * .46 : r)),
], f);

void desenharBarraca(Canvas g, double x, double y, bool acesa, double tp) {
  g.save();
  g.translate(x, y);
  poli(g, const [(-20, 0), (0, -29), (20, 0)], acesa ? const Color(0xFFF39A2B) : const Color(0xFF8C8AA8));
  poli(g, const [(0, -29), (20, 0), (5, 0)], acesa ? const Color(0xFFC96F14) : const Color(0xFF6E6C8C));
  poli(g, const [(-7, 0), (0, -19), (5, 0)], acesa ? const Color(0xFFFFF0B8) : const Color(0xFF4A4870));
  const madeira = Color(0xFF6B4A2C);
  risco(g, const [(0, -29), (0, -36)], madeira, 1.8);
  poli(g, [(0, -36), (11, -33 + math.sin(tp * 5 + x) * 1.6), (0, -29.5)], acesa ? const Color(0xFFFFD166) : const Color(0xFFB9B7D0));
  if (acesa) {
    risco(g, const [(-33, 0), (-24, -3)], madeira, 3);
    risco(g, const [(-33, -3), (-24, 0)], madeira, 3);
    final f = 1 + math.sin(tp * 13 + x) * .14;
    for (final (r, h, cor) in const [(5.5, 16.0, Color(0xFFFF7A2F)), (3.6, 11.0, Color(0xFFFFC23D)), (1.8, 6.0, Color(0xFFFFF3C4))]) {
      cheio(
        g,
        Path()
          ..moveTo(-28.5 - r, -2)
          ..quadraticBezierTo(-28.5 - r, -h * .5, -28.5 + math.sin(tp * 9) * 1.5, -h * f - 2)
          ..quadraticBezierTo(-28.5 + r, -h * .5, -28.5 + r, -2)
          ..close(),
        cor,
      );
    }
  }
  g.restore();
}

/// [u] vai de 0 a 1 enquanto o presente aparece.
void desenharPresente(Canvas c, double tp, double u) {
  final s = u < 1 ? 1 + math.sin(u * math.pi) * .35 * u : 1.0;
  c.save();
  c.rotate(tp * .7);
  for (var i = 0; i < 8; i++) {
    c.rotate(tau / 8);
    poli(c, const [(0, 0), (-4, -27), (4, -27)], const Color.fromRGBO(255, 232, 154, .55));
  }
  c.restore();
  c.save();
  c.scale(u * s);
  const fita = Color(0xFFFFD166);
  caixa(c, -12, -7, 24, 18, 3, const Color(0xFFF0525A));
  caixa(c, -14, -12, 28, 8, 3, const Color(0xFFFF7A80));
  caixa(c, -2.5, -12, 5, 23, 0, fita);
  for (final l in const [-1.0, 1.0]) {
    c.save();
    c.translate(5 * l, -15);
    c.rotate(-.5 * l);
    contorno(c, Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 10, height: 6.8)), fita, 3);
    c.restore();
  }
  c.restore();
}

double larguraDoTexto(String t, double tamanho) => PintorPodio.largura(t, tamanho, FontWeight.w500);

final _textos = <(String, double, Color), TextPainter>{};

/// Texto com a linha de base em [y], como no canvas do navegador.
void letras(Canvas c, String t, double x, double y, double tamanho, Color cor, {bool centro = true, double max = double.infinity}) {
  // Medir texto é caro na TV: o que se repete a cada quadro fica guardado.
  final TextPainter p;
  if (centro) {
    if (_textos.length > 80) _textos.clear();
    p = _textos[(t, tamanho, cor)] ??= PintorPodio.medir(t, tamanho, FontWeight.w500, cor);
  } else {
    p = PintorPodio.medir(t, tamanho, FontWeight.w500, cor);
  }
  final s = math.min(1.0, max / p.width);
  c.save();
  c.translate(x, y);
  c.scale(s);
  p.paint(c, Offset(centro ? -p.width / 2 : 0, -p.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
  c.restore();
  if (!centro) p.dispose();
}
