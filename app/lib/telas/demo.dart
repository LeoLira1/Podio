import 'package:material_ui/material_ui.dart';

import '../demo.dart';
import 'calendario.dart';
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

    return Tela(titulo: 'Demonstração', filhos: [
      const Texto('Nada daqui vai para o banco.'),
      vao,
      Botao.texto('Leo com 3 faltas', autofoco: true, aoTocar: () => comecar(CasoDemo.leo)),
      vao,
      Botao.texto('Fran com 3 faltas', aoTocar: () => comecar(CasoDemo.fran)),
      vao,
      Botao.texto('Os dois com 3 faltas', aoTocar: () => comecar(CasoDemo.dois)),
      vao,
      Botao.texto('Semana empatada', aoTocar: () => comecar(CasoDemo.empate)),
      vao,
      Botao.texto('Fim de semana com estrela', aoTocar: () => comecar(CasoDemo.estrela)),
      vao,
      Botao.texto('Calendário de exemplo', aoTocar: () => comecar(CasoDemo.leo, calendario: true)),
    ]);
  }
}
