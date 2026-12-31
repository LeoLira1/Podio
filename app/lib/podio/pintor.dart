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
    this.quebrarBotao = 340, this.lugares = 3,
  });

  final Size tamanho;
  final double raio;
  final Rect manchete;
  final double fonteManchete, centroManchete;
  final Offset origemSvg;
  final double escalaSvg;

  /// Centro vertical de "Seg, Ter..." e topo da linha de cada pessoa.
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

  /// Quantos lugares tem o pódio: as pessoas e o Sofá.
  final int lugares;

  /// Em cima de 3 lugares, do 4º em diante todos ficam no chão. As contas dão
  /// as medidas aprovadas para 4 e ainda servem se entrar mais alguém.
  double get passo => 340 / lugares;
  double centro(int posicao) => lugares == 3 ? _centro[posicao] : (const [1, 0, 2].elementAtOrNull(posicao) ?? posicao) * passo + passo / 2;
  double get meioDegrau => lugares == 3 ? 50 : passo / 2 - 2.5;
  double topo(int colocacao) => _topo.elementAtOrNull(colocacao) ?? 250;
  double get escalaPessoa => lugares == 3 ? 1 : .94 * passo / 85;
  double get escalaSofa => lugares == 3 ? 1 : .84 * passo / 85;
}

/// As medidas da tela para a quantidade de lugares deste estado.
Medidas medidasPara(Medidas base, Estado e) {
  final n = e.podio.length;
  if (n <= 3 || n == base.lugares) return base;
  return _feitas[(base, n)] ??= identical(base, medidasTv) ? _tvPara(n) : _celularPara(n);
}

final _feitas = <(Medidas, int), Medidas>{};

Medidas _tvPara(int lugares) {
  final n = lugares - 1, vao = 156 / n, largo = (388 - 8 * (n - 1)) / n;
  const b = medidasTv;
  return Medidas(
    tamanho: b.tamanho, raio: b.raio, manchete: b.manchete, fonteManchete: b.fonteManchete, centroManchete: b.centroManchete,
    origemSvg: b.origemSvg, escalaSvg: b.escalaSvg, dias: b.dias, fonteDias: b.fonteDias,
    linhas: [for (var i = 0; i < n; i++) 132 + i * vao],
    nomeX: b.nomeX, fonteNome: 20, ajusteNome: b.ajusteNome, celulaX: b.celulaX, celula: Size(b.celula.width, vao - 6), vao: b.vao, icone: 28,
    contadores: [for (var i = 0; i < n; i++) Rect.fromLTWH(552 + i * (largo + 8), 296, largo, 114)],
    numero: 36, fonteNumero: 50, rotulo: 75, fonteRotulo: 17,
    botao: b.botao, fonteBotao: b.fonteBotao, ajusteBotao: b.ajusteBotao, quebrarBotao: b.quebrarBotao, lugares: lugares,
  );
}

