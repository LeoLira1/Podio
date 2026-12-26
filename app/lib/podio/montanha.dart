import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';

// Parte fixa da Escalada (docs/escalada.html), em 960 x 540, nas mesmas
// coordenadas. O sorteio é sempre o mesmo, então a montanha nunca muda.

const larguraCena = 960.0, alturaCena = 540.0, tau = math.pi * 2;
const degrausTopo = 16;

double lim(double v, double a, double b) => math.max(a, math.min(b, v));
double mix(double a, double b, double t) => a + (b - a) * t;
double suave(double x) => x * x * (3 - 2 * x);

/// Sorteio com semente, igual ao do modelo.
class Sorteio {
  Sorteio(this._s);

  int _s;
  double call() => (_s = (_s * 16807) % 2147483647) / 2147483647;
}

final _tinta = Paint();
final _traco = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void caixa(Canvas c, double x, double y, double w, double h, double r, Color f) =>
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), _tinta..color = f);
void bola(Canvas c, double x, double y, double r, Color f) => c.drawCircle(Offset(x, y), r, _tinta..color = f);
void oval(Canvas c, double x, double y, double rx, double ry, Color f) =>
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), _tinta..color = f);
void cheio(Canvas c, Path p, Color f) => c.drawPath(p, _tinta..color = f);
void contorno(Canvas c, Path p, Color f, double w) => c.drawPath(
  p,
  _traco
    ..color = f
    ..strokeWidth = w,
);

Path linha(List<(double, double)> p) {
  final r = Path()..moveTo(p.first.$1, p.first.$2);
  for (final (x, y) in p.skip(1)) {
    r.lineTo(x, y);
  }
  return r;
}

void poli(Canvas c, List<(double, double)> p, Color f) => cheio(c, linha(p)..close(), f);
void risco(Canvas c, List<(double, double)> p, Color f, double w) => contorno(c, linha(p), f, w);

// ------------------------------------------------------------------- trilha

const _v = [(30.0, 506.0), (822.0, 460.0), (242.0, 368.0), (648.0, 300.0), (412.0, 226.0), (495.0, 146.0)];

/// Pontos da trilha e a distância percorrida até cada um.
final List<(double, double, double)> trilha = () {
  final q = [_v.first];
  for (var i = 1; i < _v.length - 1; i++) {
    final (a, b, d) = (_v[i - 1], _v[i], _v[i + 1]);
    double dist((double, double) m, (double, double) n) => math.sqrt(math.pow(m.$1 - n.$1, 2) + math.pow(m.$2 - n.$2, 2));
    final (l1, l2) = (dist(a, b), dist(d, b));
    const r = 24;
    final s = (b.$1 + (a.$1 - b.$1) * r / l1, b.$2 + (a.$2 - b.$2) * r / l1);
    final e = (b.$1 + (d.$1 - b.$1) * r / l2, b.$2 + (d.$2 - b.$2) * r / l2);
    for (var k = 0; k <= 8; k++) {
      final t = k / 8, u = 1 - t;
      q.add((u * u * s.$1 + 2 * u * t * b.$1 + t * t * e.$1, u * u * s.$2 + 2 * u * t * b.$2 + t * t * e.$2));
    }
  }
  q.add(_v.last);
  var l = 0.0;
  return [
    for (var i = 0; i < q.length; i++)
      (q[i].$1, q[i].$2, l += i == 0 ? 0 : math.sqrt(math.pow(q[i].$1 - q[i - 1].$1, 2) + math.pow(q[i].$2 - q[i - 1].$2, 2))),
  ];
}();
final double comprimento = trilha.last.$3;

/// Distância na trilha até o degrau [n].
double arco(num n) => 96 + n * (comprimento - 112) / degrausTopo;

/// Ponto da trilha e para que lado ela vai (1 ou -1).
({double x, double y, double d}) ponto(double s) {
  s = lim(s, 0, comprimento);
  var i = 1;
  while (i < trilha.length - 1 && trilha[i].$3 < s) {
    i++;
  }
  final (a, b) = (trilha[i - 1], trilha[i]);
  final m = b.$3 - a.$3, t = (s - a.$3) / (m == 0 ? 1 : m);
  return (x: mix(a.$1, b.$1, t), y: mix(a.$2, b.$2, t), d: b.$1 >= a.$1 ? 1 : -1);
}

// --------------------------------------------------------- cenário sorteado

class Nuvem {
  const Nuvem(this.x, this.y, this.s, this.v, this.frente);

  final double x, y, s, v;
  final bool frente;
}

