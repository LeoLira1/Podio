import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../modelo.dart';
import 'desenhos.dart';

/// Onde fica cada parte da tela. O desenho do pódio é o mesmo nas duas.
class Medidas {
  const Medidas({
    required this.tamanho, required this.raio,
    required this.manchete, required this.fonteManchete, required this.centroManchete,
    required this.origemSvg, required this.escalaSvg,
    required this.dias, required this.fonteDias, required this.linhas,
    required this.nomeX, required this.fonteNome, required this.ajusteNome,
    required this.celulaX, required this.celula, required this.vao, required this.icone,
    required this.contadores, required this.numero, required this.fonteNumero,
    required this.rotulo, required this.fonteRotulo,
    required this.botao, required this.fonteBotao, required this.ajusteBotao,
    this.quebrarBotao = 340,
  });

  final Size tamanho;
  final double raio;
  final Rect manchete;
  final double fonteManchete, centroManchete;
  final Offset origemSvg;
  final double escalaSvg;

  /// Centro vertical de "Seg, Ter..." e topo das linhas de Leo e Fran.
  final double dias, fonteDias;
  final List<double> linhas;
  final double nomeX, fonteNome, ajusteNome;
  final double celulaX, vao, icone;
  final Size celula;
  final List<Rect> contadores;

  /// Distância do topo do contador até o centro do número e do rótulo.
  final double numero, fonteNumero, rotulo, fonteRotulo;
  final Rect botao;
  final double fonteBotao, ajusteBotao;

  /// Largura do texto (na fonte cheia) a partir da qual o botão usa duas linhas.
  final double quebrarBotao;
}

/// Celular: exatamente o HTML aprovado, com 360 de largura lógica. Os pequenos
/// ajustes de texto imitam o arredondamento do navegador.
const medidasCelular = Medidas(
  tamanho: Size(360, 592.515625), raio: 8,
  manchete: Rect.fromLTWH(12, 12, 336, 45.1875), fonteManchete: 18, centroManchete: 33.6,
  origemSvg: Offset(12, 57.1875), escalaSvg: 336 / 340,
  dias: 348, fonteDias: 12, linhas: [361.734375, 401.734375],
  nomeX: 12, fonteNome: 14, ajusteNome: -1.33,
  celulaX: 60, celula: Size(264 / 7, 36), vao: 4, icone: 20,
  contadores: [Rect.fromLTWH(12, 449.734375, 164, 73.78125), Rect.fromLTWH(184, 449.734375, 164, 73.78125)],
  numero: 27.8, fonteNumero: 36, rotulo: 56.35, fonteRotulo: 13,
  botao: Rect.fromLTWH(12, 535.515625, 336, 45), fonteBotao: 15, ajusteBotao: -1,
);

/// TV: as mesmas peças, deitadas para preencher a tela 16:9 inteira.
const medidasTv = Medidas(
  tamanho: Size(960, 540), raio: 12,
  manchete: Rect.fromLTWH(20, 20, 920, 68), fonteManchete: 36, centroManchete: 53,
  origemSvg: Offset(11, 92), escalaSvg: 1.553,
  dias: 116, fonteDias: 18, linhas: [134, 206],
  nomeX: 552, fonteNome: 24, ajusteNome: -1,
  celulaX: 616, celula: Size(42, 64), vao: 5, icone: 30,
  contadores: [Rect.fromLTWH(552, 288, 188, 118), Rect.fromLTWH(752, 288, 188, 118)],
  numero: 44, fonteNumero: 60, rotulo: 92, fonteRotulo: 17,
  botao: Rect.fromLTWH(552, 424, 388, 95), fonteBotao: 24, ajusteBotao: -1,
  quebrarBotao: 372,
);

/// Centro (pela posição) e topo e cores (pela colocação) do degrau, nas
/// coordenadas do SVG. No empate, dois degraus têm a mesma altura.
const _centro = [170.0, 62.0, 278.0];
const _topo = [150.0, 200.0, 228.0];
const _corDegrau = [Color(0xFFFAC775), Color(0xFFB3B3B3), Color(0xFFD9A27C)];
const _corTexto = [Color(0xFF412402), Color(0xFF2C2C2C), Color(0xFF412402)];
const _vermelhoEscuro = Color(0xFF791F1F);
const _branco = Color(0xFFFFFFFF);

