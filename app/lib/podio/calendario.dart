import 'package:flutter/widgets.dart';

import '../modelo.dart';
import 'desenhos.dart';
import 'pintor.dart';

/// O calendário aprovado (docs/calendario.html), com 360 de largura lógica. As
/// medidas são as do navegador; só a quantidade de semanas muda a altura.
class MedidasCalendario {
  MedidasCalendario(this.mes)
    : vazios = vaziosAntes(mes),
      total = diasNoMes(mes);

  final String mes;
  final int vazios, total;

  static const largura = 360.0;
  static const _topo = 71.984, _passoY = 76.797;
  static const _celula = Size(316 / 7, 72.797);

  int get semanas => (vazios + total + 6) ~/ 7;
  double get fimDaGrade => _topo + semanas * _passoY - 4;
  double get legenda => fimDaGrade + 12;
  double get totais => legenda + 37.594 + 12;
  Size get tamanho => Size(largura, totais + 69.375 + 10);

  static double coluna(int i) => 10 + i * (_celula.width + 4);
  Rect dia(int n) {
    final i = vazios + n - 1;
    return Offset(coluna(i % 7), _topo + (i ~/ 7) * _passoY) & _celula;
  }

  static const titulo = Rect.fromLTWH(10, 10, 340, 36);

  /// O dia que está no ponto, ou nulo.
  int? diaEm(Offset p) {
    for (var n = 1; n <= total; n++) {
      if (dia(n).inflate(2).contains(p)) return n;
    }
    return null;
  }
}

const meses = ['Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', 'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'];
String nomeDoMes(String mes) => '${meses[int.parse(mes.substring(5)) - 1]} ${mes.substring(0, 4)}';

const _claro = Color(0xFFF1F1F1);
const _cinza = Color(0xFF343844);
const _apagado = Color(0xFFB3B3B3);
const _legenda = Color(0xFFD1D1D1);
const _branco = Color(0xFFFFFFFF);
const _amarelo = Color(0xFFFAC775);

/// Fundo e traço do quadrinho de um dia.
(Color, Color) _cores(String? situacao, String pessoa) => switch (situacao) {
  'falta' => (const Color(0xFFE24B4A), _branco),
  'bonus' => (const Color(0xFF633806), _amarelo),
  'treino' when pessoa == 'leo' => (const Color(0xFF085041), const Color(0xFF9FE1CB)),
  'treino' => (const Color(0xFF712B13), const Color(0xFFF5C4B3)),
  _ => (_cinza, _apagado),
};

class PintorCalendario extends CustomPainter {
  PintorCalendario(this.mes, this.dados, {this.foco}) : medidas = MedidasCalendario(mes);

  final String mes;

  /// Nulo enquanto o mês não chegou: desenha só os dias.
  final Calendario? dados;

