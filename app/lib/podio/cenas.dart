import '../modelo.dart';
import 'montanha.dart' show degrausTopo;

// Transforma os dados da API nas cenas da Escalada. Aqui não se conta degrau
// nenhum: as posições vêm prontas; o app só escolhe câmera, pose e frase.
// A zoeira é só com treino, nunca com peso, corpo ou falta de tempo no fim de semana.

const acampamentos = [4, 8, 12];
const premioLivre = 'Prêmio à escolha';

enum CorManchete { verde, vermelha, laranja, rosa }

/// Um acontecimento: posições antes e depois, câmera, poses e manchete.
class Cena {
  Cena({
    required this.dura, required this.de, required this.para, required this.manchete, required this.cor, required this.dia, required this.ceu,
    this.foco = 'grupo', this.zoom = 1.8, this.quando = const {}, this.poses = const {}, this.velhos = const {},
    this.abertura = false, this.corre = false, this.calma = false, this.faltou = const [], this.estrelas = const [], this.premio = const [], this.acampou = const [],
    this.fala, this.vitoria, this.fogos = false,
  });

  /// Quem está na montanha: as pessoas, na ordem da lista, e o Sofá.
  late final List<String> todos = [for (final p in pessoas) if (de.containsKey(p)) p, 'sofa'];

  final double dura;
  final Map<String, num> de, para;
  final String manchete, dia;
  final CorManchete cor;

  /// Hora do céu: 0 = amanhecer do dia 1, 1 = noite do último dia.
  final double ceu;

  /// 'grupo', 'topo', uma pessoa ou 'sofa'.
  final String foco;
  final double zoom;

  /// Parte da cena em que cada um anda (0 a 1).
  final Map<String, (double, double)> quando;
  final Map<String, String> poses;
  final Set<String> velhos;
  final bool abertura, corre, fogos;

  /// Todos só parados, sem confete, mesmo com a bandeira no topo.
  final bool calma;
  final List<String> faltou, estrelas;

  /// Quem ganha a caixa de presente do desenho original. Os acampamentos não têm
  /// mais prêmio: [acampou] só solta confete.
  final List<String> premio, acampou;
  final (String, String)? fala;
  final String? vitoria;
}

// ------------------------------------------------------------------- frases

const frases = {
  'comeco': ['Começou a escalada do mês!', 'Montanha nova, pernas novas!', 'Todo mundo no pé da montanha!', 'Valendo! Quem chega ao topo?'],
  'aquecimento': ['Mês de aquecimento: em janeiro vale!', 'Só aquecendo! Janeiro é pra valer!'],
  'faltou': ['{N} faltou! O sofá subiu!', '{N} tirou soneca e o sofá subiu!', 'O sofá agradece a falta de {N}!', 'Cadê {o} {N}? O sofá não parou!', '{N} parou para descansar demais!', 'Acorda, {N}! O sofá está subindo!'],
  'faltaram': ['{Quem} faltaram! O sofá sobe {n}!', '{Ns} no cochilo, sofá na trilha!', '{Dupla} falta! O sofá disparou!'],
  'sofaPassou': ['O sofá passou {o} {N}! Que vexame!', 'Perdendo para um sofá, {N}?', 'Até o sofá passou {o} {N}!'],
  'empate': ['Empate! Quem passa primeiro?', 'Lado a lado! Quem treina amanhã?', 'Ombro a ombro na montanha!', 'Empatados! Ninguém quer ficar para trás!'],
  'atras': ['{N}, {falta} para alcançar!', '{N}, bora buscar! {Falta}!', 'Vai deixar barato, {N}? {Falta}!', '{N}, a trilha está te chamando!'],
  'subiram': ['Mais um treino, mais um degrau!', 'Treino feito, degrau vencido!', 'Que ritmo! O sofá está preocupado!', 'Perna firme e montanha acima!'],
  'cumpriu': ['Desafio cumprido! {N} sobe {n}!', '{N} aceitou, foi lá e fez!', 'Duvidaram {do} {N}... e se deram mal!'],
  'virada': ['Virada! {O} {N} passou na frente!', '{N} assumiu a ponta!', 'Olha {o} {N} passando aí!'],
  'desafio': ['{N} mandou um desafio!', '{N} jogou a luva!', '{N} está duvidando de alguém!'],
  'aceitou': ['{O} {N} aceitou!', '{N} topou na hora!', '{N} não foge da trilha!'],
  'estrela': ['{N} ganhou estrela no fim de semana!', 'Treino bônus! Estrela para {o} {N}!', '{N} brilhou no fim de semana!'],
  'estrelas': ['{Ns} ganharam estrela!', 'Fim de semana de estrela para {quem}!'],
  'descanso': ['Fim de semana: descanso sem falta!', 'Pausa merecida no acampamento!', 'Descanso liberado! Segunda tem trilha!'],
  'corrigido': ['Dia corrigido! Placar acertado!'],
  'topo': ['{N} chegou ao topo!'],
  'venceu': ['{N} venceu e escolhe o prêmio!'],
};

