import 'package:material_ui/material_ui.dart';

import '../modelo.dart';
import '../podio/desenhos.dart';
import 'entrar.dart';
import 'pecas.dart';

/// Quem, desafio, prenda e confirmação, um passo por vez.
class DesafioTela extends StatefulWidget {
  const DesafioTela({super.key});

  @override
  State<DesafioTela> createState() => _DesafioTelaState();
}

class _DesafioTelaState extends State<DesafioTela> {
  String? _quem;
  Map<String, dynamic>? _desafio, _prenda;
  bool _enviando = false;

  Future<void> _enviar(String quem) async {
    if (_enviando) return;
    setState(() => _enviando = true);
    final erro = await Escopo.ler(context).desafiar(quem, _desafio!, _prenda!);
    if (!mounted) return;
    avisar(context, erro ?? 'Desafio lançado! ${nomes[quem]}, é com você.');
    if (erro == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => _enviando = false);
    }
  }

  /// Voltar desfaz um passo antes de sair da tela.
  void _voltar(bool saiu, Object? _) {
    if (saiu) return;
    setState(() {
      if (_prenda != null) {
        _prenda = null;
      } else if (_desafio != null) {
        _desafio = null;
      } else {
        _quem = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = Escopo.de(context);
    final e = c.estado;
    // No celular, cada um só desafia o outro.
    final podem = [...?e?.desafiaveis]..remove(c.demo ? null : c.quem);
    final quem = _quem ?? (podem.length == 1 ? podem.first : null);
    return PopScope(
      canPop: _quem == null && _desafio == null && _prenda == null,
      onPopInvokedWithResult: _voltar,
      child: KeyedSubtree(
        key: ValueKey('$quem $_desafio $_prenda'),
        child: _passo(e, podem, quem),
      ),
    );
  }

  Widget _passo(Estado? e, List<String> podem, String? quem) {
    if (e == null || (podem.isEmpty && !_enviando)) {
      final ativos = e?.desafios.where((d) => d['situacao'] == 'ativo') ?? [];
      return Tela(titulo: 'Desafiar', filhos: [
        for (final d in ativos) Texto('${nomes[d['desafiado']]}: ${d['desafio']} ou ${d['prenda']}', cor: amarelo, tamanho: 20),
        Texto(ativos.isEmpty ? 'Ninguém para desafiar agora. Só dá para desafiar quem faltou nesta semana.' : 'Um desafio por vez para cada pessoa.', tamanho: 19),
        vao,
        Botao.texto('Voltar', autofoco: true, aoTocar: () => Navigator.of(context).pop()),
      ]);
    }
    if (quem == null) {
      return Tela(titulo: 'Desafiar quem?', filhos: [
        Row(children: [
          for (final p in podem) ...[
            if (p != podem.first) vao,
            Expanded(child: CartaoPessoa(p, faltas: e.lugar(p).faltas, autofoco: p == podem.first, aoTocar: () => setState(() => _quem = p))),
          ],
        ]),
      ]);
    }
    if (_desafio == null) return _lista('${nomes[quem]} precisa...', [for (final o in e.opcoes('desafio')) if (o['agora'] != false) o], (o) => _desafio = o);
    if (_prenda == null) return _lista('... ou então:', e.opcoes('prenda'), (o) => _prenda = o);
    return Tela(titulo: 'Lançar o desafio?', filhos: [
      Center(child: Avatar(quem, faltas: e.lugar(quem).faltas, lado: 110)),
      Texto('${nomes[quem]}: ${_desafio!['mostrar'] ?? _desafio!['texto']} ou ${_prenda!['texto']}', tamanho: 24, cor: claro),
      const Texto('Se cumprir, recupera 10 pontos e o Sofá perde 10.'),
      vao,
      Botao.texto(_enviando ? 'Enviando...' : 'Desafiar!', altura: 72, tamanho: 24, cor: amarelo, texto: const Color(0xFF412402), autofoco: true, aoTocar: () => _enviar(quem)),
    ]);
  }

  Widget _lista(String titulo, List<Map<String, dynamic>> opcoes, void Function(Map<String, dynamic>) escolher) => Tela(
    titulo: titulo,
    filhos: [
      if (opcoes.isEmpty) const Texto('No fim de semana só vale desafio para a segunda em diante. Crie um em Configurações.'),
      for (final (i, o) in opcoes.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Botao.texto((o['mostrar'] ?? o['texto']) as String, autofoco: i == 0, altura: 52, aoTocar: () => setState(() => escolher(o))),
        ),
    ],
  );
}