/// O que mudou entre dois estados e precisa de animação.
class Mudanca {
  Mudanca(this.antes, this.depois) {
    final mesmaSemana = antes.semana == depois.semana;
    for (final p in ['leo', 'fran']) {
      if (depois.lugar(p).faltas > (mesmaSemana ? antes.lugar(p).faltas : 0)) {
        faltou.add(p);
      }
      int treinos(Estado e) => e.dias(p).where((d) => d == 'treino' || d == 'bonus').length;
      final (velhoAntes, velho) = (antes.velhinho(p), depois.velhinho(p));
      if (velho && !velhoAntes) envelheceu.add(p);
      if (velhoAntes && !velho) rejuvenesceu.add(p);
      if (treinos(depois) > (mesmaSemana ? treinos(antes) : 0)) treinou.add(p);
    }
    trocou = List.generate(3, (i) => i)
        .any((i) => antes.podio[i].id != depois.podio[i].id || antes.podio[i].colocacao != depois.podio[i].colocacao);
  }

  final Estado antes, depois;
  final faltou = <String>{};
  final treinou = <String>{};

  /// Passou para 3 faltas ou mais, ou voltou a ter menos de 3.
  final envelheceu = <String>{};
  final rejuvenesceu = <String>{};
  late final bool trocou;

  bool get animar => trocou || faltou.isNotEmpty || treinou.isNotEmpty || envelheceu.isNotEmpty || rejuvenesceu.isNotEmpty;
}

/// Momento (0 a 1) em que o X bate no avatar e o som toca.
const instanteImpacto = 0.2;

double _fase(double t, double de, double ate) =>
    ((t - de) / (ate - de)).clamp(0.0, 1.0);

class PintorPodio extends CustomPainter {
  PintorPodio(this.estado, {this.medidas = medidasCelular, this.mudanca, this.t = 1, this.manchete, this.foco = false});

  final Estado estado;
  final Medidas medidas;
  final Mudanca? mudanca;

  /// Andamento da animação. Em 1 é exatamente o layout aprovado.
  final double t;

  /// Substitui a manchete (dados desatualizados).
  final String? manchete;
  final bool foco;

  bool get _parado => mudanca == null || t >= 1;

