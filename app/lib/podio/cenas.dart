import '../modelo.dart';
import 'montanha.dart' show degrausTopo;

// Transforma os dados da API nas cenas da Escalada. Aqui não se conta degrau
// nenhum: as posições vêm prontas; o app só escolhe câmera, pose e frase.
// A zoeira é só com treino, nunca com peso, corpo ou falta de tempo no fim de semana.

const acampamentos = [4, 8, 12];
const premioLivre = 'Prêmio à escolha';
const todos = ['leo', 'fran', 'sofa'];
const _pessoas = ['leo', 'fran'];
String _outra(String p) => p == 'leo' ? 'fran' : 'leo';

enum CorManchete { verde, vermelha, laranja, rosa }

/// Um acontecimento: posições antes e depois, câmera, poses e manchete.
class Cena {
  Cena({
    required this.dura, required this.de, required this.para, required this.manchete, required this.cor, required this.dia, required this.ceu,
    this.foco = 'grupo', this.zoom = 1.8, this.quando = const {}, this.poses = const {}, this.velhos = const {},
    this.abertura = false, this.corre = false, this.calma = false, this.faltou = const [], this.estrelas = const [], this.premio = const [],
    this.fala, this.vitoria, this.fogos = false,
  });

  final double dura;
  final Map<String, num> de, para;
  final String manchete, dia;
  final CorManchete cor;

  /// Hora do céu: 0 = amanhecer do dia 1, 1 = noite do último dia.
  final double ceu;

  /// 'grupo', 'topo', 'leo', 'fran' ou 'sofa'.
  final String foco;
  final double zoom;

  /// Parte da cena em que cada um anda (0 a 1).
  final Map<String, (double, double)> quando;
  final Map<String, String> poses;
  final Set<String> velhos;
  final bool abertura, corre, fogos;

  /// Todos só parados, sem confete, mesmo com a bandeira no topo.
  final bool calma;
  final List<String> faltou, estrelas, premio;
  final (String, String)? fala;
  final String? vitoria;
}

// ------------------------------------------------------------------- frases

const frases = {
  'comeco': ['Começou a escalada do mês!', 'Montanha nova, pernas novas!', 'Todo mundo no pé da montanha!', 'Valendo! Quem chega ao topo?'],
  'aquecimento': ['Mês de aquecimento: em janeiro vale!', 'Só aquecendo! Janeiro é pra valer!'],
  'faltou': ['{N} faltou! O sofá subiu!', '{N} tirou soneca e o sofá subiu!', 'O sofá agradece a falta de {N}!', 'Cadê {o} {N}? O sofá não parou!', '{N} parou para descansar demais!', 'Acorda, {N}! O sofá está subindo!'],
  'faltaram': ['Os dois faltaram! O sofá sobe 2!', 'Leo e Fran no cochilo, sofá na trilha!', 'Dupla falta! O sofá disparou!'],
  'sofaPassou': ['O sofá passou {o} {N}! Que vexame!', 'Perdendo para um sofá, {N}?', 'Até o sofá passou {o} {N}!'],
  'empate': ['Empate! Quem passa primeiro?', 'Lado a lado! Quem treina amanhã?', 'Ombro a ombro na montanha!', 'Empatados! Ninguém quer ficar para trás!'],
  'atras': ['{N}, {falta} para alcançar!', '{N}, bora buscar! {Falta}!', 'Vai deixar barato, {N}? {Falta}!', '{N}, a trilha está te chamando!'],
  'subiram': ['Mais um treino, mais um degrau!', 'Treino feito, degrau vencido!', 'Que ritmo! O sofá está preocupado!', 'Perna firme e montanha acima!'],
  'cumpriu': ['Desafio cumprido! {N} sobe {n}!', '{N} aceitou, foi lá e fez!', 'Duvidaram {do} {N}... e se deram mal!'],
  'virada': ['Virada! {O} {N} passou na frente!', '{N} assumiu a ponta!', 'Olha {o} {N} passando aí!'],
  'desafio': ['{N} mandou um desafio!', '{N} jogou a luva!', '{N} está duvidando de alguém!'],
  'aceitou': ['{O} {N} aceitou!', '{N} topou na hora!', '{N} não foge da trilha!'],
  'estrela': ['{N} ganhou estrela no fim de semana!', 'Treino bônus! Estrela para {o} {N}!', '{N} brilhou no fim de semana!'],
  'estrelas': ['Leo e Fran ganharam estrela!', 'Fim de semana de estrela para os dois!'],
  'descanso': ['Fim de semana: descanso sem falta!', 'Pausa merecida no acampamento!', 'Descanso liberado! Segunda tem trilha!'],
  'corrigido': ['Dia corrigido! Placar acertado!'],
  'topo': ['{N} chegou ao topo!'],
  'venceu': ['{N} venceu e escolhe o prêmio!'],
};

