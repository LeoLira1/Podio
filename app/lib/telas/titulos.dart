import 'package:material_ui/material_ui.dart';

import '../modelo.dart';
import '../podio/desenhos.dart';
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
    return Tela(titulo: 'Semanas vencidas', filhos: [
      Row(children: [
        for (final id in ['leo', 'fran', 'sofa'])
          Expanded(
            child: Column(children: [
              Avatar(id, faltas: faltasDoAvatar(context, id), lado: 84),
              Text('${e.contagemTitulos[id]}', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w500, color: claro)),
              Text(nomes[id]!, style: const TextStyle(fontSize: 18, color: apagado)),
            ]),
          ),
      ]),
      vao,
      if (e.semanas.isEmpty) const Texto('O primeiro campeão sai no fim da primeira semana.'),
      for (final (i, s) in e.semanas.indexed)
        linha(primeira: i == 0, [
          Expanded(child: Text('${curto(s['semana'] as String)}: ${s['campeao'] == 'empate' ? 'Leo e Fran' : nomes[s['campeao']] ?? 'sem campeão'}')),
          Text('Leo ${s['leo']} · Fran ${s['fran']} · Sofá ${s['sofa']}', style: const TextStyle(fontSize: 14, color: apagado)),
        ]),
      if (e.desafios.isNotEmpty) const Texto('Últimos desafios', tamanho: 20, cor: claro),
      for (final (i, d) in e.desafios.indexed)
        linha(primeira: i == 0 && e.semanas.isEmpty, [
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