  /// Dia com foco; 0 = título; nulo = nenhum.
  final int? foco;
  final MedidasCalendario medidas;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / MedidasCalendario.largura);
    void t(String s, double x, double y, double fonte, Color cor, {FontWeight peso = FontWeight.w400, bool esquerda = false, double max = double.infinity}) =>
        PintorPodio.escrever(canvas, s, Offset(x, y), fonte, cor, peso: peso, esquerda: esquerda, max: max);

    desenharIcone(canvas, 'ant', const Offset(21, 26.594), 14, _claro);
    desenharIcone(canvas, 'prox', const Offset(339, 26.594), 14, _claro);
    t(nomeDoMes(mes), 180, 25.8, 18, _claro, peso: FontWeight.w500);
    for (final (i, d) in const ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'].indexed) {
      t(d, MedidasCalendario.coluna(i) + 316 / 14, 58.3, 12, _legenda);
    }

    for (var n = 1; n <= medidas.total; n++) {
      final r = medidas.dia(n);
      PintorPodio.pintarCaixa(canvas, r, const Color(0xFF1F222B), 6);
      t('$n', r.center.dx, r.top + 10.1, 12, _claro);
      for (final (i, p) in const ['leo', 'fran'].indexed) {
        final s = dados?.dias[n - 1][p] as String?;
        final (fundo, cor) = _cores(s, p);
        final lado = s == 'falta' ? 20.0 : 14.0;
        final q = Rect.fromLTWH(r.left + 3, r.top + 22.797 + 25 * i, r.width - 6, 22);
        PintorPodio.pintarCaixa(canvas, q, fundo, 4);
        if (s != null) desenharIcone(canvas, iconeDoDia(s), q.center, lado, cor);
      }
    }

    const vermelhoClaro = Color(0xFFF09595);
    final l1 = medidas.legenda + 7.5, l2 = l1 + 20.797;
    t('Em cima: Leo', 31.109, l1, 12, _legenda, esquerda: true);
    t('Embaixo: Fran', 119.063, l1, 12, _legenda, esquerda: true);
    desenharIcone(canvas, 'falta', Offset(219.781, medidas.legenda + 7), 14, vermelhoClaro);
    t('Falta', 226.781 + 3.11, l1, 12, vermelhoClaro, esquerda: true);
    desenharIcone(canvas, 'cal_doente', Offset(277.734, medidas.legenda + 7), 14, _legenda);
    t('Doente', 284.734 + 3.11, l1, 12, _legenda, esquerda: true);
    desenharIcone(canvas, 'cal_viagem', Offset(82.06, medidas.legenda + 27.797), 14, _legenda);
    t('Viagem', 89.06 + 3.11, l2, 12, _legenda, esquerda: true);
    desenharIcone(canvas, 'bonus', Offset(154.41, medidas.legenda + 27.797), 14, _amarelo);
    t('Bônus', 161.41 + 3.11, l2, 12, _amarelo, esquerda: true);
    desenharIcone(canvas, 'folga', Offset(220.94, medidas.legenda + 27.797), 14, _legenda);
    t('Descanso', 227.94 + 3.11, l2, 12, _legenda, esquerda: true);

    final f = {for (final p in ['leo', 'fran']) p: dados?.faltas(p) ?? 0};
    for (final (i, p) in const ['leo', 'fran'].indexed) {
      final r = Rect.fromLTWH(10 + 174.0 * i, medidas.totais, 166, 69.375);
      final pior = f[p]! > f[p == 'leo' ? 'fran' : 'leo']!;
      final cor = pior ? const Color(0xFFFCEBEB) : _claro;
      PintorPodio.pintarCaixa(canvas, r, pior ? const Color(0xFF791F1F) : _cinza, 8);
      t(dados == null ? '...' : f[p] == 1 ? '1 falta' : '${f[p]} faltas', r.center.dx, r.top + 25.4, 32, cor, peso: FontWeight.w500, max: r.width - 12);
      final estrelas = dados?.estrelas(p) ?? 0;
      final linha = dados == null ? nomes[p]! : '${nomes[p]}, ${plural(dados!.treinos(p), 'treino', 'treinos')}${estrelas > 0 ? ' e $estrelas' : ''}';
      t(linha, r.center.dx - (estrelas > 0 ? 9 : 0), r.top + 52, 13, cor);
      if (estrelas > 0) desenharIcone(canvas, 'bonus', Offset(r.center.dx + PintorPodio.largura(linha, 13, FontWeight.w400) / 2 + 1.6, r.top + 51.5), 14, _amarelo);
    }

    if (foco != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius((foco == 0 ? MedidasCalendario.titulo : medidas.dia(foco!)).inflate(0.5), const Radius.circular(7)),
        Paint()
          ..color = _branco
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PintorCalendario o) => o.mes != mes || o.dados != dados || o.foco != foco;
}

/// O calendário deitado da TV (docs/calendario_tv.html): 960 x 540, a tela toda.
/// O mês tem sempre a mesma altura; 4, 5 ou 6 semanas só mudam a das linhas.
class MedidasCalendarioTv {
  MedidasCalendarioTv(this.mes)
    : vazios = vaziosAntes(mes),
      total = diasNoMes(mes);

  final String mes;
  final int vazios, total;

  static const tamanho = Size(960, 540);
  static const titulo = Rect.fromLTWH(668, 14, 272, 40);

  int get semanas => (vazios + total + 6) ~/ 7;
  double get linha => (480 - 6 * (semanas - 1)) / semanas;

  static double coluna(int i) => 20 + i * 90.0;
  Rect dia(int n) {
    final i = vazios + n - 1;
    return Rect.fromLTWH(coluna(i % 7), 42 + (i ~/ 7) * (linha + 6), 84, linha);
  }
}

class PintorCalendarioTv extends CustomPainter {
  PintorCalendarioTv(this.mes, this.dados, {this.foco}) : medidas = MedidasCalendarioTv(mes);

  final String mes;

  /// Nulo enquanto o mês não chegou: desenha só os dias.
  final Calendario? dados;