/// Frase para várias pessoas ([ids]) entre as [total] que jogam.
String fraseDeGrupo(String tipo, int n, List<String> ids, int total, {int quanto = 0}) {
  final nomesDeles = juntar(ids), eles = ids.length == total ? osN(total) : nomesDeles;
  return frase(tipo, n, quanto: quanto)
      .replaceAll('{Ns}', nomesDeles)
      .replaceAll('{Quem}', eles[0].toUpperCase() + eles.substring(1))
      .replaceAll('{quem}', eles)
      .replaceAll('{Dupla}', const {2: 'Dupla', 3: 'Tripla'}[ids.length] ?? 'Muita');
}

String frase(String tipo, int n, {String? id, int quanto = 0}) {
  final lista = frases[tipo]!;
  var t = lista[n % lista.length];
  final falta = quanto == 1 ? 'falta 1 degrau' : 'faltam $quanto degraus';
  t = t.replaceAll('{falta}', falta).replaceAll('{Falta}', 'F${falta.substring(1)}').replaceAll('{n}', '$quanto');
  if (id == null) return t;
  final a = artigo(id);
  t = t.replaceAll('{N}', nomes[id]!).replaceAll('{o}', a).replaceAll('{O}', a.toUpperCase()).replaceAll('{do}', 'd$a');
  return t[0].toUpperCase() + t.substring(1);
}

// -------------------------------------------------------------- o que houve

/// Tudo o que aconteceu entre duas posições da montanha.
class _Mudou {
  _Mudou(this.de, this.para, {this.faltas = const [], this.cumpridos = const [], this.estrelas = const [], this.desafios = const [], this.velhos = const {}, this.lider, this.feriado = false});

  final Map<String, int> de, para;
  final List<String> faltas, cumpridos, estrelas;
  final List<Map<String, dynamic>> desafios;
  final Set<String> velhos;

  /// Quem estava sozinho na frente antes disso (nulo no começo).
  final String? lider;

  /// As estrelas são de um feriado, e não do fim de semana.
  final bool feriado;

  int subiu(String id) => para[id]! - de[id]!;
}

int _alto(Map<String, int> d) => [for (final p in pessoas) ?d[p]].reduce((a, b) => a > b ? a : b);

/// Quem está sozinho na frente, ou nulo quando dividem a ponta.
String? _naFrente(Map<String, int> d) {
  final alto = _alto(d), la = [for (final p in pessoas) if (d[p] == alto) p];
  return la.length == 1 ? la.first : null;
}

/// Quem está logo atrás da ponta e quantos degraus faltam.
(String, int) _atras(Map<String, int> d) {
  final alto = _alto(d), outros = [for (final p in pessoas) if (d[p] case final n? when n < alto) (p, alto - n)];
  return outros.reduce((a, b) => b.$2 < a.$2 ? b : a);
}