/// O que é sorteado uma vez só: montanha, serras do fundo, nuvens, estrelas e neve.
class Cenario {
  Cenario._() {
    final g = ui.PictureRecorder();
    _montanha(Canvas(g));
    montanha = g.endRecording();
    serra1 = _serra(330, 190, 14);
    serra2 = _serra(410, 170, 18);
    nuvens = [
      for (var i = 0; i < 9; i++)
        Nuvem(_r() * 1300 - 150, i < 6 ? 90 + _r() * 200 : 300 + _r() * 130, .6 + _r() * .8, 5 + _r() * 8, i >= 6),
    ];
    estrelas = [for (var i = 0; i < 80; i++) (_r() * larguraCena, _r() * 330, .7 + _r() * 1.5, _r() * 6)];
    flocos = [for (var i = 0; i < 46; i++) (_r() * larguraCena, _r() * alturaCena, 1.3 + _r() * 2.4, _r() * 6)];
  }

  static final Cenario unico = Cenario._();

  final _r = Sorteio(7);
  late final ui.Picture montanha;
  late final Path serra1, serra2;
  late final List<Nuvem> nuvens;
  late final List<(double, double, double, double)> estrelas, flocos;

  static const arquivo = 'assets/imagens/montanha.png';

  /// A montanha pronta em imagem, reaproveitada em todo quadro. Vem no APK, para
  /// a TV não ter de desenhar; um teste confere se é igual a [desenhar].
  ui.Image? imagem;
  Future<void>? _preparo;
  Future<void> preparar() => _preparo ??= () async {
    final dados = await rootBundle.load(arquivo);
    final codec = await ui.instantiateImageCodec(dados.buffer.asUint8List(dados.offsetInBytes, dados.lengthInBytes));
    imagem = (await codec.getNextFrame()).image;
  }();

  Future<ui.Image> desenhar() {
    final g = ui.PictureRecorder();
    Canvas(g)
      ..scale(2)
      ..drawPicture(montanha);
    return g.endRecording().toImage(larguraCena.toInt() * 2, alturaCena.toInt() * 2);
  }

  Path _serra(double b, double a, int n) {
    final p = [(-80.0, 560.0)];
    for (var i = 0; i <= n; i++) {
      p.add((-80 + i * (larguraCena + 160) / n, b - (i.isOdd ? a * (.55 + _r() * .45) : a * _r() * .3)));
    }
    return linha([...p, (larguraCena + 80, 560)])..close();
  }

