import 'package:flutter/widgets.dart';

import 'podio/desenhos.dart';

// A lista única de participantes do app. Para incluir alguém: uma linha aqui
// (com os avatares), uma em api/src/participantes.js e o segredo PIN_<ID>.
// A ordem da lista é a ordem em que aparecem.

/// Desafios e prendas. Desligado, somem das telas; nada é apagado.
bool desafiosLigados = false;

/// Cores do boneco da Escalada.
class Roupa {
  const Roupa(this.roupa, this.escura, this.cabelo, this.calca, this.mochila, this.pele);

  final Color roupa, escura, cabelo, calca, mochila, pele;
}

class Participante {
  const Participante({
    required this.id, required this.nome, required this.artigo,
    required this.treino, required this.bandeira, required this.placar,
    required this.avatar, required this.novo, required this.velho,
    this.cabeloLongo = false, this.chapeu = false, this.oculos, this.barba, this.corrente,
  });

  final String id, nome;

  /// 'o' ou 'a'.
  final String artigo;

  /// Fundo e traço do treino no calendário.
  final (Color, Color) treino;

  /// Cor na bandeira da Escalada e do círculo no placar do alto.
  final Color bandeira, placar;

  /// Avatar do pódio em 84 x 84. Humor de 0 (acordado) a 3 (velhinho).
  final void Function(Canvas c, int humor) avatar;

  /// O boneco da Escalada: normal e velhinho.
  final Roupa novo, velho;
  final bool cabeloLongo, chapeu;

  /// Cor dos óculos de velhinho, da barba (a de velhinho é branca) e da correntinha.
  final Color? oculos, barba, corrente;
}

const participantes = [
  Participante(
    id: 'leo', nome: 'Leo', artigo: 'o',
    treino: (Color(0xFF085041), Color(0xFF9FE1CB)), bandeira: Color(0xFF3D9BEF), placar: Color(0xFF1E6FC0), avatar: avatarLeo, oculos: Color(0xFF2C2C2C),
    novo: Roupa(Color(0xFF3D9BEF), Color(0xFF1C5FA8), Color(0xFF2B2B33), Color(0xFF1B3A63), Color(0xFFF5A623), Color(0xFFFFD0B5)),
    velho: Roupa(Color(0xFF5DCAA5), Color(0xFF0F6E56), Color(0xFFEFEFEF), Color(0xFF1B3A63), Color(0xFFF5A623), Color(0xFFE8B48E)),
  ),
  Participante(
    id: 'fran', nome: 'Fran', artigo: 'a',
    treino: (Color(0xFF712B13), Color(0xFFF5C4B3)), bandeira: Color(0xFFF0525A), placar: Color(0xFFFFB3BE), avatar: avatarFran, cabeloLongo: true, oculos: Color(0xFF534AB7),
    novo: Roupa(Color(0xFFF0525A), Color(0xFFB22E3C), Color(0xFF6B1A22), Color(0xFF5A1D33), Color(0xFF8E6BE0), Color(0xFFFFD0B5)),
    velho: Roupa(Color(0xFFAFA9EC), Color(0xFF7F77DD), Color(0xFFEFEFEF), Color(0xFF5A1D33), Color(0xFF8E6BE0), Color(0xFFE8B48E)),
  ),
  Participante(
    id: 'flavio', nome: 'Flávio', artigo: 'o',
    treino: (Color(0xFF1B3F73), Color(0xFFB5D4F4)), bandeira: Color(0xFF2E8B57), placar: Color(0xFF8FD3AE), avatar: avatarFlavio, chapeu: true,
    barba: Color(0xFF2C2320), corrente: Color(0xFFEFC14A),
    novo: Roupa(Color(0xFF26282E), Color(0xFF15161A), Color(0xFF241C1A), Color(0xFF35629B), Color(0xFF2E8B57), Color(0xFFCF9A70)),
    velho: Roupa(Color(0xFF26282E), Color(0xFF15161A), Color(0xFFEFEFEF), Color(0xFF35629B), Color(0xFF2E8B57), Color(0xFFCF9A70)),
  ),
];

/// Todas as pessoas da lista, na ordem.
final pessoas = [for (final p in participantes) p.id];
final _porId = {for (final p in participantes) p.id: p};
Participante participante(String id) => _porId[id]!;

final nomes = {for (final p in participantes) p.id: p.nome, 'sofa': 'Sofá'};
String artigo(String id) => _porId[id]?.artigo ?? 'o';

/// "Leo", "Leo e Fran", "Leo, Fran e Flávio".
String juntar(Iterable<String> ids, [String ultimo = 'e']) {
  final l = [for (final id in ids) nomes[id]!];
  return l.length < 2 ? l.join() : '${l.sublist(0, l.length - 1).join(', ')} $ultimo ${l.last}';
}

/// "Os dois" ou "Os três".
String osN(int n) => n == 2 ? 'os dois' : n == 3 ? 'os três' : 'todos';
