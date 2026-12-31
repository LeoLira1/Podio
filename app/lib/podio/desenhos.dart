import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../participantes.dart';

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
  void traco(String d, int cor, double largura, {bool redondo = false}) => drawPath(
    _c(d),
    Paint()
      ..color = Color(cor)
      ..style = PaintingStyle.stroke
      ..strokeCap = redondo ? StrokeCap.round : StrokeCap.butt
      ..strokeWidth = largura,
  );
  void bola(double x, double y, double r, int cor) =>
      drawCircle(Offset(x, y), r, Paint()..color = Color(cor));
  void aro(double x, double y, double r, int cor, double largura) => drawCircle(
    Offset(x, y),
    r,
    Paint()
      ..color = Color(cor)
      ..style = PaintingStyle.stroke
      ..strokeWidth = largura,
  );
  void caixa(double x, double y, double w, double h, double r, int cor) =>
      drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        Paint()..color = Color(cor),
      );
}

/// 0 = acordado e colorido, 1 = com sono, 2 = dormindo e sem cor, 3 = velhinho.
int humor(int faltas) => faltas.clamp(0, 3);

/// Desenha em uma área de 84 x 84.
void desenharPessoa(Canvas c, String id, int humor) => participante(id).avatar(c, humor);

void avatarLeo(Canvas c, int humor) => humor == 3 ? _leoVelhinho(c) : _leo(c, humor);
void avatarFran(Canvas c, int humor) => humor == 3 ? _franVelhinha(c) : _fran(c, humor);
void avatarFlavio(Canvas c, int humor) => humor == 3 ? _flavioVelhinho(c) : _flavio(c, humor);

/// Copiado de docs/leo_velhinho.svg.txt.
void _leoVelhinho(Canvas c) {
  c.bola(42, 42, 40, 0xFF5E5E5E);
  c.forma('M16 76Q18 56 42 56Q66 56 68 76Q42 90 16 76Z', 0xFF5DCAA5);
  c.caixa(35, 46, 14, 14, 0, 0xFFD9A27C);
  c.forma('M35 56L42 63L49 56L54 58L42 72L30 58Z', 0xFF0F6E56);
  c.bola(42, 76, 1.6, 0xFFE1F5EE);
  c.bola(25, 37, 4, 0xFFD9A27C);
  c.bola(59, 37, 4, 0xFFD9A27C);
  c.bola(42, 33, 18, 0xFFE8B48E);
  c.forma('M24 27Q19 29 20 35Q21 40 26 41Q24 34 27 28ZM60 27Q65 29 64 35Q63 40 58 41Q60 34 57 28Z', 0xFFEFEFEF);
  c.traco('M40 15Q37 9 42 7M43 15Q44 9 49 9', 0xFFEFEFEF, 1.4, redondo: true);
  c.traco('M34 20Q37 17.5 40 17.5', 0xFFF7E0D0, 2.4, redondo: true);
  c.traco('M35 23.5Q42 22 49 23.5M36.5 26.3Q42 25.2 47.5 26.3', 0xFFB87F5C, 1, redondo: true);
  c.traco('M31 30Q35 27.5 39 30M45 30Q49 27.5 53 30', 0xFFEFEFEF, 2.6, redondo: true);
  c.traco('M33.5 35.5Q35.5 33.5 37.5 35.5M46.5 35.5Q48.5 33.5 50.5 35.5', 0xFF2C2C2C, 1.6, redondo: true);
  c.aro(35.5, 35.5, 4.8, 0xFF2C2C2C, 1.4);
  c.aro(48.5, 35.5, 4.8, 0xFF2C2C2C, 1.4);
  c.traco('M40.3 35.5Q42 34 43.7 35.5', 0xFF2C2C2C, 1.4);
  c.traco('M39 47.5Q42 46 45 47.5', 0xFF2C2C2C, 1.6, redondo: true);
  c.forma('M42 41.5Q37 39.5 34 43Q32 45.5 29.5 44.5Q32 49.5 37 47.5Q40.5 46 42 43.5Q43.5 46 47 47.5Q52 49.5 54.5 44.5Q52 45.5 50 43Q47 39.5 42 41.5Z', 0xFFFFFFFF);
  c.bola(42, 40, 2.6, 0xFFD9A27C);
  c.traco('M18 80V57Q18 51 13 51Q8 51 8 56', 0xFF854F0B, 3.5, redondo: true);
  c.bola(18, 68, 4, 0xFFE8B48E);
}