const _artigo = {'leo': 'o', 'fran': 'a', 'sofa': 'o'};

String frase(String tipo, int n, {String? id, int quanto = 0}) {
  final lista = frases[tipo]!;
  var t = lista[n % lista.length];
  final falta = quanto == 1 ? 'falta 1 degrau' : 'faltam $quanto degraus';
  t = t.replaceAll('{falta}', falta).replaceAll('{Falta}', 'F${falta.substring(1)}').replaceAll('{n}', '$quanto');
  if (id == null) return t;
  final a = _artigo[id]!;
  t = t.replaceAll('{N}', nomes[id]!).replaceAll('{o}', a).replaceAll('{O}', a.toUpperCase()).replaceAll('{do}', 'd$a');
  return t[0].toUpperCase() + t.substring(1);
}

String _juntos(List<String> ids) => ids.map((p) => nomes[p]).join(' e ');

// -------------------------------------------------------------- o que houve

/// Tudo o que aconteceu entre duas posições da montanha.
class _Mudou {
  _Mudou(this.de, this.para, {this.faltas = const [], this.cumpridos = const [], this.estrelas = const [], this.desafios = const [], this.velhos = const {}, this.lider});

  final Map<String, int> de, para;
  final List<String> faltas, cumpridos, estrelas;
  final List<Map<String, dynamic>> desafios;
  final Set<String> velhos;

  /// Quem estava na frente entre Leo e Fran antes disso (nulo no começo).
  final String? lider;

  int subiu(String id) => para[id]! - de[id]!;
}

String? _naFrente(Map<String, int> d) => d['leo'] == d['fran'] ? null : d['leo']! > d['fran']! ? 'leo' : 'fran';