/// [n] só varia as frases.
List<Cena> _contar(_Mudou m, Escalada e, int n, String dia, double ceu) {
  final cenas = <Cena>[];
  final fim = m.para, jogam = [for (final p in pessoas) if (fim.containsKey(p)) p];
  void cena(double dura, String texto, CorManchete cor, {
    Map<String, int>? de, Map<String, int>? para, String foco = 'grupo', double zoom = 1.8, Map<String, String> poses = const {}, bool corre = false,
    Map<String, (double, double)> quando = const {}, List<String> faltou = const [], List<String> estrelas = const [], List<String> acampou = const [], (String, String)? fala,
  }) => cenas.add(Cena(
    dura: dura, manchete: texto, cor: cor, de: de ?? fim, para: para ?? fim, foco: foco, zoom: zoom, poses: poses, corre: corre, quando: quando,
    faltou: faltou, estrelas: estrelas, acampou: acampou, fala: fala, dia: dia, ceu: ceu, velhos: m.velhos,
  ));

  final mexeu = jogam.where((p) => m.subiu(p) != 0).toList();
  // Com desafio cumprido, primeiro as pessoas sobem; o Sofá vem depois.
  var antes = m.de;
  if (m.cumpridos.isNotEmpty) {
    final meio = {...m.para, 'sofa': m.de['sofa']!};
    final quem = m.cumpridos.first;
    final texto = m.cumpridos.length > 1 ? 'Desafios cumpridos! ${juntar(m.cumpridos)} dispararam!' : frase('cumpriu', m.subiu(quem) > 1 ? n : n + 1, id: quem, quanto: m.subiu(quem));
    cena(2.1, texto, CorManchete.rosa, de: antes, para: meio, foco: m.cumpridos.length > 1 ? 'grupo' : quem, zoom: 2.1, corre: true);
    antes = meio;
  }
  if (m.faltas.isNotEmpty) {
    const depois = (.5, .92);
    final passou = m.faltas.where((p) => m.de['sofa']! <= m.de[p]! && fim['sofa']! > fim[p]!).firstOrNull;
    final texto = passou != null
        ? frase('sofaPassou', n, id: passou)
        : m.faltas.length > 1
        ? fraseDeGrupo('faltaram', n, m.faltas, jogam.length, quanto: m.faltas.length)
        : frase('faltou', n, id: m.faltas.first);
    cena(3.3, texto, CorManchete.vermelha, de: antes, para: fim, faltou: m.faltas, poses: {for (final p in m.faltas) p: 'dorme'}, quando: {for (final p in jogam) p: (0, .32), 'sofa': depois});
  } else if (m.cumpridos.isEmpty && (mexeu.isNotEmpty || m.subiu('sofa') != 0)) {
    if (fim.keys.any((id) => m.subiu(id) < 0)) {
      cena(2.2, frase('corrigido', n), CorManchete.verde, de: antes);
    } else {
      final (atras, quanto) = _naFrente(fim) == null ? ('', 0) : _atras(fim);
      final texto = quanto == 0
          ? frase('empate', n)
          : n % 3 == 2
          ? frase('subiram', n ~/ 3)
          : frase('atras', n, id: atras, quanto: quanto);
      cena(mexeu.length == 1 ? 1.7 : 1.2, texto, CorManchete.verde, de: antes, foco: mexeu.length == 1 ? mexeu.first : 'grupo', zoom: mexeu.length == 1 ? 2.1 : 1.8);
    }
  }

  final frente = _naFrente(fim);
  if (frente != null && m.lider != null && frente != m.lider && m.subiu(frente) > 0) {
    cena(2, frase('virada', n, id: frente), CorManchete.rosa, foco: frente, zoom: 2.4, poses: {frente: 'festa'}, fala: (frente, 'Tchau, ${nomes[m.lider]}!'));
  }
  for (final degrau in acampamentos) {
    final quem = jogam.where((p) => m.de[p]! < degrau && fim[p]! >= degrau).toList();
    if (quem.isEmpty) continue;
    cena(quem.length > 1 ? 2.2 : 1.9, '${juntar(quem)} ${quem.length > 1 ? 'chegaram' : 'chegou'} ao acampamento ${acampamentos.indexOf(degrau) + 1}!', CorManchete.laranja,
        foco: quem.length > 1 ? 'grupo' : quem.first, zoom: quem.length > 1 ? 2 : 2.3, poses: {for (final p in quem) p: 'festa'}, acampou: quem);
  }
  // Quem chega ao topo sem ter vencido também comemora; a vitória tem cena própria.
  final noTopo = jogam.where((p) => m.de[p]! < degrausTopo && fim[p]! >= degrausTopo && !vencedores(e.vencedor).contains(p)).toList();
  if (noTopo.isNotEmpty) {
    cena(2, noTopo.length > 1 ? '${juntar(noTopo)} chegaram ao topo!' : frase('topo', 0, id: noTopo.first), CorManchete.laranja,
        foco: noTopo.length > 1 ? 'grupo' : noTopo.first, zoom: 2, poses: {for (final p in noTopo) p: 'festa'});
  }
  if (m.estrelas.isNotEmpty) {
    final dois = m.estrelas.length > 1;
    var texto = dois ? fraseDeGrupo('estrelas', n, m.estrelas, jogam.length) : frase('estrela', n, id: m.estrelas.first);
    if (m.feriado) texto = texto.replaceAll('fim de semana', 'feriado').replaceAll('Fim de semana', 'Feriado');
    cena(2.2, texto, CorManchete.rosa,
        foco: dois ? 'grupo' : m.estrelas.first, zoom: dois ? 2 : 2.2, poses: {for (final p in m.estrelas) p: 'festa'}, estrelas: m.estrelas);
  }
  for (final d in m.desafios) {
    final (de, para) = (d['desafiante'] as String, d['desafiado'] as String);
    cena(2.4, frase('desafio', n, id: de), CorManchete.rosa, foco: de, zoom: 2.4, fala: (de, 'Duvido ${d['desafio']}!'));
    cena(1.6, frase('aceitou', n, id: para), CorManchete.rosa, foco: para, zoom: 2.4, fala: (para, 'Deixa comigo!'));
  }
  return cenas;
}

