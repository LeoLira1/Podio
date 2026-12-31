import 'participantes.dart';

export 'participantes.dart';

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

  /// Quem está no jogo, na ordem da lista. Um estado salvo por uma versão
  /// antiga não traz a lista: vale quem está no pódio dele.
  late final List<String> jogam = [
    for (final id in pessoas)
      if ((json['pessoas'] as List?)?.contains(id) ?? podio.any((p) => p.id == id)) id,
  ];

  /// O nome do feriado de um dia, ou nulo.
  String? feriado(String data) => (json['feriados'] as Map?)?[data] as String?;

  /// Sábado, domingo e feriado: descanso, e treino vale uma estrela. A lista de
  /// feriados vem da API e fica salva, então vale também sem internet.
  bool descanso(String data) => DateTime.parse(data).weekday > 5 || feriado(data) != null;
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
  /// Lugar no desenho: 1 = meio, 2 = esquerda, 3 = direita, 4 = no chão.
  int get posicao => _j['posicao'] as int;

  /// 1º a 4º. Quem empata divide a mesma colocação.
  int get colocacao => _j['colocacao'] as int? ?? posicao;
  int get pontos => _j['pontos'] as int;
  int get faltas => _j['faltas'] as int;
}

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

  /// Quem já jogava neste mês, na ordem da lista.
  late final List<String> jogam = _jogam(json);
  int faltas(String pessoa) => json['faltas'][pessoa] as int;
  int treinos(String pessoa) => json['treinos'][pessoa] as int;

  /// Treinos de fim de semana. Um mês salvo antes de existir a estrela não tem.
  int estrelas(String pessoa) => json['estrelas']?[pessoa] as int? ?? 0;
}

/// O mês visto como montanha, como a API calculou.
class Escalada {
  Escalada(this.json) : dias = (json['dias'] as List).cast<Map<String, dynamic>>();

  final Map<String, dynamic> json;

  /// Quem já jogava neste mês, na ordem da lista.
  late final List<String> jogam = _jogam(json);

  /// Cada dia tem a situação de cada pessoa, os degraus no fim dele, os desafios
  /// lançados, quem cumpriu desafio e quem está velhinho.
  final List<Map<String, dynamic>> dias;

  String get mes => json['mes'] as String;
  String get hoje => json['hoje'] as String;

  /// Mês de teste: aparece, mas não tem vencedor.
  bool get aquecimento => json['aquecimento'] as bool;

  /// Uma pessoa, várias ('leo+fran'), 'sofa' ou nulo.
  String? get vencedor => json['vencedor'] as String?;
  String? get venceuEm => json['venceu_em'] as String?;
  Map<String, int> get degraus => (json['degraus'] as Map).cast<String, int>();
  int estrelas(String pessoa) => json['estrelas'][pessoa] as int? ?? 0;
  List<Map<String, dynamic>> get premios => (json['premios'] as List).cast<Map<String, dynamic>>();
  String premio(int degrau) => premios.where((p) => p['degrau'] == degrau).firstOrNull?['texto'] as String? ?? 'Prêmio à escolha';

  String? situacao(String data, String pessoa) => dias.where((d) => d['data'] == data).firstOrNull?[pessoa] as String?;

  /// Alguém (ou o Sofá) subiu ou ganhou estrela daqui até [agora].
  bool subiuAte(Escalada agora) => agora.degraus.entries.any((x) =>
      x.value > (degraus[x.key] ?? 0) || x.key != 'sofa' && agora.estrelas(x.key) > estrelas(x.key));

  /// Esta montanha sem as marcações que ainda não estavam em [vista] (nulo =
  /// nenhuma estava). O que foi corrigido já entra como se tivesse sido visto.
  Escalada partindoDe(Escalada? vista) => _sem((pessoa, data) {
    final antes = vista?.situacao(data, pessoa);
    return antes == null || antes == 'futuro' || antes == 'folga' || antes == 'preguica';
  }, vista);

  /// Esta montanha antes de uma marcação.
  Escalada semMarca(String pessoa, String data) => _sem((p, d) => p == pessoa && d == data, null);

  Escalada _sem(bool Function(String pessoa, String data) nova, Escalada? vista) {
    final onde = {...degraus}, brilho = {for (final p in jogam) p: estrelas(p)};
    final novos = [for (final d in dias) {...d}];
    for (final d in novos) {
      for (final p in jogam) {
        final s = d[p] as String;
        if (!const ['treino', 'bonus', 'falta'].contains(s) || !nova(p, d['data'] as String)) continue;
        d[p] = 'futuro';
        final quem = s == 'falta' ? 'sofa' : p;
        s == 'bonus' ? brilho[p] = brilho[p]! - 1 : onde[quem] = onde[quem]! - 1;
      }
    }
    // No topo o treino não sobe mais ninguém: quem já estava lá fica onde estava.
    final antes = vista?.degraus ?? const <String, int>{};
    return Escalada({
      ...json, 'dias': novos, 'vencedor': null, 'venceu_em': null, 'estrelas': {for (final p in jogam) p: brilho[p]! < 0 ? 0 : brilho[p]!},
      'degraus': {for (final id in onde.keys) id: [0, onde[id]!, if (degraus[id] == json['topo']) antes[id] ?? 0].reduce((a, b) => a > b ? a : b)},
    });
  }

  static Map<String, int> degrausDe(Map<String, dynamic> dia) => (dia['degraus'] as Map).cast<String, int>();
}

/// Um mês salvo por uma versão antiga não traz a lista: era de Leo e Fran.
List<String> _jogam(Map<String, dynamic> json) {
  final l = json['pessoas'] as List? ?? const ['leo', 'fran'];
  return [for (final id in pessoas) if (l.contains(id)) id];
}

/// Quem está no título, um nome por vez. O antigo "empate" era Leo e Fran.
List<String> vencedores(Object? quem) => quem == 'empate' ? ['leo', 'fran'] : quem == null ? [] : (quem as String).split('+');

/// O dia do mês é de descanso: a API diz; um mês antigo só tem fim de semana.
bool diaDeDescanso(Map<String, dynamic> dia) => dia['descanso'] as bool? ?? DateTime.parse(dia['data'] as String).weekday > 5;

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