/// Copiado de docs/fran_velhinha.svg.txt.
void _franVelhinha(Canvas c) {
  c.bola(42, 42, 40, 0xFF5E5E5E);
  c.bola(42, 13, 8, 0xFFD1D1D1);
  c.traco('M37 11Q42 7 47 11M37 15Q42 11 47 15', 0xFFB3B3B3, 1.2);
  c.forma('M23 38Q21 17 42 17Q63 17 61 38Q61 46 56 48H28Q23 46 23 38Z', 0xFFD1D1D1);
  c.forma('M16 76Q18 57 42 57Q66 57 68 76Q42 90 16 76Z', 0xFFAFA9EC);
  c.caixa(36, 47, 12, 13, 0, 0xFFD9A27C);
  c.forma('M24 62Q33 58 36 56L42 66L48 56Q51 58 60 62L42 79Z', 0xFF7F77DD);
  c.bola(42, 66, 2.5, 0xFFFAC775);
  c.bola(42, 37, 16, 0xFFE8B48E);
  c.forma('M26 35Q27 20 42 20Q57 20 58 35Q53 27 42 26Q31 27 26 35Z', 0xFFEFEFEF);
  c.traco('M36 29.5Q42 28 48 29.5', 0xFFB87F5C, 1, redondo: true);
  c.traco('M32 45Q34 47 34 50M52 45Q50 47 50 50M28 40L30 41M56 40L54 41', 0xFFB87F5C, 1.2, redondo: true);
  c.traco('M33.5 37.5Q35.5 35.5 37.5 37.5M46.5 37.5Q48.5 35.5 50.5 37.5', 0xFF2C2C2C, 1.6, redondo: true);
  c.aro(35.5, 37, 5, 0xFF534AB7, 1.6);
  c.aro(48.5, 37, 5, 0xFF534AB7, 1.6);
  c.traco('M40.5 37Q42 35.5 43.5 37', 0xFF534AB7, 1.6);
  c.traco('M38 47.5Q42 45.5 46 47.5', 0xFF2C2C2C, 1.6, redondo: true);
  c.traco('M66 80V57Q66 51 71 51Q76 51 76 56', 0xFF854F0B, 3.5, redondo: true);
  c.bola(66, 68, 4, 0xFFE8B48E);
}

/// Copiado de docs/flavio.svg.txt. Com sono e sem cor, só o rosto e as cores mudam.
void _flavio(Canvas c, int humor) {
  final cinza = humor == 2;
  int cor(int viva, int apagada) => cinza ? apagada : viva;
  final barba = cor(0xFF2C2320, 0xFF2C2C2C), cabelo = cor(0xFF241C1A, 0xFF242424), sombra = cor(0xFFB98058, 0xFF94806F);
  c.bola(42, 42, 40, cor(0xFF1E5B3C, 0xFF444444));
  c.forma('M16 76Q18 56 42 56Q66 56 68 76Q42 90 16 76Z', cor(0xFF26282E, 0xFF878787));
  c.caixa(35, 46, 14, 14, 0, sombra);
  _corrente(c, cor(0xFFEFC14A, 0xFFB3B3B3));
  c.bola(25, 37, 3.6, sombra);
  c.bola(59, 37, 3.6, sombra);
  c.bola(42, 35, 17, cor(0xFFCF9A70, 0xFFAE9A88));
  c.forma(_barba, barba);
  c.forma('M24.8 34Q23 14.5 41 14Q61 13.5 59.2 34Q57.5 30 56.5 26Q50 23.5 42 24.5Q33 23.5 27.5 26Q26.5 30 24.8 34Z', cabelo);
  c.traco('M31.5 31.2Q35 29 39 31M45 31Q49 29 52.5 31.2', cabelo, 2, redondo: true);
  switch (humor) {
    case 0:
      c.bola(35.5, 35.5, 2, 0xFF2C2C2C);
      c.bola(48.5, 35.5, 2, 0xFF2C2C2C);
      c.forma('M36 43.5Q42 50.5 48 43.5Z', 0xFFFFFFFF);
      c.traco('M36 43.5Q42 50.5 48 43.5Z', cabelo, .8);
    case 1:
      for (final x in const [35.5, 48.5]) {
        c.forma('M${x - 2.6} 35.5Q$x 40.5 ${x + 2.6} 35.5Z', 0xFF2C2C2C);
        c.traco('M${x - 3.6} 35.5H${x + 3.6}', 0xFF2C2C2C, 1.6);
      }
      c.drawOval(Rect.fromCenter(center: const Offset(42, 46.5), width: 7, height: 5), Paint()..color = const Color(0xFF9A5A4A));
    default:
      c.traco('M32 35.5Q35.5 38.5 39 35.5M45 35.5Q48.5 38.5 52 35.5', 0xFF2C2C2C, 2);
      c.bola(42, 46.5, 2.5, 0xFF8A8A8A);
  }
  _chapeu(c, cinza);
}