  void _montanha(Canvas g) {
    const topo = (495.0, 124.0);
    final esq = <(double, double)>[], dir = <(double, double)>[];
    for (var i = 0; i <= 16; i++) {
      final t = i / 16, j = i > 0 && i < 16 ? (_r() - .5) * 13 : 0;
      esq.add((mix(-30, topo.$1, t) - (i < 16 ? 7 : 0), mix(545, topo.$2, t) + j));
      dir.add((mix(topo.$1, 1000, t) + (i > 0 ? 7 : 0), mix(topo.$2, 545, t) + j));
    }
    final tudo = linha([...esq, ...dir])..close();
    g.drawPath(
      tudo,
      Paint()
        ..shader = ui.Gradient.linear(const Offset(0, 120), const Offset(0, 540), const [Color(0xFF9C95DE), Color(0xFF7168C4), Color(0xFF4F7F8E), Color(0xFF3E8A5C)], [0, .42, .72, 1]),
    );
    g.save();
    g.clipPath(tudo);
    poli(g, [topo, for (var i = 1; i <= 9; i++) (495.0 + (i.isOdd ? 26 : -14) + i * 9, topo.$2 + i * 48), (1000, 560), (1000, 300), dir.first], const Color.fromRGBO(28, 20, 90, .24));
    for (var i = 0; i < 95; i++) {
      final y = 150 + _r() * 390, m = (y - 124) * 1.2, x = 495 + (_r() * 2 - 1) * m, s = 14 + _r() * 40;
      final p = [(x, y), (x + s * (.5 + _r() * .6), y + s * .8), (x - s * (.3 + _r() * .5), y + s * (.6 + _r() * .4))];
      poli(g, p, _r() > .5 ? const Color.fromRGBO(255, 255, 255, .055) : const Color.fromRGBO(20, 10, 70, .075));
    }
    const neve = Color(0xFFF3F1FF);
    poli(g, [(495, 100), (640, 250), for (var i = 0; i <= 14; i++) (610.0 - i * 17, (i.isOdd ? 196 : 222) + _r() * 20 - (i - 7).abs() * 2), (360, 250)], neve);
    poli(g, const [(495, 100), (640, 250), (560, 236), (540, 200), (522, 214), (512, 170)], const Color(0xFFCFCBF3));
    for (var i = 0; i < 16; i++) {
      final x = 370 + _r() * 270, y = 236 + _r() * 46, s = 6 + _r() * 12;
      poli(g, [(x - s, y), (x + s, y - 1), (x + s * .3, y + 4)], const Color.fromRGBO(243, 241, 255, .75));
    }
    g.restore();

    List<(double, double)> caminho(double dy) => [for (final p in trilha) (p.$1, p.$2 + dy)];
    risco(g, caminho(7), const Color.fromRGBO(25, 16, 70, .42), 17);
    risco(g, caminho(4), const Color(0xFF8A5A2E), 14);
    risco(g, caminho(0), const Color(0xFFF2C685), 12);
    risco(g, caminho(-3), const Color(0xFFFFE3B3), 3);
    for (var i = 1; i <= degrausTopo; i++) {
      final p = ponto(arco(i));
      caixa(g, p.x - 17, p.y - 4, 34, 8, 4, const Color(0xFFA86F38));
      caixa(g, p.x - 17, p.y - 5, 34, 5, 2.5, i % 4 > 0 ? const Color(0xFFD9A25E) : const Color(0xFFFFD166));
    }

    bool livre(double x, double y, double s) {
      for (var i = 1; i < trilha.length; i++) {
        final (q, p) = (trilha[i - 1], trilha[i]);
        for (var k = 0; k <= 12; k++) {
          final xx = mix(q.$1, p.$1, k / 12), yy = mix(q.$2, p.$2, k / 12);
          if ((xx - x).abs() < s * .85 + 6 && yy > y - s * 2.2 - 6 && yy < y + 13) return false;
        }
      }
      return true;
    }

    final arvores = <(double, double, double)>[];
    for (var i = 0; i < 900 && arvores.length < 88; i++) {
      final y = 318 + (math.pow(_r(), .7) as double) * 200, x = _r() * larguraCena, s = 9 + _r() * 8 + (y - 318) * .03;
      if ((x - 495).abs() < (y - 150) * 1.12 && livre(x, y, s)) arvores.add((x, y, s));
    }
    arvores.sort((a, b) => a.$2.compareTo(b.$2));
    for (final (x, y, s) in arvores) {
      oval(g, x + 3, y, s * .8, s * .2, const Color.fromRGBO(15, 20, 50, .22));
      caixa(g, x - 1.6, y - s * .4, 3.2, s * .45, 1, const Color(0xFF5B3A24));
      final (claro, escuro) = y < 400 ? (const Color(0xFF3F7C78), const Color(0xFF2F6467)) : (const Color(0xFF2F8F5B), const Color(0xFF236F49));
      for (var k = 0; k < 3; k++) {
        final b = y - s * .3 - k * s * .47, w = s * (.78 - k * .18);
        poli(g, [(x - w, b), (x, b - s * .8), (x + w, b)], claro);
        poli(g, [(x, b), (x, b - s * .8), (x + w, b)], escuro);
      }
      if (y < 400) poli(g, [(x - s * .2, y - s * 1.75), (x, y - s * 2.04), (x + s * .2, y - s * 1.75)], neve);
    }

    poli(g, [(0, 540), (0, 519), for (var x = 0; x <= larguraCena; x += 40) (x.toDouble(), 519 + math.sin(x * .012) * 5), (larguraCena, 540)], const Color(0xFF3FA065));
    for (var i = 0; i < 130; i++) {
      final x = _r() * larguraCena, y = 522 + _r() * 16;
      risco(g, [(x, y), (x + (_r() - .5) * 4, y - 5)], const Color(0xFF2E8350), 1.4);
      if (i % 6 == 0) bola(g, x + 6, y - 3, 1.9, const [Color(0xFFFFD166), Color(0xFFFF9BB8), Color(0xFFFFFFFF)][i % 3]);
    }
  }
}

// ---------------------------------------------------------------------- céu

const _k = [
  (0.0, [0xFF5C74C4, 0xFFFFCBA6, 0xFFA99BCB, 0xFF8783BB, 0xFFFFEDE2]),
  (.3, [0xFF3B8CE0, 0xFFC9EBFF, 0xFF9CC1E4, 0xFF76A3D3, 0xFFFFFFFF]),
  (.62, [0xFF4C3C93, 0xFFFF9C5E, 0xFFB56B97, 0xFF84508E, 0xFFFFD6BA]),
  (.82, [0xFF0E1440, 0xFF4A4C99, 0xFF353878, 0xFF292C64, 0xFF9DA3E2]),
  (1.0, [0xFF090D30, 0xFF33387F, 0xFF2B2E69, 0xFF212455, 0xFF949ADD]),
];

/// Cores do céu (alto e baixo), das duas serras e da luz sobre a montanha.
/// [t] vai do amanhecer (0) à noite (1).
List<Color> ceu(double t) {
  var i = 1;
  while (i < _k.length - 1 && _k[i].$1 < t) {
    i++;
  }
  final (a, b) = (_k[i - 1], _k[i]);
  final u = lim((t - a.$1) / (b.$1 - a.$1), 0, 1);
  return [for (var j = 0; j < 5; j++) Color.lerp(Color(a.$2[j]), Color(b.$2[j]), u)!];
}
