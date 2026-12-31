import 'package:material_ui/material_ui.dart';

import '../demo.dart';
import 'calendario.dart';
import 'escalada.dart';
import 'inicio.dart';
import 'pecas.dart';

/// Escolha do exemplo. Nada daqui toca no banco.
class DemoTela extends StatelessWidget {
  const DemoTela({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Escopo.ler(context);
    void comecar(CasoDemo caso, {bool calendario = false}) {
      final n = Navigator.of(context);
      c.entrarDemo(caso);
      n.popUntil((r) => r.isFirst);
      if (calendario) {
        n.push(MaterialPageRoute<void>(builder: (_) => const CalendarioTela()));
      } else if (!c.tv) {
        n.push(MaterialPageRoute<void>(builder: (_) => const PodioCelular()));
      }
    }

    void escalada(String caso) {
      final n = Navigator.of(context);
      c.entrarDemo(CasoDemo.leo, caso);
      n.popUntil((r) => r.isFirst);
      n.push(MaterialPageRoute<void>(builder: (_) => EscaladaTela(de: c.subida)));
    }

    return Tela(titulo: 'Demonstração', filhos: [
      const Texto('Nada daqui vai para o banco.'),
      vao,
      Botao.texto('Leo com 3 faltas', autofoco: true, aoTocar: () => comecar(CasoDemo.leo)),
      vao,
      Botao.texto('Fran com 3 faltas', aoTocar: () => comecar(CasoDemo.fran)),
      vao,
      Botao.texto('Todos com 3 faltas', aoTocar: () => comecar(CasoDemo.dois)),
      vao,
      Botao.texto('Semana empatada', aoTocar: () => comecar(CasoDemo.empate)),
      vao,
      Botao.texto('Fim de semana com estrela', aoTocar: () => comecar(CasoDemo.estrela)),
      vao,
      Botao.texto('Calendário de exemplo', aoTocar: () => comecar(CasoDemo.leo, calendario: true)),
      const Texto('Escalada', tamanho: 20, cor: claro),
      for (final (nome, caso) in const [
        ('Montanha do mês', 'exemplo'), ('Virada', 'virada'), ('Vitória da Fran', 'fran'), ('Vitória do Leo', 'leo'),
        ('Vitória do Flávio', 'flavio'), ('Vitória dos três', 'tres'), ('Vitória do Sofá', 'sofa'),
      ])
        Padding(padding: const EdgeInsets.only(bottom: 10), child: Botao.texto(nome, aoTocar: () => escalada(caso))),
    ]);
  }
}