  /// Dia com foco; 0 = título; nulo = nenhum.
  final int? foco;
  final MedidasCalendarioTv medidas;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / MedidasCalendarioTv.tamanho.width);
    void t(String s, double x, double y, double fonte, Color cor, {FontWeight peso = FontWeight.w400, bool esquerda = false, double max = double.infinity}) =>
        PintorPodio.escrever(canvas, s, Offset(x, y), fonte, cor, peso: peso, esquerda: esquerda, max: max);
    void quadro(Rect r, String? s, String p, double lado) {
      final (fundo, cor) = _cores(s, p);
      PintorPodio.pintarCaixa(canvas, r, fundo, 5);
      final falta = s == 'falta';
      if (s != null) desenharIcone(canvas, iconeDoDia(s), r.center, falta ? 30 * lado / 24 : lado, cor, traco: falta ? 3 : 2);
    }

    for (final (i, d) in const ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'].indexed) {
      t(d, MedidasCalendarioTv.coluna(i) + 42, 23.5, 17, _legenda);
    }
    for (var n = 1; n <= medidas.total; n++) {
      final r = medidas.dia(n);
      final fds = (medidas.vazios + n - 1) % 7 > 4;
      PintorPodio.pintarCaixa(canvas, r, fds ? const Color(0xFF191B22) : const Color(0xFF1F222B), 8);
      t('$n', r.left + 17, r.top + 16.6, 17, _claro, peso: FontWeight.w500);
      final h = (r.height - 14) / 2;
      for (final (i, p) in const ['leo', 'fran'].indexed) {
        quadro(Rect.fromLTWH(r.left + 33, r.top + 5 + i * (h + 4), 46, h), dados?.dias[n - 1][p] as String?, p, 24);
      }
    }

    desenharIcone(canvas, 'ant', const Offset(680, 34), 24, _claro);
    desenharIcone(canvas, 'prox', const Offset(928, 34), 24, _claro);
    t(nomeDoMes(mes), 804, 33.4, 26, _claro, peso: FontWeight.w500, max: 220);

    final f = {for (final p in ['leo', 'fran']) p: dados?.faltas(p) ?? 0};
    for (final (i, p) in const ['leo', 'fran'].indexed) {
      final r = Rect.fromLTWH(668, 66 + 140.0 * i, 272, 128);
      final pior = f[p]! > f[p == 'leo' ? 'fran' : 'leo']!;
      final cor = pior ? const Color(0xFFFCEBEB) : _claro;
      PintorPodio.pintarCaixa(canvas, r, pior ? const Color(0xFF791F1F) : _cinza, 12);
      t('${nomes[p]} (${i == 0 ? 'em cima' : 'embaixo'})', 684, r.top + 22, 18, cor, esquerda: true);
      t(dados == null ? '...' : plural(f[p]!, 'falta', 'faltas'), 684, r.top + 60.6, 44, cor, peso: FontWeight.w500, esquerda: true, max: 240);
      if (dados == null) continue;
      final estrelas = dados!.estrelas(p);
      t('${plural(dados!.treinos(p), 'treino', 'treinos')}${estrelas > 0 ? ' e ${plural(estrelas, 'estrela', 'estrelas')}' : ''}', 684, r.top + 98.6, 18, cor, esquerda: true, max: 240);
    }

    // Preguiça só entra na legenda no mês em que alguém marcou.
    final preguica = dados?.dias.any((d) => d['leo'] == 'preguica' || d['fran'] == 'preguica') ?? false;
    final passo = preguica ? 35.0 : 40.0;
    for (final (i, (s, texto, p)) in [
      ('treino', 'Leo', 'leo'), ('treino', 'Fran', 'fran'), ('falta', 'Falta', ''), ('bonus', 'Bônus', ''), ('folga', 'Descanso', ''),
      ('doente', 'Doente', ''), ('viagem', 'Viagem', ''), ('futuro', 'Aberto', ''), if (preguica) ('preguica', 'Preguiça', ''),
    ].indexed) {
      final (x, y) = (668 + 142.0 * (i % 2), 350 + passo * (i ~/ 2));
      quadro(Rect.fromLTWH(x, y, 34, 30), s, p, 20);
      t(texto, x + 42, y + 14.3, 17, _legenda, esquerda: true);
    }

    if (foco != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius((foco == 0 ? MedidasCalendarioTv.titulo : medidas.dia(foco!)).inflate(2), const Radius.circular(10)),
        Paint()
          ..color = _branco
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PintorCalendarioTv o) => o.mes != mes || o.dados != dados || o.foco != foco;
}

/// Doente e viagem têm no calendário um desenho próprio, do HTML aprovado.
String iconeDoDia(String situacao) =>
    situacao == 'doente' || situacao == 'viagem' ? 'cal_$situacao' : situacao;
