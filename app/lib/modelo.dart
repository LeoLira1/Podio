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

  /// 3 faltas ou mais na semana.
  bool velhinho(String id) => lugar(id).faltas >= 3;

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
  /// Vencedor da Escalada de cada mês, do mais novo ao mais antigo.
  List<Map<String, dynamic>> get escaladas => (json['titulos']['meses'] as List? ?? []).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get premios => (json['premios'] as List? ?? []).cast<Map<String, dynamic>>();
  String get modo => json['regra']['modo'] as String;
  int get meta => json['regra']['meta'] as int;
}

class Lugar {
  Lugar(this._j);

  final Map<String, dynamic> _j;

  String get id => _j['id'] as String;
  String get nome => _j['nome'] as String;
  /// Lugar no desenho: 1 = meio, 2 = esquerda, 3 = direita.
  int get posicao => _j['posicao'] as int;

  /// 1º, 2º ou 3º. No empate, Leo e Fran têm a mesma colocação.
  int get colocacao => _j['colocacao'] as int? ?? posicao;
  int get pontos => _j['pontos'] as int;
  int get faltas => _j['faltas'] as int;
}

const nomes = {'leo': 'Leo', 'fran': 'Fran', 'sofa': 'Sofá'};
const tipos = ['treino', 'doente', 'viagem', 'preguica'];

/// Preguiça não fecha o dia: quem se arrepende ainda pode treinar.
bool fechaODia(Object? antes, String? novo) =>
    (tipos.contains(antes) || antes == 'bonus') && (antes != 'preguica' || novo == 'preguica');

/// Um mês inteiro, como a API calculou.
class Calendario {
  Calendario(this.json) : dias = (json['dias'] as List).cast<Map<String, dynamic>>();

  final Map<String, dynamic> json;
  final List<Map<String, dynamic>> dias;

  String get mes => json['mes'] as String;

  /// Mês do primeiro uso do app.
  String get primeiro => json['primeiro'] as String;
  int faltas(String pessoa) => json['faltas'][pessoa] as int;
  int treinos(String pessoa) => json['treinos'][pessoa] as int;

  /// Treinos de fim de semana. Um mês salvo antes de existir a estrela não tem.
  int estrelas(String pessoa) => json['estrelas']?[pessoa] as int? ?? 0;
}

/// O mês visto como montanha, como a API calculou.
class Escalada {
  Escalada(this.json) : dias = (json['dias'] as List).cast<Map<String, dynamic>>();

  final Map<String, dynamic> json;

  /// Cada dia tem a situação de Leo e Fran, os degraus no fim dele, os desafios
  /// lançados, quem cumpriu desafio e quem está velhinho.
  final List<Map<String, dynamic>> dias;

  String get mes => json['mes'] as String;
  String get hoje => json['hoje'] as String;

  /// Mês de teste: aparece, mas não tem vencedor.
  bool get aquecimento => json['aquecimento'] as bool;

  /// 'leo', 'fran', 'empate' (os dois), 'sofa' ou nulo.
  String? get vencedor => json['vencedor'] as String?;
  String? get venceuEm => json['venceu_em'] as String?;
  Map<String, int> get degraus => (json['degraus'] as Map).cast<String, int>();
  int estrelas(String pessoa) => json['estrelas'][pessoa] as int;
  List<Map<String, dynamic>> get premios => (json['premios'] as List).cast<Map<String, dynamic>>();
  String premio(int degrau) => premios.where((p) => p['degrau'] == degrau).firstOrNull?['texto'] as String? ?? 'Prêmio à escolha';

  static Map<String, int> degrausDe(Map<String, dynamic> dia) => (dia['degraus'] as Map).cast<String, int>();
}

/// Quem está no título, um nome por vez.
List<String> vencedores(Object? quem) => quem == 'empate' ? ['leo', 'fran'] : [if (quem != null) quem as String];

/// Sábado e domingo: descanso, e treino vale uma estrela.
bool fimDeSemana(String data) => DateTime.parse(data).weekday > 5;

String plural(int n, String um, String varios) => n == 1 ? '1 $um' : '$n $varios';

/// Soma [n] meses a "AAAA-MM".
String somarMes(String mes, int n) {
  final [a, m] = mes.split('-').map(int.parse).toList();
  final d = DateTime.utc(a, m + n);
  return '${d.year}-${'${d.month}'.padLeft(2, '0')}';
}

int diasNoMes(String mes) {
  final [a, m] = mes.split('-').map(int.parse).toList();
  return DateTime.utc(a, m + 1, 0).day;
}

/// Quadros vazios antes do dia 1 (a semana começa na segunda).
int vaziosAntes(String mes) => DateTime.parse('$mes-01').weekday - 1;