/// Copiado de docs/flavio_velhinho.svg.txt.
void _flavioVelhinho(Canvas c) {
  c.bola(42, 42, 40, 0xFF5E5E5E);
  c.forma('M16 76Q18 56 42 56Q66 56 68 76Q42 90 16 76Z', 0xFF26282E);
  c.caixa(35, 46, 14, 14, 0, 0xFFB98058);
  _corrente(c, 0xFFEFC14A);
  c.bola(25, 37, 3.6, 0xFFB98058);
  c.bola(59, 37, 3.6, 0xFFB98058);
  c.bola(42, 34, 17.5, 0xFFCF9A70);
  c.forma(_barba, 0xFFF2F2F2);
  c.forma('M24.5 34Q22 24 28 20Q29 26 27.5 28Q26 31 24.5 34ZM59.5 34Q62 24 56 20Q55 26 56.5 28Q58 31 59.5 34Z', 0xFFEFEFEF);
  c.traco('M31 30.5Q35 28 39 30.5M45 30.5Q49 28 53 30.5', 0xFFEFEFEF, 2.6, redondo: true);
  c.traco('M33.5 36Q35.5 34 37.5 36M46.5 36Q48.5 34 50.5 36', 0xFF2C2C2C, 1.6, redondo: true);
  c.traco('M38.5 46.5Q42 44.8 45.5 46.5', 0xFF6B4A3A, 1.6, redondo: true);
  c.traco('M18 80V57Q18 51 13 51Q8 51 8 56', 0xFF854F0B, 3.5, redondo: true);
  c.bola(18, 68, 4, 0xFFCF9A70);
  _chapeu(c, false);
}

const _barba = 'M25.2 38Q25 53 42 53.5Q59 53 58.8 38Q57 43.5 52.5 43Q47 38.8 42 40.6Q37 38.8 31.5 43Q27 43.5 25.2 38Z';

void _corrente(Canvas c, int cor) {
  c.traco('M34.5 57Q36 69 42 73Q48 69 49.5 57', cor, 1.3, redondo: true);
  c.traco('M42 73V78M40.2 75H43.8', cor, 1.3, redondo: true);
}

void _chapeu(Canvas c, bool cinza) {
  c.forma('M28 23Q28 5 35.5 5Q39 5 42 8Q45 5 48.5 5Q56 5 56 23Z', cinza ? 0xFF8F8780 : 0xFFC08A4E);
  c.traco('M42 8Q41 12 42 15', cinza ? 0xFF6B6560 : 0xFF8F6231, 1.4, redondo: true);
  c.forma('M28.2 18.5Q42 22 55.8 18.5L56.2 24H27.8Z', cinza ? 0xFF3A3634 : 0xFF4A2C14);
  c.caixa(39.5, 19.7, 5, 4, 1, cinza ? 0xFFB3B3B3 : 0xFFEFC14A);
  c.forma('M12 17Q14 25 28 23Q42 21 56 23Q70 25 72 17Q74 27 60 28.5Q42 25.5 24 28.5Q10 27 12 17Z', cinza ? 0xFF7D756E : 0xFFA87440);
}