/// [n] só varia as frases.
List<Cena> _contar(_Mudou m, Escalada e, int n, String dia, double ceu) {
  final cenas = <Cena>[];
  final fim = m.para;
  void cena(double dura, String texto, CorManchete cor, {
    Map<String, int>? de, Map<String, int>? para, String foco = 'grupo', double zoom = 1.8, Map<String, String> poses = const {}, bool corre = false,
    Map<String, (double, double)> quando = const {}, List<String> faltou = const [], List<String> estrelas = const [], List<String> premio = const [], (String, String)? fala,
  }) => cenas.add(Cena(
    dura: dura, manchete: texto, cor: cor, de: de ?? fim, para: para ?? fim, foco: foco, zoom: zoom, poses: poses, corre: corre, quando: quando,
    faltou: faltou, estrelas: estrelas, premio: premio, fala: fala, dia: dia, ceu: ceu, velhos: m.velhos,
  ));

  final mexeu = _pessoas.where((p) => m.subiu(p) != 0).toList();
  // Com desafio cumprido, primeiro as pessoas sobem; o Sofá vem depois.
  var antes = m.de;
  if (m.cumpridos.isNotEmpty) {
    final meio = {...m.para, 'sofa': m.de['sofa']!};
    final quem = m.cumpridos.first;
    final texto = m.cumpridos.length > 1 ? 'Desafios cumpridos! Os dois dispararam!' : frase('cumpriu', m.subiu(quem) > 1 ? n : n + 1, id: quem, quanto: m.subiu(quem));
    cena(2.1, texto, CorManchete.rosa, de: antes, para: meio, foco: m.cumpridos.length > 1 ? 'grupo' : quem, zoom: 2.1, corre: true);
    antes = meio;
  }
  if (m.faltas.isNotEmpty) {
    const depois = (.5, .92);
    final passou = m.faltas.where((p) => m.de['sofa']! <= m.de[p]! && fim['sofa']! > fim[p]!).firstOrNull;
    final texto = passou != null
        ? frase('sofaPassou', n, id: passou)
        : m.faltas.length > 1
        ? frase('faltaram', n)
        : frase('faltou', n, id: m.faltas.first);
    cena(3.3, texto, CorManchete.vermelha, de: antes, para: fim, faltou: m.faltas, poses: {for (final p in m.faltas) p: 'dorme'}, quando: const {'leo': (0, .32), 'fran': (0, .32), 'sofa': depois});
  } else if (m.cumpridos.isEmpty && (mexeu.isNotEmpty || m.subiu('sofa') != 0)) {
    final dif = fim['leo']! - fim['fran']!;
    if (todos.any((id) => m.subiu(id) < 0)) {
      cena(2.2, frase('corrigido', n), CorManchete.verde, de: antes);
    } else {
      final texto = dif == 0
          ? frase('empate', n)
          : n % 3 == 2
          ? frase('subiram', n ~/ 3)
          : frase('atras', n, id: dif > 0 ? 'fran' : 'leo', quanto: dif.abs());
      cena(mexeu.length == 1 ? 1.7 : 1.2, texto, CorManchete.verde, de: antes, foco: mexeu.length == 1 ? mexeu.first : 'grupo', zoom: mexeu.length == 1 ? 2.1 : 1.8);
    }
  }

  final frente = _naFrente(fim);
  if (frente != null && m.lider != null && frente != m.lider && m.subiu(frente) > 0) {
    cena(2, frase('virada', n, id: frente), CorManchete.rosa, foco: frente, zoom: 2.4, poses: {frente: 'festa'}, fala: (frente, 'Tchau, ${nomes[_outra(frente)]}!'));
  }
  for (final degrau in acampamentos) {
    final quem = _pessoas.where((p) => m.de[p]! < degrau && fim[p]! >= degrau).toList();
    if (quem.isEmpty) continue;
    cena(quem.length > 1 ? 2.2 : 1.9, '${_juntos(quem)} no acampamento: ${e.premio(degrau)}!', CorManchete.laranja,
        foco: quem.length > 1 ? 'grupo' : quem.first, zoom: quem.length > 1 ? 2 : 2.3, poses: {for (final p in quem) p: 'festa'}, premio: quem);
  }
  // Quem chega ao topo sem ter vencido também comemora; a vitória tem cena própria.
  final noTopo = _pessoas.where((p) => m.de[p]! < degrausTopo && fim[p]! >= degrausTopo && !vencedores(e.vencedor).contains(p)).toList();
  if (noTopo.isNotEmpty) {
    cena(2, noTopo.length > 1 ? 'Leo e Fran chegaram ao topo!' : frase('topo', 0, id: noTopo.first), CorManchete.laranja,
        foco: noTopo.length > 1 ? 'grupo' : noTopo.first, zoom: 2, poses: {for (final p in noTopo) p: 'festa'});
  }
  if (m.estrelas.isNotEmpty) {
    final dois = m.estrelas.length > 1;
    cena(2.2, dois ? frase('estrelas', n) : frase('estrela', n, id: m.estrelas.first), CorManchete.rosa,
        foco: dois ? 'grupo' : m.estrelas.first, zoom: dois ? 2 : 2.2, poses: {for (final p in m.estrelas) p: 'festa'}, estrelas: m.estrelas);
  }
  for (final d in m.desafios) {
    final (de, para) = (d['desafiante'] as String, d['desafiado'] as String);
    cena(2.4, frase('desafio', n, id: de), CorManchete.rosa, foco: de, zoom: 2.4, fala: (de, 'Duvido ${d['desafio']}!'));
    cena(1.6, frase('aceitou', n, id: para), CorManchete.rosa, foco: para, zoom: 2.4, fala: (para, 'Deixa comigo!'));
  }
  return cenas;
}

