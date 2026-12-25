/// O estado pronto que a API calcula. O app só mostra; não faz conta de pontos.
class Estado {
  Estado(this.json);

  final Map<String, dynamic> json;

  String get hoje => json['hoje'] as String;
  String get semana => json['semana'] as String;
  String get manchete => json['manchete']['texto'] as String;
  bool get temFalta => json['manchete']['falta'] as bool;
  late final List<Lugar> podio = [
    for (final p in json['podio'] as List) Lugar(p as Map<String, dynamic>),
  ];
  Lugar lugar(String id) => podio.firstWhere((p) => p.id == id);

  /// Sete situações, de segunda a domingo.
  List<String> dias(String pessoa) =>
      (json['dias'][pessoa] as List).cast<String>();
  int faltasNoMes(String pessoa) => json['mes'][pessoa] as int;
  String get botao => json['botao']['texto'] as String;
  List<String> get desafiaveis => (json['desafiaveis'] as List).cast<String>();
  List<Map<String, dynamic>> ultimos(String pessoa) =>
      (json['ultimos'][pessoa] as List).cast<Map<String, dynamic>>();
  Map<String, dynamic> get contagemTitulos =>
      json['titulos']['contagem'] as Map<String, dynamic>;
  List<Map<String, dynamic>> get semanas =>
      (json['titulos']['semanas'] as List).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get desafios =>
      (json['desafios'] as List).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> opcoes(String tipo) =>
      (json['opcoes'][tipo] as List).cast<Map<String, dynamic>>();
  String get modo => json['regra']['modo'] as String;
  int get meta => json['regra']['meta'] as int;
}

class Lugar {
  Lugar(this._j);

  final Map<String, dynamic> _j;

  String get id => _j['id'] as String;
  String get nome => _j['nome'] as String;
  int get posicao => _j['posicao'] as int;
  int get pontos => _j['pontos'] as int;
  int get faltas => _j['faltas'] as int;
}

const nomes = {'leo': 'Leo', 'fran': 'Fran', 'sofa': 'Sofá'};
const tipos = ['treino', 'doente', 'viagem', 'preguica'];

/// Preguiça não fecha o dia: quem se arrepende ainda pode treinar.
bool fechaODia(Object? antes, String? novo) =>
    tipos.contains(antes) && (antes != 'preguica' || novo == 'preguica');