/// Nuvem de fumaça da troca de avatar, na mesma área de 84 x 84. [u] vai de 0
/// a 1; no meio ela cobre o avatar inteiro.
void desenharFumaca(Canvas c, double u) {
  if (u <= 0 || u >= 1) return;
  final cheia = math.sin(math.pi * u);
  final opacidade = (cheia * 1.6).clamp(0.0, 1.0);
  void bolha(double x, double y, double r, int cor) => c.drawCircle(
    Offset(x, y), r, Paint()..color = Color(cor).withValues(alpha: opacidade));
  bolha(42, 42, 45 * cheia, 0xFFB3B3B3);
  for (var i = 0; i < 9; i++) {
    final a = i * 2 * math.pi / 9 + u * 0.9;
    final longe = 20 + 22 * cheia;
    bolha(42 + math.cos(a) * longe, 42 + math.sin(a) * longe, (i.isEven ? 17 : 13) * cheia, i.isEven ? 0xFFD1D1D1 : 0xFFC2C2C2);
  }
  bolha(36, 34, 20 * cheia, 0xFFE4E4E4);
}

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
  'montanha': 'M3 20l7 -13l4 7l2 -3l5 9zM10 7v-5l5 2l-5 2',
  'treino': 'M5 12l5 5l10 -10',
  'falta': 'M18 6l-12 12M6 6l12 12',
  'folga':
      'M12 3c.132 0 .263 0 .393 0a7.5 7.5 0 0 0 7.92 12.446a9 9 0 1 1 -8.313 -12.454z',
  // Treino no fim de semana: estrela cheia.
  'bonus': 'M12 3l2.7 5.8 6.3.8-4.6 4.3 1.2 6.3L12 17.1 6.4 20.2l1.2-6.3L3 9.6l6.3-.8z',
  'doente': 'M10 13.5a4 4 0 1 0 4 0v-8.5a2 2 0 0 0 -4 0v8.5M10 9l4 0',
  // Usados no calendário (docs/calendario.html).
  'cal_doente': 'M8 8V6a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2M6 8h12a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2zM10 14h4M12 12v4',
  'cal_viagem': 'M9 7V5a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2M7 7h10a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2zM9 11v5M15 11v5',
  'ant': 'M15 6l-6 6l6 6',
  'prox': 'M9 6l6 6l-6 6',
  'calendario': 'M4 7a2 2 0 0 1 2 -2h12a2 2 0 0 1 2 2v12a2 2 0 0 1 -2 2h-12a2 2 0 0 1 -2 -2zM16 3v4M8 3v4M4 11h16',
  'preguica':
      'M4 11a2 2 0 0 1 2 2v1h12v-1a2 2 0 1 1 4 0v5a1 1 0 0 1 -1 1h-18a1 1 0 0 1 -1 -1v-5a2 2 0 0 1 2 -2M4 11v-3a3 3 0 0 1 3 -3h10a3 3 0 0 1 3 3v3M12 5v9',
  'viagem':
      'M16 10h4a2 2 0 0 1 0 4h-4l-4 7h-3l2 -7h-4l-2 2h-3l2 -4l-2 -4h3l2 2h4l-2 -7h3z',
};

void desenharIcone(Canvas c, String tipo, Offset centro, double lado, Color cor, {double traco = 2}) {
  final tinta = Paint()
    ..color = cor
    ..style = PaintingStyle.stroke
    ..strokeWidth = traco
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  c.save();
  c.translate(centro.dx - lado / 2, centro.dy - lado / 2);
  c.scale(lado / 24);
  final d = icones[tipo];
  if (d == null) {
    c.drawCircle(const Offset(12, 12), 4, tinta);
  } else {
    if (tipo == 'bonus') c.drawPath(_c(d), Paint()..color = cor);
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
