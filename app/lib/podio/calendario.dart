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
        final (fundo, cor, lado) = switch (s) {
          'falta' => (const Color(0xFFE24B4A), _branco, 20.0),
          'treino' when p == 'leo' => (const Color(0xFF085041), const Color(0xFF9FE1CB), 14.0),
          'treino' => (const Color(0xFF712B13), const Color(0xFFF5C4B3), 14.0),
          _ => (_cinza, _apagado, 14.0),
        };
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
    desenharIcone(canvas, 'cal_viagem', Offset(115.328, medidas.legenda + 27.797), 14, _legenda);
    t('Viagem', 122.328 + 3.11, l2, 12, _legenda, esquerda: true);
    desenharIcone(canvas, 'folga', Offset(187.672, medidas.legenda + 27.797), 14, _legenda);
    t('Descanso', 194.672 + 3.11, l2, 12, _legenda, esquerda: true);

    final f = {for (final p in ['leo', 'fran']) p: dados?.faltas(p) ?? 0};
    for (final (i, p) in const ['leo', 'fran'].indexed) {
      final r = Rect.fromLTWH(10 + 174.0 * i, medidas.totais, 166, 69.375);
      final pior = f[p]! > f[p == 'leo' ? 'fran' : 'leo']!;
      final cor = pior ? const Color(0xFFFCEBEB) : _claro;
      PintorPodio.pintarCaixa(canvas, r, pior ? const Color(0xFF791F1F) : _cinza, 8);
      final treinos = dados?.treinos(p) ?? 0;
      t(dados == null ? '...' : f[p] == 1 ? '1 falta' : '${f[p]} faltas', r.center.dx, r.top + 25.4, 32, cor, peso: FontWeight.w500, max: r.width - 12);
      t(dados == null ? nomes[p]! : '${nomes[p]}, $treinos ${treinos == 1 ? 'treino' : 'treinos'}', r.center.dx, r.top + 52, 13, cor);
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

/// Doente e viagem têm no calendário um desenho próprio, do HTML aprovado.
String iconeDoDia(String situacao) =>
    situacao == 'doente' || situacao == 'viagem' ? 'cal_$situacao' : situacao;