List<String> _bonus(Map<String, dynamic> d) => [for (final p in _pessoas) if (d[p] == 'bonus') p];

/// "Sem. 2 · qui" e a hora do céu de um dia do mês.
(String, double) _dia(Escalada e, int dia) {
  const nome = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
  final i = vaziosAntes(e.mes) + dia - 1;
  return ('Sem. ${i ~/ 7 + 1} · ${nome[i % 7]}', (dia - 1) / (e.dias.length - 1));
}

/// Último dia do mês que já chegou.
int _hoje(Escalada e) => e.hoje.substring(0, 7) == e.mes ? int.parse(e.hoje.substring(8)) : e.dias.length;

const _zero = {'leo': 0, 'fran': 0, 'sofa': 0};

/// O filme: do dia 1 até hoje.
List<Cena> filmeDoMes(Escalada e) {
  final ate = _hoje(e);
  final (_, amanhecer) = _dia(e, 1);
  final r = [
    Cena(dura: 3.4, abertura: true, de: _zero, para: _zero, manchete: e.aquecimento ? frase('aquecimento', 0) : frase('comeco', int.parse(e.mes.substring(5))), cor: CorManchete.verde, dia: 'Semana 1', ceu: amanhecer),
  ];
  var antes = _zero;
  String? lider;
  for (var i = 0; i < ate; i++) {
    final d = e.dias[i];
    final depois = Escalada.degrausDe(d);
    final (dia, ceu) = _dia(e, i + 1);
    final velhos = {...(d['velhinhos'] as List).cast<String>()};
    final mudou = _contar(
      _Mudou(antes, depois, velhos: velhos, lider: lider, faltas: [for (final p in _pessoas) if (d[p] == 'falta') p], cumpridos: (d['cumpridos'] as List).cast<String>(), estrelas: _bonus(d), desafios: (d['desafios'] as List).cast<Map<String, dynamic>>()),
      e, i, dia, ceu,
    );
    r.addAll(mudou);
    if (mudou.isEmpty && dia.endsWith('sáb')) {
      r.add(Cena(dura: 1.3, de: depois, para: depois, manchete: frase('descanso', i ~/ 7), cor: CorManchete.verde, dia: dia, ceu: ceu, velhos: velhos));
    }
    lider = _naFrente(depois) ?? lider;
    antes = depois;
    if (e.vencedor != null && e.venceuEm == d['data']) r.addAll(vitoria(e));
  }
  return r;
}

/// O topo com fogos. Sem ninguém na bandeira, vence quem está mais alto.
List<Cena> vitoria(Escalada e) {
  final quem = vencedores(e.vencedor);
  final i = e.dias.indexWhere((d) => d['data'] == e.venceuEm);
  final onde = Escalada.degrausDe(e.dias[i]);
  final (dia, ceu) = _dia(e, i + 1);
  final velhos = {...(e.dias[i]['velhinhos'] as List).cast<String>()};
  final sofa = e.vencedor == 'sofa', dois = quem.length > 1;
  // O prêmio do topo aparece quando foi trocado em Configurações.
  final premio = e.premio(degrausTopo) == premioLivre ? null : e.premio(degrausTopo);
  final noTopo = quem.every((p) => onde[p]! >= degrausTopo);
  final poses = {for (final id in todos) id: quem.contains(id) ? 'festa' : id == 'sofa' ? 'chora' : sofa ? 'dorme' : 'palma'};
  Cena cena(double dura, String texto, {String foco = 'topo', double zoom = 1, bool fogos = false}) => Cena(
    dura: dura, de: onde, para: onde, manchete: texto, cor: CorManchete.laranja, dia: dia, ceu: ceu, foco: foco, zoom: zoom, fogos: fogos, vitoria: e.vencedor, velhos: velhos,
    poses: fogos ? poses : {for (final p in quem) p: 'festa'},
  );
  return [
    cena(3, dois
        ? (noTopo ? 'Leo e Fran chegaram ao topo juntos!' : 'Leo e Fran terminaram empatados!')
        : noTopo ? frase('topo', 0, id: quem.first) : '${nomes[quem.first]} terminou o mês mais alto!', foco: dois ? 'grupo' : quem.first, zoom: 2.2),
    cena(8, sofa ? 'O sofá venceu a montanha! Revanche!' : premio != null ? '${dois ? 'Leo e Fran venceram' : '${nomes[quem.first]} venceu'}: $premio!'
        : dois ? 'Leo e Fran venceram! Prêmio para os dois!' : frase('venceu', 0, id: quem.first), fogos: true),
  ];
}