List<String> _bonus(Escalada e, Map<String, dynamic> d) => [for (final p in e.jogam) if (d[p] == 'bonus') p];

/// Descanso em dia de semana.
bool _feriado(Map<String, dynamic> d) => DateTime.parse(d['data'] as String).weekday < 6;
List<String> _cumpridos(Map<String, dynamic> d) => desafiosLigados ? (d['cumpridos'] as List).cast<String>() : const [];
List<Map<String, dynamic>> _desafios(Map<String, dynamic> d) => desafiosLigados ? (d['desafios'] as List).cast<Map<String, dynamic>>() : const [];

/// "Sem. 2 · qui" e a hora do céu de um dia do mês.
(String, double) _dia(Escalada e, int dia) {
  const nome = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
  final i = vaziosAntes(e.mes) + dia - 1;
  return ('Sem. ${i ~/ 7 + 1} · ${nome[i % 7]}', (dia - 1) / (e.dias.length - 1));
}

/// Último dia do mês que já chegou.
int _hoje(Escalada e) => e.hoje.substring(0, 7) == e.mes ? int.parse(e.hoje.substring(8)) : e.dias.length;

Map<String, int> _zero(Escalada e) => {for (final p in e.jogam) p: 0, 'sofa': 0};

/// O filme: do dia 1 até hoje.
List<Cena> filmeDoMes(Escalada e) {
  final ate = _hoje(e);
  final (_, amanhecer) = _dia(e, 1);
  final r = [
    Cena(dura: 3.4, abertura: true, de: _zero(e), para: _zero(e), manchete: e.aquecimento ? frase('aquecimento', 0) : frase('comeco', int.parse(e.mes.substring(5))), cor: CorManchete.verde, dia: 'Semana 1', ceu: amanhecer),
  ];
  var antes = _zero(e);
  String? lider;
  for (var i = 0; i < ate; i++) {
    final d = e.dias[i];
    final depois = Escalada.degrausDe(d);
    final (dia, ceu) = _dia(e, i + 1);
    final velhos = {...(d['velhinhos'] as List).cast<String>()};
    final mudou = _contar(
      _Mudou(antes, depois, velhos: velhos, lider: lider, faltas: [for (final p in e.jogam) if (d[p] == 'falta') p], cumpridos: _cumpridos(d), estrelas: _bonus(e, d), feriado: _feriado(d), desafios: _desafios(d)),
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
  final todos = [...e.jogam, 'sofa'];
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
        ? (noTopo ? '${juntar(quem)} chegaram ao topo juntos!' : '${juntar(quem)} terminaram empatados!')
        : noTopo ? frase('topo', 0, id: quem.first) : '${nomes[quem.first]} terminou o mês mais alto!', foco: dois ? 'grupo' : quem.first, zoom: 2.2),
    cena(8, sofa ? 'O sofá venceu a montanha! Revanche!' : premio != null ? '${juntar(quem)} ${dois ? 'venceram' : 'venceu'}: $premio!'
        : dois ? '${juntar(quem)} venceram! Prêmio para ${osN(quem.length)}!' : frase('venceu', 0, id: quem.first), fogos: true),
  ];
}

