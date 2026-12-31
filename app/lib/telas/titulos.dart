import 'package:material_ui/material_ui.dart';

import '../modelo.dart';
import '../podio/calendario.dart' show nomeDoMes;
import '../podio/desenhos.dart';
import 'escalada.dart';
import 'marcar.dart';
import 'pecas.dart';

class TitulosTela extends StatelessWidget {
  const TitulosTela({super.key});

  @override
  Widget build(BuildContext context) {
    final e = Escopo.de(context).estado;
    if (e == null) return const Tela(titulo: 'Títulos', filhos: [Texto('Sem dados ainda.')]);
    String curto(String d) => nomeDoDia(d, '').split(', ').last;
    // As linhas recebem foco só para o controle remoto conseguir rolar a tela.
    Widget linha(List<Widget> filhos, {bool primeira = false}) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Botao(altura: 52, autofoco: primeira, aoTocar: () {}, child: Row(children: filhos)),
    );
    final escaladas = e.escaladas;
    String? quem(Object? v) => v == null ? null : juntar(vencedores(v));
    return Tela(titulo: 'Semanas vencidas', filhos: [
      Row(children: [
        for (final id in [...e.jogam, 'sofa'])
          Expanded(
            child: Column(children: [
              Avatar(id, faltas: faltasDoAvatar(context, id), lado: e.jogam.length > 2 ? 72 : 84),
              Text('${e.contagemTitulos[id] ?? 0}', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w500, color: claro)),
              Text(nomes[id]!, style: const TextStyle(fontSize: 18, color: apagado)),
            ]),
          ),
      ]),
      vao,
      const Texto('Bandeiras da Escalada', tamanho: 20, cor: claro),
      if (escaladas.isEmpty) const Texto('Quem vencer a montanha do mês ganha uma bandeira aqui.'),
      for (final (i, m) in escaladas.indexed)
        linha(primeira: i == 0, [
          Expanded(child: Text(nomeDoMes(m['mes'] as String))),
          for (final id in vencedores(m['vencedor'])) Bandeira(id),
          vao,
          Flexible(flex: 2, child: Text(quem(m['vencedor']) ?? 'sem vencedor', textAlign: TextAlign.right, style: const TextStyle(fontSize: 16))),
        ]),
      const Texto('Semanas', tamanho: 20, cor: claro),
      if (e.semanas.isEmpty) const Texto('O primeiro campeão sai no fim da primeira semana.'),
      for (final (i, s) in e.semanas.indexed)
        linha(primeira: i == 0 && escaladas.isEmpty, [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${curto(s['semana'] as String)}: ${quem(s['campeao']) ?? 'sem campeão'}'),
              // Quem ainda não jogava naquela semana não aparece nela.
              Text([for (final id in [...pessoas, 'sofa']) if (s[id] != null) '${nomes[id]} ${s[id]}'].join(' · '), style: const TextStyle(fontSize: 14, color: apagado)),
            ]),
          ),
        ]),
      if (desafiosLigados && e.desafios.isNotEmpty) const Texto('Últimos desafios', tamanho: 20, cor: claro),
      for (final (i, d) in (desafiosLigados ? e.desafios : const <Map<String, dynamic>>[]).indexed)
        linha(primeira: i == 0 && e.semanas.isEmpty && escaladas.isEmpty, [
          Expanded(child: Text('${nomes[d['desafiado']]}: ${d['desafio']}', style: const TextStyle(fontSize: 16))),
          vao,
          Flexible(
            child: Text(
              switch (d['situacao']) { 'cumprido' => 'cumpriu!', 'vencido' => 'deve: ${d['prenda']}', _ => 'valendo' },
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 15, color: switch (d['situacao']) { 'cumprido' => const Color(0xFF9FE1CB), 'vencido' => const Color(0xFFFF9C9B), _ => amarelo }),
            ),
          ),
        ]),
    ]);
  }
}
