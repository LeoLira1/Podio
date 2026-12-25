import 'package:flutter/widgets.dart';

/// Desenhos copiados do layout aprovado (docs/layout.html), com as mesmas
/// coordenadas. Os que não existem lá seguem o mesmo traço e as mesmas cores.

/// Converte o atributo "d" de um SVG em [Path]. Entende só o que usamos.
Path caminho(String d) {
  final partes = RegExp(
    r'[MLHVCQAZmlhvcqaz]|-?\d*\.?\d+',
  ).allMatches(d).map((m) => m[0]!).toList();
  final p = Path();
  var i = 0;
  var cmd = '';
  var x = 0.0, y = 0.0, x0 = 0.0, y0 = 0.0;
  double n() => double.parse(partes[i++]);
  while (i < partes.length) {
    if (RegExp('[A-Za-z]').hasMatch(partes[i])) {
      cmd = partes[i++];
    } else if (cmd == 'M') {
      cmd = 'L';
    } else if (cmd == 'm') {
      cmd = 'l';
    }
    final rel = cmd == cmd.toLowerCase();
    final bx = rel ? x : 0.0, by = rel ? y : 0.0;
    switch (cmd.toUpperCase()) {
      case 'M':
        x = x0 = bx + n();
        y = y0 = by + n();
        p.moveTo(x, y);
      case 'L':
        x = bx + n();
        y = by + n();
        p.lineTo(x, y);
      case 'H':
        x = bx + n();
        p.lineTo(x, y);
      case 'V':
        y = by + n();
        p.lineTo(x, y);
      case 'Q':
        final a = bx + n(), b = by + n();
        x = bx + n();
        y = by + n();
        p.quadraticBezierTo(a, b, x, y);
      case 'C':
        final a = bx + n(), b = by + n(), c = bx + n(), e = by + n();
        x = bx + n();
        y = by + n();
        p.cubicTo(a, b, c, e, x, y);
      case 'A':
        final rx = n(), ry = n(), giro = n(), grande = n(), horario = n();
        x = bx + n();
        y = by + n();
        p.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: giro,
          largeArc: grande == 1,
          clockwise: horario == 1,
        );
      case 'Z':
        p.close();
        x = x0;
        y = y0;
    }
  }
  return p;
}

final _cache = <String, Path>{};
Path _c(String d) => _cache[d] ??= caminho(d);

extension on Canvas {
  void forma(String d, int cor) => drawPath(_c(d), Paint()..color = Color(cor));
  void traco(String d, int cor, double largura) => drawPath(
    _c(d),
    Paint()
      ..color = Color(cor)
      ..style = PaintingStyle.stroke
      ..strokeWidth = largura,
  );
  void bola(double x, double y, double r, int cor) =>
      drawCircle(Offset(x, y), r, Paint()..color = Color(cor));
  void caixa(double x, double y, double w, double h, double r, int cor) =>
      drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        Paint()..color = Color(cor),
      );
}

/// 0 = acordado e colorido, 1 = com sono, 2 = dormindo e sem cor.
int humor(int faltas) => faltas.clamp(0, 2);

/// Desenha em uma área de 84 x 84.
void desenharPessoa(Canvas c, String id, int humor) =>
    id == 'leo' ? _leo(c, humor) : _fran(c, humor);

void _fran(Canvas c, int humor) {
  final cinza = humor == 2;
  final cabelo = cinza ? 0xFF2C2C2C : 0xFF4A1B0C;
  c.bola(42, 42, 40, cinza ? 0xFF444444 : 0xFF712B13);
  c.forma('M22 34Q22 13 42 13Q62 13 62 34V58H22Z', cabelo);
  c.forma(
    'M16 76Q18 57 42 57Q66 57 68 76Q42 90 16 76Z',
    cinza ? 0xFF878787 : 0xFFF0997B,
  );
  c.caixa(36, 46, 12, 14, 0, cinza ? 0xFFA9927F : 0xFFD9A27C);
  c.bola(42, 36, 16, cinza ? 0xFFC2AA96 : 0xFFE8B48E);
  c.forma('M26 34Q28 19 44 19Q57 20 58 34Q48 32 43 25Q37 32 26 34Z', cabelo);
  _rosto(c, humor, 36, 48, 37, 42);
}

void _leo(Canvas c, int humor) {
  final cinza = humor == 2;
  c.bola(42, 42, 40, cinza ? 0xFF444444 : 0xFF0C447C);
  c.forma(
    'M16 76Q18 56 42 56Q66 56 68 76Q42 90 16 76Z',
    cinza ? 0xFF878787 : 0xFF85B7EB,
  );
  c.caixa(35, 46, 14, 14, 0, cinza ? 0xFFA9927F : 0xFFD9A27C);
  c.bola(42, 35, 17, cinza ? 0xFFC2AA96 : 0xFFE8B48E);
  c.forma('M25 33Q24 15 42 15Q60 15 59 33Q52 24 42 25Q32 24 25 33Z', 0xFF2C2C2C);
  _rosto(c, humor, 35.5, 48.5, 36, 42);
}