Medidas _celularPara(int lugares) {
  final n = lugares - 1, largo = (336 - 8 * (n - 1)) / n;
  const b = medidasCelular;
  final contadores = b.linhas.first + 40.0 * n + 8, botao = contadores + 86 + 12;
  return Medidas(
    tamanho: Size(360, botao + 45 + 12), raio: b.raio, manchete: b.manchete, fonteManchete: b.fonteManchete, centroManchete: b.centroManchete,
    origemSvg: b.origemSvg, escalaSvg: b.escalaSvg, dias: b.dias, fonteDias: b.fonteDias,
    linhas: [for (var i = 0; i < n; i++) b.linhas.first + 40 * i],
    nomeX: b.nomeX, fonteNome: b.fonteNome, ajusteNome: b.ajusteNome, celulaX: b.celulaX, celula: b.celula, vao: b.vao, icone: b.icone,
    contadores: [for (var i = 0; i < n; i++) Rect.fromLTWH(12 + i * (largo + 8), contadores, largo, 86)],
    numero: 25.8, fonteNumero: 36, rotulo: 53.4, fonteRotulo: 13,
    botao: Rect.fromLTWH(12, botao, 336, 45), fonteBotao: b.fonteBotao, ajusteBotao: b.ajusteBotao, lugares: lugares,
  );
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
const _claro = Color(0xFFF1F1F1);

/// O que mudou entre dois estados e precisa de animação.
class Mudanca {
  Mudanca(this.antes, this.depois) {
    final mesmaSemana = antes.semana == depois.semana;
    // Quem acabou de entrar no jogo não tem "antes".
    for (final p in depois.jogam.where(antes.jogam.contains)) {
      if (depois.lugar(p).faltas > (mesmaSemana ? antes.lugar(p).faltas : 0)) {
        faltou.add(p);
      }
      int treinos(Estado e) => e.dias(p).where((d) => d == 'treino' || d == 'bonus').length;
      final (velhoAntes, velho) = (antes.velhinho(p), depois.velhinho(p));
      if (velho && !velhoAntes) envelheceu.add(p);
      if (velhoAntes && !velho) rejuvenesceu.add(p);
      if (treinos(depois) > (mesmaSemana ? treinos(antes) : 0)) treinou.add(p);
    }
    entrou = antes.podio.length != depois.podio.length;
    trocou = !entrou && List.generate(depois.podio.length, (i) => i).any((i) => antes.podio[i].id != depois.podio[i].id || antes.podio[i].colocacao != depois.podio[i].colocacao);
  }

  final Estado antes, depois;
  final faltou = <String>{};
  final treinou = <String>{};

  /// Passou para 3 faltas ou mais, ou voltou a ter menos de 3.
  final envelheceu = <String>{};
  final rejuvenesceu = <String>{};
  late final bool trocou;

  /// Alguém entrou no jogo: o pódio tem outro desenho, então só aparece pronto.
  late final bool entrou;

  bool get animar => !entrou && (trocou || faltou.isNotEmpty || treinou.isNotEmpty || envelheceu.isNotEmpty || rejuvenesceu.isNotEmpty);
}

/// Momento (0 a 1) em que o X bate no avatar e o som toca.
const instanteImpacto = 0.2;

double _fase(double t, double de, double ate) =>
    ((t - de) / (ate - de)).clamp(0.0, 1.0);

class PintorPodio extends CustomPainter {
  PintorPodio(this.estado, {Medidas medidas = medidasCelular, this.mudanca, this.t = 1, this.manchete, this.foco = false}) : medidas = medidasPara(medidas, estado);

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
    final d = medidas;
    if (d.lugares > 3) canvas.drawLine(const Offset(0, 295), const Offset(340, 295), Paint()..color = const Color(0xFF4A5060)..strokeWidth = 1.5);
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
          var topo = d.topo(ca) + (d.topo(cb) - d.topo(ca)) * anda;
          var pulo = 0.0;
          if (m != null && a == b && ca == cb) {
            // Sem trocar de lugar, o degrau cede e volta à altura aprovada.
            final onda = math.sin(math.pi * anda);
            if (m.faltou.contains(p.id) && cb < 3) topo += 16 * onda;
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
            d.centro(a) + (d.centro(b) - d.centro(a)) * anda,
            topo, pulo, tremor,
          );
        }(),
    };

    for (final p in estado.podio) {
      _degrau(canvas, atores[p.id]!);
    }
    // Leo na frente, como no desenho aprovado.
    for (final id in [...estado.jogam.skip(1), 'sofa', estado.jogam.first]) {
      final a = atores[id]!;
      canvas.save();
      if (id == 'sofa') {
        canvas.translate(a.cx, a.topo);
        canvas.scale(d.escalaSofa);
        canvas.translate(-62, -200);
        desenharSofa(canvas);
      } else {
        canvas.translate(a.cx + a.tremor, a.topo - 2 + a.pulo);
        canvas.scale(d.escalaPessoa);
        canvas.translate(-42, -84);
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
      return Offset(a.cx, a.topo + a.pulo + (id == 'sofa' ? 86 * d.escalaPessoa - 54 * d.escalaSofa : 0));
    }

    // Uma coroa para cada primeiro lugar. No caminho, ela se divide ou se junta.
    List<String> primeiros(Estado e) => [for (final p in e.podio) if (p.colocacao == 1) p.id];
    final para = primeiros(estado), de = m == null ? para : primeiros(m.antes);
    for (var i = 0; i < math.max(de.length, para.length); i++) {
      final onde = Offset.lerp(coroa(de[math.min(i, de.length - 1)]), coroa(para[math.min(i, para.length - 1)]), anda)!;
      canvas.save();
      canvas.translate(onde.dx, onde.dy);
      canvas.scale(d.escalaPessoa);
      canvas.translate(-170, -150);
      desenharCoroa(canvas);
      canvas.restore();
    }

    for (final id in estado.jogam) {
      _faltas(canvas, atores[id]!, m);
    }
  }

  void _degrau(Canvas canvas, _Ator a) {
    Color cor(Estado e, int pos) =>
        a.id != 'sofa' && e.lugar(a.id).faltas >= 3 ? _vermelhoEscuro : _corDegrau[math.min(pos, 2)];
    final antes = mudanca?.antes ?? estado;
    final fundo = Color.lerp(cor(_parado ? estado : antes, a.corDe), cor(estado, a.corPara), a.anda)!;
    // Quem está no chão não tem degrau; na troca, ele cresce ou encolhe até lá.
    final meio = medidas.meioDegrau;
    double altura(int colocacao) => colocacao > 2 ? 295 : _topo[colocacao];
    final topo = a.corDe > 2 || a.corPara > 2 ? altura(a.corDe) + (altura(a.corPara) - altura(a.corDe)) * a.anda : a.topo;
    if (topo < 295) {
      canvas.drawRRect(RRect.fromLTRBR(a.cx - meio, topo, a.cx + meio, 295, const Radius.circular(4)), Paint()..color = fundo);
    }
    final e = _textos;
    final p = e.lugar(a.id);
    final pos = p.colocacao - 1;
    final tinta = pos > 2 ? _claro : cor(e, pos) == _vermelhoEscuro ? _branco : _corTexto[pos];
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
      case > 2:
        _linhaBase(canvas, '${pos + 1}º ${p.nome}', a.cx, dy + 21, 16, tinta, max: meio * 2);
        _linhaBase(canvas, pts, a.cx, dy + 38, 13, tinta, peso: FontWeight.w400);
      default:
        _linhaBase(canvas, '3º ${p.nome}', a.cx, dy + 28, 18, tinta, max: medidas.lugares == 3 ? double.infinity : meio * 2 - 8);
        _linhaBase(canvas, pts, a.cx, dy + 51, 14, tinta, peso: FontWeight.w400);
    }
  }

  /// Lugar de cada X em relação ao centro e ao topo do degrau, e o tamanho.
  (Offset, double) _lugarX(String id, int i, int total, Estado e) {
    final p = e.lugar(id), s = medidas.escalaPessoa / .94;
    if (medidas.lugares == 3) return (_lugarXde3(p.posicao - 1, i, total, e), 1);
    // Com 4 lugares cada um fica na sua coluna, para não encostar no vizinho.
    if (p.colocacao == 1) {
      // Dos dois lados da coroa, de cima para baixo.
      final passo = total > 4 ? 16.0 : 20.0;
      return (Offset(i.isEven ? 32.5 : -32.5, -106 + passo * (i ~/ 2)) * s, (total > 4 ? .6 : .72) * s);
    }
    final linha = i ~/ 3, naLinha = math.min(3, total - linha * 3);
    return (Offset((i % 3 - (naLinha - 1) / 2) * 26, -96 - 22.0 * linha) * s, .8 * s);
  }

  static Offset _lugarXde3(int posicao, int i, int total, Estado e) {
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
      final (de, tamanhoDe) = _lugarX(a.id, i, total, m?.antes ?? estado);
      final (para, tamanho) = _lugarX(a.id, i, total, estado);
      final onde = Offset.lerp(de, para, a.anda)!;
      var dy = 0.0, opacidade = 1.0, escala = tamanhoDe + (tamanho - tamanhoDe) * a.anda;
      if (i >= antigas) {
        final u = _fase(t, 0, instanteImpacto);
        final volta = _fase(t, instanteImpacto, 0.34);
        dy = -110 * (1 - u * u) - 10 * math.sin(math.pi * volta) * (1 - volta);
        opacidade = _fase(t, 0, 0.06);
        escala *= 1 + 0.5 * (1 - u);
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
    for (final (n, id) in e.jogam.indexed) {
      final y = m.linhas[n];
      escrever(canvas, nomes[id]!, Offset(m.nomeX, y + m.celula.height / 2 + m.ajusteNome), m.fonteNome, _claro, esquerda: true, max: m.celulaX - m.nomeX - 4);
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
    final n = {for (final p in e.jogam) p: e.faltasNoMes(p)};
    for (final (i, id) in e.jogam.indexed) {
      final r = medidas.contadores[i], x = r.center.dx, cor = piorDoMes(n, id) ? const Color(0xFFFCEBEB) : _claro;
      pintarCaixa(canvas, r, piorDoMes(n, id) ? _vermelhoEscuro : const Color(0xFF343844), medidas.raio);
      escrever(canvas, '${n[id]}', Offset(x, r.top + medidas.numero), medidas.fonteNumero, cor);
      final t = '${n[id] == 1 ? 'falta' : 'faltas'} d${artigo(id)} ${nomes[id]}';
      // Com três contadores o texto não cabe em uma linha.
      final linhas = n.length > 2 ? [t, 'no mês'] : ['$t no mês'];
      for (final (l, texto) in linhas.indexed) {
        escrever(canvas, texto, Offset(x, r.top + medidas.rotulo + l * medidas.fonteRotulo * 1.25), medidas.fonteRotulo, cor, peso: FontWeight.w400, max: r.width - 8);
      }
    }
  }

  void _desenharBotao(Canvas canvas, Estado e) {
    final r = medidas.botao, fonte = medidas.fonteBotao;
    pintarCaixa(canvas, r, const Color(0xFFFAC775), medidas.raio);
    const cor = Color(0xFF412402);
    var linhas = e.botao.split('\n');
    if (linhas.length == 1 && medir(linhas.first, fonte, FontWeight.w500, cor).width > medidas.quebrarBotao) {
      // Texto comprido: duas linhas dentro da mesma caixa.
      final corte = _corte(linhas.first);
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

  /// Onde quebrar: antes do "ou" da prenda, no fim de uma frase ou no meio.
  static int _corte(String t) {
    if (t.indexOf(' ou ') case final i when i > 0) return i;
    if (t.indexOf('. ') case final i when i > 0) return i + 1;
    final meio = t.length ~/ 2, antes = t.lastIndexOf(' ', meio), depois = t.indexOf(' ', meio);
    return depois < 0 || meio - antes < depois - meio ? antes : depois;
  }

  // --------------------------------------------------------------- textos

  static void pintarCaixa(Canvas c, Rect r, Color cor, double raio) =>
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(raio)), Paint()..color = cor);

  static TextPainter medir(String texto, double tamanho, FontWeight peso, Color cor) => TextPainter(
    text: TextSpan(
      text: texto,
      style: TextStyle(fontFamily: 'OpenSans', fontSize: tamanho, fontWeight: peso, color: cor),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  static double largura(String texto, double tamanho, FontWeight peso) {
    final p = medir(texto, tamanho, peso, _branco);
    final w = p.width;
    p.dispose();
    return w;
  }

  /// Centraliza a caixa da fonte no ponto, como o navegador faz com line-height.
  static void escrever(
    Canvas c, String texto, Offset centro, double tamanho, Color cor, {
    FontWeight peso = FontWeight.w500, double max = double.infinity, bool esquerda = false,
  }) {
    final p = medir(texto, tamanho, peso, cor);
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
    FontWeight peso = FontWeight.w500, double max = double.infinity,
  }) {
    final p = medir(texto, tamanho, peso, cor);
    c.save();
    c.translate(x, y);
    c.scale(math.min(1.0, max / p.width));
    p.paint(c, Offset(-p.width / 2, -p.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
    c.restore();
    p.dispose();
  }

  @override
  bool shouldRepaint(PintorPodio o) =>
      o.estado != estado || o.t != t || o.mudanca != mudanca || o.manchete != manchete || o.foco != foco || o.medidas != medidas;
}

/// Quem tem mais faltas no mês. Ninguém fica marcado se estiverem todos iguais.
bool piorDoMes(Map<String, int> faltas, String id) {
  final n = faltas.values;
  return n.isNotEmpty && faltas[id] == n.reduce(math.max) && n.any((x) => x < faltas[id]!);
}

class _Ator {
  _Ator(this.id, this.de, this.para, this.corDe, this.corPara, this.anda, this.cx, this.topo, this.pulo, this.tremor);

  final String id;
  final int de, para, corDe, corPara;
  final double anda, cx, topo, pulo, tremor;
}