  /// Textos, grade e contadores trocam no meio do movimento.
  Estado get _textos => _parado || t > 0.5 ? estado : mudanca!.antes;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / medidas.tamanho.width);
    final e = _textos;

    pintarCaixa(
      canvas,
      medidas.manchete,
      e.temFalta ? const Color(0xFFA32D2D) : const Color(0xFF085041),
      medidas.raio,
    );
    escrever(canvas, manchete ?? e.manchete, Offset(medidas.manchete.center.dx, medidas.centroManchete), medidas.fonteManchete, _branco, max: medidas.manchete.width - 12);

    canvas.save();
    canvas.translate(medidas.origemSvg.dx, medidas.origemSvg.dy);
    canvas.scale(medidas.escalaSvg);
    canvas.translate(0, -20);
    _desenharPodio(canvas);
    canvas.restore();

    _desenharSemana(canvas, e);
    _desenharMes(canvas, e);
    _desenharBotao(canvas, e);
    canvas.restore();
  }

  // ---------------------------------------------------------------- pódio

  void _desenharPodio(Canvas canvas) {
    final m = _parado ? null : mudanca;
    final anda = Curves.easeInOutCubic.transform(_fase(t, 0.38, 0.88));
    final salto = _fase(t, 0.02, 0.36);

    final atores = {
      for (final p in estado.podio)
        p.id: () {
          final b = p.posicao - 1;
          final a = m == null ? b : m.antes.lugar(p.id).posicao - 1;
          final cb = p.colocacao - 1;
          final ca = m == null ? cb : m.antes.lugar(p.id).colocacao - 1;
          var topo = _topo[ca] + (_topo[cb] - _topo[ca]) * anda;
          var pulo = 0.0;
          if (m != null && a == b && ca == cb) {
            // Sem trocar de lugar, o degrau cede e volta à altura aprovada.
            final onda = math.sin(math.pi * anda);
            if (m.faltou.contains(p.id)) topo += 16 * onda;
            if (p.id == 'sofa' && m.faltou.isNotEmpty) topo -= 12 * onda;
          }
          if (m != null && m.treinou.contains(p.id)) {
            pulo = -24 * math.sin(2 * math.pi * salto).abs() * (1 - salto * 0.5);
          }
          var tremor = 0.0;
          if (m != null && m.faltou.contains(p.id)) {
            final u = _fase(t, instanteImpacto, 0.36);
            tremor = 4 * math.sin(u * math.pi * 6) * (1 - u);
          }
          // Vira velhinho: treme cada vez mais até sumir na fumaça. A volta é o contrário.
          if (m != null && m.envelheceu.contains(p.id) && t < 0.5) {
            final u = _fase(t, instanteImpacto, 0.48);
            tremor = 4 * math.sin(u * math.pi * 14) * (0.4 + 0.6 * u);
          }
          if (m != null && m.rejuvenesceu.contains(p.id) && t > 0.5) {
            final u = 1 - _fase(t, 0.52, 0.8);
            tremor = 4 * math.sin(u * math.pi * 14) * (0.4 + 0.6 * u);
          }
          return _Ator(
            p.id, a, b, ca, cb, anda,
            _centro[a] + (_centro[b] - _centro[a]) * anda,
            topo, pulo, tremor,
          );
        }(),
    };

    for (final p in estado.podio) {
      _degrau(canvas, atores[p.id]!);
    }
    for (final id in ['fran', 'sofa', 'leo']) {
      final a = atores[id]!;
      canvas.save();
      if (id == 'sofa') {
        canvas.translate(a.cx - 62, a.topo - 200);
        desenharSofa(canvas);
      } else {
        canvas.translate(a.cx - 42 + a.tremor, a.topo - 86 + a.pulo);
        desenharPessoa(canvas, id, humor(_textos.lugar(id).faltas));
        // O avatar troca em t = 0,5, no momento em que a fumaça cobre tudo.
        if (m != null && (m.envelheceu.contains(id) || m.rejuvenesceu.contains(id))) {
          canvas.translate(-a.tremor, 0);
          desenharFumaca(canvas, _fase(t, 0.34, 0.66));
        }
      }
      canvas.restore();
    }

    Offset coroa(String id) {
      final a = atores[id]!;
      // O Sofá é mais baixo que os avatares; a coroa desce para encostar nele.
      return Offset(a.cx - 170, a.topo - 150 + a.pulo + (id == 'sofa' ? 32 : 0));
    }

    // Uma coroa para cada primeiro lugar. No caminho, ela se divide ou se junta.
    List<String> primeiros(Estado e) => [for (final p in e.podio) if (p.colocacao == 1) p.id];
    final para = primeiros(estado), de = m == null ? para : primeiros(m.antes);
    for (var i = 0; i < math.max(de.length, para.length); i++) {
      final onde = Offset.lerp(coroa(de[math.min(i, de.length - 1)]), coroa(para[math.min(i, para.length - 1)]), anda)!;
      canvas.save();
      canvas.translate(onde.dx, onde.dy);
      desenharCoroa(canvas);
      canvas.restore();
    }

    for (final id in ['leo', 'fran']) {
      _faltas(canvas, atores[id]!, m);
    }
  }

  void _degrau(Canvas canvas, _Ator a) {
    Color cor(Estado e, int pos) =>
        a.id != 'sofa' && e.lugar(a.id).faltas >= 3 ? _vermelhoEscuro : _corDegrau[pos];
    final antes = mudanca?.antes ?? estado;
    final fundo = Color.lerp(cor(_parado ? estado : antes, a.corDe), cor(estado, a.corPara), a.anda)!;
    canvas.drawRRect(
      RRect.fromLTRBR(a.cx - 50, a.topo, a.cx + 50, 295, const Radius.circular(4)),
      Paint()..color = fundo,
    );
    final e = _textos;
    final p = e.lugar(a.id);
    final pos = p.colocacao - 1;
    final tinta = cor(e, pos) == _vermelhoEscuro ? _branco : _corTexto[pos];
    final dy = a.topo;
    final pts = '${p.pontos} pts';
    switch (pos) {
      case 0:
        _linhaBase(canvas, '1º', a.cx, dy + 42, 30, tinta);
        _linhaBase(canvas, p.nome, a.cx, dy + 72, 18, tinta);
        _linhaBase(canvas, pts, a.cx, dy + 96, 14, tinta, peso: FontWeight.w400);
      case 1:
        _linhaBase(canvas, '2º', a.cx, dy + 30, 24, tinta);
        _linhaBase(canvas, p.nome, a.cx, dy + 54, 18, tinta);
        _linhaBase(canvas, pts, a.cx, dy + 76, 14, tinta, peso: FontWeight.w400);
      default:
        _linhaBase(canvas, '3º ${p.nome}', a.cx, dy + 28, 18, tinta);
        _linhaBase(canvas, pts, a.cx, dy + 51, 14, tinta, peso: FontWeight.w400);
    }
  }

  /// Lugar de cada X em relação ao centro e ao topo do degrau.
  static Offset _lugarX(int posicao, int i, int total, Estado e) {
    if (e.podio[1].colocacao == 1 && posicao < 2) {
      // Dois primeiros lado a lado: os X ficam para fora, longe da outra coroa.
      return Offset(posicao == 0 ? 43 : -43, -103 + 27.0 * i);
    }
    if (posicao == 0) {
      // Em cima do 1º fica a coroa; os X vão para os lados dela.
      return Offset((i.isEven ? 1 : -1) * (43.0 + 32 * (i ~/ 2)), -103);
    }
    final linha = i ~/ 3;
    final naLinha = math.min(3, total - linha * 3);
    return Offset((i % 3 - (naLinha - 1) / 2) * 33, -111 - 27.0 * linha);
  }

  void _faltas(Canvas canvas, _Ator a, Mudanca? m) {
    final total = estado.lugar(a.id).faltas;
    final antigas = m == null ? total : (m.faltou.contains(a.id) ? _antes(m, a.id) : total);
    for (var i = 0; i < total; i++) {
      final onde = Offset.lerp(
        _lugarX(a.de, i, total, m?.antes ?? estado), _lugarX(a.para, i, total, estado), a.anda)!;
      var dy = 0.0, opacidade = 1.0, escala = 1.0;
      if (i >= antigas) {
        final u = _fase(t, 0, instanteImpacto);
        final volta = _fase(t, instanteImpacto, 0.34);
        dy = -110 * (1 - u * u) - 10 * math.sin(math.pi * volta) * (1 - volta);
        opacidade = _fase(t, 0, 0.06);
        escala = 1 + 0.5 * (1 - u);
      }
      canvas.save();
      canvas.translate(a.cx + onde.dx, a.topo + onde.dy + dy);
      canvas.scale(escala);
      desenharX(canvas, opacidade: opacidade);
      canvas.restore();
    }
  }

  static int _antes(Mudanca m, String id) =>
      m.antes.semana == m.depois.semana ? m.antes.lugar(id).faltas : 0;

  // ------------------------------------------------- semana, mês e botão

  static const _semana = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

  void _desenharSemana(Canvas canvas, Estado e) {
    final m = medidas;
    double x(int i) => m.celulaX + i * (m.celula.width + m.vao);
    for (var i = 0; i < 7; i++) {
      escrever(canvas, _semana[i], Offset(x(i) + m.celula.width / 2, m.dias), m.fonteDias, const Color(0xFFD1D1D1), peso: FontWeight.w400);
    }
    for (final (n, id) in ['leo', 'fran'].indexed) {
      final y = m.linhas[n];
      escrever(canvas, nomes[id]!, Offset(m.nomeX, y + m.celula.height / 2 + m.ajusteNome), m.fonteNome, const Color(0xFFF1F1F1), esquerda: true);
      final dias = e.dias(id);
      for (var i = 0; i < 7; i++) {
        final r = Offset(x(i), y) & m.celula;
        final (fundo, cor, lado) = switch (dias[i]) {
          'treino' => (const Color(0xFF085041), const Color(0xFF9FE1CB), 1.0),
          'falta' => (const Color(0xFFE24B4A), _branco, 1.4),
          'bonus' => (const Color(0xFF633806), const Color(0xFFFAC775), 1.0),
          _ => (const Color(0xFF343844), const Color(0xFFB3B3B3), 1.0),
        };
        pintarCaixa(canvas, r, fundo, m.raio * 0.75);
        desenharIcone(canvas, dias[i], r.center, m.icone * lado, cor);
      }
    }
  }

  void _desenharMes(Canvas canvas, Estado e) {
    final n = {for (final p in ['leo', 'fran']) p: e.faltasNoMes(p)};
    for (final (i, (id, rotulo)) in [('leo', 'faltas do Leo no mês'), ('fran', 'faltas da Fran no mês')].indexed) {
      final pior = n[id]! > n[id == 'leo' ? 'fran' : 'leo']!;
      final r = medidas.contadores[i];
      final cor = pior ? const Color(0xFFFCEBEB) : const Color(0xFFF1F1F1);
      pintarCaixa(canvas, r, pior ? _vermelhoEscuro : const Color(0xFF343844), medidas.raio);
      escrever(canvas, '${n[id]}', Offset(r.center.dx, r.top + medidas.numero), medidas.fonteNumero, cor);
      final t = n[id] == 1 ? rotulo.replaceFirst('faltas', 'falta') : rotulo;
      escrever(canvas, t, Offset(r.center.dx, r.top + medidas.rotulo), medidas.fonteRotulo, cor, peso: FontWeight.w400, max: r.width - 8);
    }
  }

  void _desenharBotao(Canvas canvas, Estado e) {
    final r = medidas.botao, fonte = medidas.fonteBotao;
    pintarCaixa(canvas, r, const Color(0xFFFAC775), medidas.raio);
    const cor = Color(0xFF412402);
    var linhas = e.botao.split('\n');
    if (linhas.length == 1 && _medir(linhas.first, fonte, FontWeight.w500, cor).width > medidas.quebrarBotao) {
      // Texto comprido: duas linhas dentro da mesma caixa.
      final corte = linhas.first.indexOf(' ou ');
      if (corte > 0) {
        linhas = [linhas.first.substring(0, corte), linhas.first.substring(corte + 1)];
      }
    }
    if (linhas.length == 1) {
      escrever(canvas, linhas.first, r.center.translate(0, medidas.ajusteBotao), fonte, cor, max: r.width - 24);
    } else {
      final f = fonte * 0.87;
      escrever(canvas, linhas[0], r.center.translate(0, -f * 0.7), f, cor, max: r.width - 16);
      escrever(canvas, linhas[1], r.center.translate(0, f * 0.7), f, cor, max: r.width - 16);
    }
    if (foco) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(r.inflate(1.5), Radius.circular(medidas.raio + 1.5)),
        Paint()
          ..color = _branco
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  // --------------------------------------------------------------- textos

  static void pintarCaixa(Canvas c, Rect r, Color cor, double raio) =>
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(raio)), Paint()..color = cor);

  static TextPainter _medir(String texto, double tamanho, FontWeight peso, Color cor) => TextPainter(
    text: TextSpan(
      text: texto,
      style: TextStyle(fontFamily: 'OpenSans', fontSize: tamanho, fontWeight: peso, color: cor),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  static double largura(String texto, double tamanho, FontWeight peso) {
    final p = _medir(texto, tamanho, peso, _branco);
    final w = p.width;
    p.dispose();
    return w;
  }

  /// Centraliza a caixa da fonte no ponto, como o navegador faz com line-height.
  static void escrever(
    Canvas c, String texto, Offset centro, double tamanho, Color cor, {
    FontWeight peso = FontWeight.w500, double max = double.infinity, bool esquerda = false,
  }) {
    final p = _medir(texto, tamanho, peso, cor);
    final escala = math.min(1.0, max / p.width);
    c.save();
    c.translate(centro.dx, centro.dy);
    c.scale(escala);
    p.paint(c, Offset(esquerda ? 0 : -p.width / 2, -p.height / 2));
    c.restore();
    p.dispose();
  }

  /// Texto do SVG: centralizado em x, com y na linha de base.
  static void _linhaBase(
    Canvas c, String texto, double x, double y, double tamanho, Color cor, {
    FontWeight peso = FontWeight.w500,
  }) {
    final p = _medir(texto, tamanho, peso, cor);
    p.paint(c, Offset(x - p.width / 2, y - p.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
    p.dispose();
  }

  @override
  bool shouldRepaint(PintorPodio o) =>
      o.estado != estado || o.t != t || o.mudanca != mudanca || o.manchete != manchete || o.foco != foco || o.medidas != medidas;
}

class _Ator {
  _Ator(this.id, this.de, this.para, this.corDe, this.corPara, this.anda, this.cx, this.topo, this.pulo, this.tremor);

  final String id;
  final int de, para, corDe, corPara;
  final double anda, cx, topo, pulo, tremor;
}