/// Todos parados na posição de agora. Sem [dura], espera a próxima mudança.
Cena aoVivo(Escalada e, {double dura = double.infinity}) {
  final hoje = _hoje(e);
  final (dia, ceu) = _dia(e, hoje);
  final onde = e.degraus, quem = vencedores(e.vencedor);
  final frente = _naFrente(onde);
  final n = hoje;
  final alto = _alto(onde);
  final (atras, quanto) = frente == null ? ('', 0) : _atras(onde);
  final texto = e.vencedor != null
      ? '${e.vencedor == 'sofa' ? 'O sofá' : juntar(quem)} ${quem.length > 1 ? 'venceram' : 'venceu'} a montanha do mês!'
      : e.aquecimento && n.isEven
      ? frase('aquecimento', n ~/ 2)
      : onde['sofa']! > alto
      ? 'O sofá está na frente d${osN(e.jogam.length)}!'
      : alto == 0
      ? frase('comeco', n)
      : frente == null
      ? frase('empate', n)
      : n % 3 == 2
      ? '${nomes[frente]} na frente! ${alto >= 13 ? 'O topo está perto!' : 'Quem segura?'}'
      : frase('atras', n, id: atras, quanto: quanto);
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
  var fds = false;
  for (var i = 0; i < agora.dias.length; i++) {
    final (a, d) = (antes.dias[i], agora.dias[i]);
    for (final p in agora.jogam) {
      if (d[p] == 'falta' && a[p] != 'falta') faltas.add(p);
      if (d[p] == 'bonus' && a[p] != 'bonus') {
        estrelas.add(p);
        if (!_feriado(d)) fds = true;
      }
      if (_cumpridos(d).contains(p) && !_cumpridos(a).contains(p)) cumpridos.add(p);
    }
    final velhos = [for (final x in _desafios(a)) x['desafiado']];
    desafios.addAll([for (final x in _desafios(d)) if (!velhos.contains(x['desafiado'])) x]);
  }
  // Quem entrou no jogo agora começa do pé da montanha, na ordem da lista.
  final de = {for (final id in agora.degraus.keys) id: antes.degraus[id] ?? 0};
  List<String> ordem(Set<String> s) => [for (final p in pessoas) if (s.contains(p)) p];
  final m = _Mudou(de, agora.degraus, faltas: ordem(faltas), cumpridos: ordem(cumpridos), estrelas: ordem(estrelas), feriado: !fds, desafios: desafios, velhos: aoVivo(agora).velhos, lider: _naFrente(de));
  // Falta que não moveu o Sofá (já no topo) ou desafio de um dia apagado: sem cena vazia.
  final (dia, ceu) = _dia(agora, _hoje(agora));
  return _contar(m, agora, _hoje(agora), dia, ceu);
}

/// Tira as paradas menos importantes até caber em [segundos]. O que mexe na
/// posição, as estrelas e a festa do vencedor sempre ficam.
List<Cena> resumir(List<Cena> cenas, double segundos) {
  final r = [...cenas];
  double total() => r.fold(0, (n, c) => n + c.dura);
  bool parada(Cena c) => c.vitoria == null && c.estrelas.isEmpty && c.faltou.isEmpty && c.de.keys.every((k) => c.de[k] == c.para[k]);
  for (final corta in <bool Function(Cena)>[(c) => parada(c) && c.acampou.isNotEmpty, parada]) {
    while (total() > segundos) {
      final i = r.indexWhere(corta);
      if (i < 0) break;
      r.removeAt(i);
    }
  }
  return r;
}