/// Todos parados na posição de agora. Sem [dura], espera a próxima mudança.
Cena aoVivo(Escalada e, {double dura = double.infinity}) {
  final hoje = _hoje(e);
  final (dia, ceu) = _dia(e, hoje);
  final onde = e.degraus, dif = onde['leo']! - onde['fran']!;
  final frente = _naFrente(onde);
  final n = hoje;
  final alto = [onde['leo']!, onde['fran']!].reduce((a, b) => a > b ? a : b);
  final texto = e.vencedor != null
      ? e.vencedor == 'empate' ? 'Leo e Fran venceram a montanha do mês!' : '${e.vencedor == 'sofa' ? 'O sofá' : nomes[e.vencedor]} venceu a montanha do mês!'
      : e.aquecimento && n.isEven
      ? frase('aquecimento', n ~/ 2)
      : onde['sofa']! > alto
      ? 'O sofá está na frente dos dois!'
      : alto == 0
      ? frase('comeco', n)
      : frente == null
      ? frase('empate', n)
      : n % 3 == 2
      ? '${nomes[frente]} na frente! ${alto >= 13 ? 'O topo está perto!' : 'Quem segura?'}'
      : frase('atras', n, id: _outra(frente), quanto: dif.abs());
  return Cena(
    dura: dura, calma: true, de: onde, para: onde, manchete: texto, cor: e.vencedor == null && onde['sofa']! > alto ? CorManchete.vermelha : CorManchete.verde,
    dia: dia, ceu: ceu, velhos: {...(e.dias[hoje - 1]['velhinhos'] as List).cast<String>()}, vitoria: e.vencedor,
  );
}

/// Só o que mudou de [antes] para [agora], no mesmo mês.
List<Cena> novidades(Escalada antes, Escalada agora) {
  if (antes.mes != agora.mes) return const [];
  final faltas = <String>{}, cumpridos = <String>{}, estrelas = <String>{};
  final desafios = <Map<String, dynamic>>[];
  for (var i = 0; i < agora.dias.length; i++) {
    final (a, d) = (antes.dias[i], agora.dias[i]);
    for (final p in _pessoas) {
      if (d[p] == 'falta' && a[p] != 'falta') faltas.add(p);
      if (d[p] == 'bonus' && a[p] != 'bonus') estrelas.add(p);
      if ((d['cumpridos'] as List).contains(p) && !(a['cumpridos'] as List).contains(p)) cumpridos.add(p);
    }
    final velhos = [for (final x in a['desafios'] as List) x['desafiado']];
    desafios.addAll([for (final x in (d['desafios'] as List).cast<Map<String, dynamic>>()) if (!velhos.contains(x['desafiado'])) x]);
  }
  final m = _Mudou(antes.degraus, agora.degraus, faltas: [...faltas], cumpridos: [...cumpridos], estrelas: [...estrelas], desafios: desafios, velhos: aoVivo(agora).velhos, lider: _naFrente(antes.degraus));
  // Falta que não moveu o Sofá (já no topo) ou desafio de um dia apagado: sem cena vazia.
  final (dia, ceu) = _dia(agora, _hoje(agora));
  return _contar(m, agora, _hoje(agora), dia, ceu);
}