void _rosto(Canvas c, int humor, double e, double d, double olhos, double boca) {
  const preto = 0xFF2C2C2C;
  switch (humor) {
    case 0:
      c.bola(e, olhos, 2, preto);
      c.bola(d, olhos, 2, preto);
      final sorriso = 'M34 ${boca}Q42 ${boca + 10} 50 ${boca}Z';
      c.forma(sorriso, 0xFFFFFFFF);
      c.traco(sorriso, preto, 1);
    case 1:
      // Pálpebras pela metade e um bocejo pequeno.
      for (final x in [e, d]) {
        c.forma('M${x - 2.6} ${olhos}Q$x ${olhos + 5} ${x + 2.6} ${olhos}Z', preto);
        c.traco('M${x - 3.6} ${olhos}H${x + 3.6}', preto, 1.6);
      }
      c.drawOval(
        Rect.fromCenter(center: Offset(42, boca + 3.5), width: 7, height: 5),
        Paint()..color = const Color(preto),
      );
    default:
      c.traco(
        'M32 36Q36 39 39 36M45 36Q48 39 52 36',
        preto,
        2,
      );
      c.bola(42, 44, 2.5, preto);
  }
}

/// Mesmas coordenadas do HTML: assentado no degrau do 2º lugar (centro x = 62,
/// topo do degrau y = 200).
void desenharSofa(Canvas c) {
  c.caixa(28, 146, 68, 34, 10, 0xFF7F77DD);
  c.caixa(18, 162, 16, 30, 7, 0xFF534AB7);
  c.caixa(90, 162, 16, 30, 7, 0xFF534AB7);
  c.caixa(32, 170, 60, 20, 4, 0xFFAFA9EC);
  c.caixa(26, 191, 6, 9, 0, 0xFF878787);
  c.caixa(92, 191, 6, 9, 0, 0xFF878787);
  c.bola(53, 160, 2.5, 0xFF26215C);
  c.bola(71, 160, 2.5, 0xFF26215C);
  c.traco('M53 166Q62 174 71 166', 0xFF26215C, 2);
}

void desenharCoroa(Canvas c) =>
    c.forma('M150 60L146 34L159 46L170 28L181 46L194 34L190 60Z', 0xFFEF9F27);

/// O X da falta, com o centro na origem.
void desenharX(Canvas c, {double opacidade = 1}) => c.drawPath(
  _c('M-9 -9L9 9M9 -9L-9 9'),
  Paint()
    ..color = const Color(0xFFE24B4A).withValues(alpha: opacidade)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 7
    ..strokeCap = StrokeCap.round,
);

/// Ícones de 24 x 24 da grade da semana.
const icones = {
  'treino': 'M5 12l5 5l10 -10',
  'falta': 'M18 6l-12 12M6 6l12 12',
  'folga':
      'M12 3c.132 0 .263 0 .393 0a7.5 7.5 0 0 0 7.92 12.446a9 9 0 1 1 -8.313 -12.454z',
  'doente': 'M10 13.5a4 4 0 1 0 4 0v-8.5a2 2 0 0 0 -4 0v8.5M10 9l4 0',
  'preguica':
      'M4 11a2 2 0 0 1 2 2v1h12v-1a2 2 0 1 1 4 0v5a1 1 0 0 1 -1 1h-18a1 1 0 0 1 -1 -1v-5a2 2 0 0 1 2 -2M4 11v-3a3 3 0 0 1 3 -3h10a3 3 0 0 1 3 3v3M12 5v9',
  'viagem':
      'M16 10h4a2 2 0 0 1 0 4h-4l-4 7h-3l2 -7h-4l-2 2h-3l2 -4l-2 -4h3l2 2h4l-2 -7h3z',
};

void desenharIcone(Canvas c, String tipo, Offset centro, double lado, Color cor) {
  final tinta = Paint()
    ..color = cor
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  c.save();
  c.translate(centro.dx - lado / 2, centro.dy - lado / 2);
  c.scale(lado / 24);
  final d = icones[tipo];
  if (d == null) {
    c.drawCircle(const Offset(12, 12), 4, tinta);
  } else {
    c.drawPath(_c(d), tinta);
  }
  c.restore();
}

class _PintorAvatar extends CustomPainter {
  const _PintorAvatar(this.id, this.humor);

  final String id;
  final int humor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 84);
    if (id == 'sofa') {
      canvas.translate(42 - 62, 42 - 173);
      desenharSofa(canvas);
    } else {
      desenharPessoa(canvas, id, humor);
    }
  }

  @override
  bool shouldRepaint(_PintorAvatar o) => o.id != id || o.humor != humor;
}

class Avatar extends StatelessWidget {
  const Avatar(this.id, {super.key, this.faltas = 0, this.lado = 84});

  final String id;
  final int faltas;
  final double lado;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(lado), painter: _PintorAvatar(id, humor(faltas)));
}

class Icone extends StatelessWidget {
  const Icone(this.tipo, {super.key, this.lado = 24, required this.cor});

  final String tipo;
  final double lado;
  final Color cor;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(lado), painter: _PintorIcone(tipo, cor));
}

class _PintorIcone extends CustomPainter {
  const _PintorIcone(this.tipo, this.cor);

  final String tipo;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) =>
      desenharIcone(canvas, tipo, size.center(Offset.zero), size.width, cor);

  @override
  bool shouldRepaint(_PintorIcone o) => o.tipo != tipo || o.cor != cor;
}
