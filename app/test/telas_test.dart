import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podio/api.dart';
import 'package:podio/controle.dart';
import 'package:podio/demo.dart';
import 'package:podio/main.dart';
import 'package:podio/modelo.dart';
import 'package:podio/nativo.dart';
import 'package:podio/podio/pintor.dart';
import 'package:podio/podio/calendario.dart';
import 'package:podio/podio/cenas.dart';
import 'package:podio/podio/escalada.dart';
import 'package:podio/podio/montanha.dart';
import 'package:podio/telas/calendario.dart';
import 'package:podio/telas/desafio.dart';
import 'package:podio/telas/escalada.dart';
import 'package:podio/telas/inicio.dart';
import 'package:podio/telas/marcar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout_test.dart' show salvar;

class NativoFalso extends Nativo {
  int sons = 0, agendados = 0;
  List<String> enviadas = [];

  @override
  Future<void> tocarFalta() async => sons++;
  @override
  Future<void> agendarEnvio() async => agendados++;
  @override
  Future<List<String>> jaEnviadas() async => enviadas;
}

/// API de mentira: guarda os dias por pessoa e data, como a de verdade.
class ApiFalsa {
  bool online = true;
  bool chaveValida = true;
  Estado estado = estadoDemoAntes(CasoDemo.leo, false);
  final dias = <String, String?>{};

  /// Montanha de hoje: o treino do Leo de sexta, dia 12, ainda não chegou.
  Map<String, dynamic> escalada = escaladaFalsa(sexta: false);
  final pedidos = <Map<String, dynamic>>[];
  int agora = DateTime.utc(2027, 3, 13, 15).millisecondsSinceEpoch;

  late final cliente = MockClient((r) async {
    if (!online) throw http.ClientException('sem internet');
    http.Response json(int s, Map<String, dynamic> j) => http.Response.bytes(utf8.encode(jsonEncode(j)), s);
    if (!chaveValida) return json(401, {'erro': 'Entre de novo.', 'sair': true});
    final extra = <String, dynamic>{};
    if (r.url.path == '/entrar') {
      final c = jsonDecode(r.body) as Map<String, dynamic>;
      if (c['pin'] != '123456') return json(401, {'erro': 'PIN errado. Restam 4 tentativas.'});
      extra.addAll({'quem': c['quem'], 'chave': 'k'});
    } else if (r.url.path == '/dias') {
      final c = jsonDecode(r.body) as Map<String, dynamic>;
      pedidos.add(c);
      final k = '${c['pessoa']} ${c['data']}';
      if (c['corrigir'] != true && dias[k] != null) {
        extra.addAll({'ja_marcado': true, 'tipo': dias[k]});
      } else {
        c['tipo'] == null ? dias.remove(k) : dias[k] = c['tipo'] as String;
      }
    }
    if (r.url.path == '/escalada') return json(200, {'agora': agora, 'escalada': escalada});
    if (r.url.path == '/calendario') {
      final mes = r.url.queryParameters['mes']!;
      return json(200, {'agora': agora, 'calendario': mesFalso(mes)});
    }
    return json(200, {...extra, 'agora': agora, 'estado': estado.json});
  });
}

/// Falta do Leo todo dia 1; o app começou em janeiro de 2027.
Map<String, dynamic> mesFalso(String mes) => {
  'mes': mes, 'primeiro': '2027-01', 'atual': '2027-03',
  'dias': [for (var d = 1; d <= diasNoMes(mes); d++) {'data': '$mes-${'$d'.padLeft(2, '0')}', 'leo': d == 1 ? 'falta' : 'treino', 'fran': 'viagem', 'desafios': <dynamic>[]}],
  'faltas': {'leo': 1, 'fran': 0}, 'treinos': {'leo': diasNoMes(mes) - 1, 'fran': 0},
};

/// Março de 2027 até o sábado 13, com uma falta da Fran.
Map<String, dynamic> escaladaFalsa({bool sexta = true}) {
  final onde = {'leo': 0, 'fran': 0, 'sofa': 0};
  final dias = [
    for (var d = 1; d <= 31; d++)
      () {
        final data = '2027-03-${'$d'.padLeft(2, '0')}';
        String fez(String p) {
          final s = DateTime.parse(data).weekday > 5 ? 'folga' : d > 13 ? 'futuro' : p == 'fran' && d == 4 ? 'falta' : p == 'fran' && d == 9 ? 'viagem' : p == 'leo' && d == 12 && !sexta ? 'futuro' : 'treino';
          if (s == 'treino') onde[p] = onde[p]! + 1;
          if (s == 'falta') onde['sofa'] = onde['sofa']! + 1;
          return s;
        }

        return {'data': data, 'leo': fez('leo'), 'fran': fez('fran'), 'degraus': {...onde}, 'cumpridos': <dynamic>[], 'velhinhos': <dynamic>[], 'desafios': <dynamic>[]};
      }(),
  ];
  return {
    'mes': '2027-03', 'atual': '2027-03', 'hoje': '2027-03-13', 'topo': 16, 'acampamentos': [4, 8, 12], 'aquecimento': false, 'vencedor': null, 'venceu_em': null,
    'degraus': {...onde}, 'dias': dias, 'estrelas': {'leo': 0, 'fran': 0}, 'alcancados': {'leo': <dynamic>[], 'fran': <dynamic>[]},
    'premios': [for (final (n, t) in [(4, 'Acampamento 1'), (8, 'Café na cama'), (12, 'Acampamento 3'), (16, 'Prêmio à escolha')]) {'degrau': n, 'texto': t}],
  };
}

PintorEscalada montanhaDaTela(WidgetTester t) => t.widgetList<CustomPaint>(find.byType(CustomPaint)).map((w) => w.painter).whereType<PintorEscalada>().single;
Map<String, num> posicoes(WidgetTester t) => montanhaDaTela(t).motor.cena.para;

/// Deixa a animação correr, em quadros de verdade.
Future<void> correr(WidgetTester t, double segundos) async {
  for (var i = 0; i < segundos * 25; i++) {
    await t.pump(const Duration(milliseconds: 40));
  }
}

PintorCalendario calendarioDaTela(WidgetTester t) => t.widgetList<CustomPaint>(find.byType(CustomPaint)).map((w) => w.painter).whereType<PintorCalendario>().first;
PintorCalendarioTv calendarioDaTv(WidgetTester t) => t.widgetList<CustomPaint>(find.byType(CustomPaint)).map((w) => w.painter).whereType<PintorCalendarioTv>().first;

Future<(Controle, ApiFalsa, NativoFalso)> preparar({String? quem = 'leo', bool tv = false, Map<String, Object> salvo = const {}, DateTime Function()? relogio}) async {
  SharedPreferences.setMockInitialValues({if (quem != null) ...{'quem': quem, 'chave': 'k'}, ...salvo});
  final api = ApiFalsa();
  final nativo = NativoFalso();
  final c = Controle(
    api: Api(cliente: api.cliente, endereco: 'https://api'),
    prefs: await SharedPreferences.getInstance(), nativo: nativo, tv: tv,
    relogio: relogio ?? () => DateTime.fromMillisecondsSinceEpoch(api.agora),
  );
  await c.iniciar();
  return (c, api, nativo);
}

Future<void> foto(WidgetTester t, String nome) async {
  final o = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('foto')));
  await t.runAsync(() async => salvar(await o.toImage(pixelRatio: t.view.devicePixelRatio), nome));
}

Future<void> montar(WidgetTester t, Controle c, {bool tv = false}) async {
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = tv ? const Size(1920, 1080) : const Size(780, 1688);
  addTearDown(t.view.reset);
  FocusManager.instance.highlightStrategy = tv ? FocusHighlightStrategy.alwaysTraditional : FocusHighlightStrategy.automatic;
  await t.pumpWidget(RepaintBoundary(key: const Key('foto'), child: PodioApp(c)));
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

Future<void> tecla(WidgetTester t, LogicalKeyboardKey k, [int vezes = 1]) async {
  for (var i = 0; i < vezes; i++) {
    await t.sendKeyEvent(k);
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 400));
  }
}

PintorPodio pintorDaTela(WidgetTester t) => t.widgetList<CustomPaint>(find.byType(CustomPaint)).map((w) => w.painter).whereType<PintorPodio>().single;

/// Desmonta para encerrar os temporizadores do app.
Future<void> fechar(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 3));
}

void main() {
  group('marcação sem internet', () {
    test('guarda com a data certa e envia sozinha depois', () async {
      final (c, api, nativo) = await preparar();
      api.online = false;
      final r = await c.marcar('leo', 'treino');
      expect(r.situacao, Situacao.guardado);
      expect(nativo.agendados, 1);
      api.agora += const Duration(days: 2).inMilliseconds;
      api.online = true;
      await c.atualizar();
      expect(api.dias, {'leo 2027-03-13': 'treino'});
      expect(api.pedidos.single['atrasada'], true);
      expect(c.fila, isEmpty);
    });

    test('sobrevive a fechar o app e não repete o que o Android já enviou', () async {
      final (c, api, _) = await preparar();
      api.online = false;
      await c.marcar('leo', 'treino');
      final prefs = await SharedPreferences.getInstance();
      final c2 = Controle(api: Api(cliente: api.cliente, endereco: 'https://api'), prefs: prefs, nativo: NativoFalso());
      await c2.iniciar();
      expect(c2.fila, hasLength(1));
      final enviada = NativoFalso()..enviadas = [c2.fila.single['id'] as String];
      final c3 = Controle(api: Api(cliente: api.cliente, endereco: 'https://api'), prefs: prefs, nativo: enviada);
      await c3.iniciar();
      expect(c3.fila, isEmpty);
    });

    test('marcar duas vezes avisa e guarda uma só', () async {
      final (c, api, _) = await preparar();
      api.online = false;
      await c.marcar('leo', 'treino');
      expect((await c.marcar('leo', 'treino')).situacao, Situacao.jaMarcado);
      expect(c.fila, hasLength(1));
    });

    test('desfazer sem internet não deixa treino no banco', () async {
      final (c, api, _) = await preparar();
      api.online = false;
      await c.marcar('leo', 'treino');
      await c.desfazer('leo', '2027-03-13');
      api.online = true;
      await c.atualizar();
      expect(api.dias, isEmpty);
    });

    test('perto da meia-noite vale o dia de São Paulo, com o relógio da API', () async {
      // 23:30 de sábado em São Paulo já é domingo em UTC.
      final (c, api, _) = await preparar();
      api.agora = DateTime.utc(2027, 3, 14, 2, 30).millisecondsSinceEpoch;
      expect(c.hoje, '2027-03-13');
      final (errado, api2, _) = await preparar(relogio: () => DateTime.utc(2027, 3, 20));
      await errado.atualizar();
      expect(errado.hoje, '2027-03-13');
      expect(api2.pedidos, isEmpty);
    });
  });

  test('preguiça sem internet pode virar treino no mesmo dia', () async {
    final (c, api, _) = await preparar();
    api.online = false;
    await c.marcar('leo', 'preguica');
    expect((await c.marcar('leo', 'preguica')).situacao, Situacao.jaMarcado);
    expect((await c.marcar('leo', 'treino')).situacao, Situacao.guardado);
    api.online = true;
    await c.atualizar();
    expect(api.dias, {'leo 2027-03-13': 'treino'});
  });

  test('dia duplicado: a API avisa e o app repassa', () async {
    final (c, _, _) = await preparar();
    expect((await c.marcar('leo', 'treino')).situacao, Situacao.enviado);
    expect((await c.marcar('leo', 'treino')).situacao, Situacao.jaMarcado);
  });

  test('dados com mais de 1 hora avisam na manchete', () async {
    var agora = DateTime.utc(2027, 3, 13, 15);
    final (c, api, _) = await preparar(relogio: () => agora);
    await c.atualizar();
    api.online = false;
    agora = agora.add(const Duration(minutes: 59));
    expect(c.avisoDesatualizado, isNull);
    agora = agora.add(const Duration(minutes: 2));
    expect(c.avisoDesatualizado, 'Desatualizado desde 13/03 às 12:00');
  });

  testWidgets('celular: entra com PIN, marca, desfaz e vê o pódio', (t) async {
    final (c, api, _) = await preparar(quem: null);
    await montar(t, c);
    await foto(t, 'cel_quem');
    await t.tap(find.text('Leo'));
    await t.pumpAndSettle();
    for (final n in '000000'.split('')) {
      await t.tap(find.text(n));
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(find.textContaining('PIN errado'), findsOneWidget);
    await foto(t, 'cel_pin');
    for (final n in '123456'.split('')) {
      await t.tap(find.text(n));
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(find.text('Oi, Leo!'), findsOneWidget);
    await foto(t, 'cel_inicio');
    await t.tap(find.text('Fui na academia hoje'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Treino bônus! Você ganhou uma estrela'), findsOneWidget); // é sábado
    await foto(t, 'cel_confirma');
    await t.tap(find.textContaining('Desfazer'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(api.dias, isEmpty);
    await t.pump(const Duration(seconds: 5));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Fui na academia hoje'));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(find.byType(PodioCelular), findsOneWidget);
    await fechar(t);
  });

  testWidgets('dia útil tem Preguiça e confirmação normal; fim de semana não tem Preguiça', (t) async {
    final (c, api, _) = await preparar();
    await montar(t, c);
    expect(find.text('Preguiça'), findsNothing);
    await foto(t, 'cel_fim_de_semana');
    api.agora = DateTime.utc(2027, 3, 15, 15).millisecondsSinceEpoch;
    await c.atualizar();
    await t.pump();
    expect(find.text('Preguiça'), findsOneWidget);
    await t.tap(find.text('Fui na academia hoje'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Treino marcado! 💪'), findsOneWidget);
    await fechar(t);
  });

  testWidgets('desafio no fim de semana: mostra "na segunda" e esconde os de hoje', (t) async {
    final (c, api, _) = await preparar(quem: 'fran');
    final j = jsonDecode(jsonEncode(estadoDemo().json)) as Map<String, dynamic>;
    (j['opcoes']['desafio'] as List).add({'id': 'd3', 'texto': 'treinar ainda hoje', 'dias': 0, 'treinos': 1, 'agora': false});
    api.estado = Estado(j);
    await c.atualizar();
    await montar(t, c);
    abrirDesafio(t.element(find.text('Fui na academia hoje')));
    await t.pumpAndSettle();
    expect(find.text('treinar na segunda'), findsOneWidget);
    expect(find.text('treinar ainda hoje'), findsNothing);
    await fechar(t);
  });

  test('estado e mês salvos por uma versão antiga continuam abrindo', () {
    final j = jsonDecode(jsonEncode(estadoDemo(CasoDemo.leo, false).json)) as Map<String, dynamic>..remove('pessoas')..remove('feriados');
    final e = Estado(j);
    expect(e.podio.map((p) => p.colocacao), [1, 2, 3]);
    expect(e.jogam, ['leo', 'fran']);
    expect((e.descanso('2027-03-13'), e.descanso('2027-03-15'), e.feriado('2027-03-15')), (true, false, null));
    expect(vencedores('empate'), ['leo', 'fran']);
    expect(Calendario({...mesFalso('2027-02')}).estrelas('leo'), 0);
  });

  testWidgets('celular: demonstração abre com o HTML aprovado e não usa a API', (t) async {
    final (c, api, nativo) = await preparar();
    await montar(t, c);
    final antes = api.pedidos.length;
    c.entrarDemo();
    await t.pump();
    await t.ensureVisible(find.text('Ver pódio'));
    await t.tap(find.text('Ver pódio'));
    await t.pump();
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(nativo.sons, 1);
    expect(pintorDaTela(t).mudanca, isNull);
    expect(pintorDaTela(t).estado.podio.map((p) => p.id), ['fran', 'sofa', 'leo', 'flavio']);
    await foto(t, 'cel_podio');
    await c.marcar('leo', 'treino');
    expect(api.pedidos.length, antes);
    await fechar(t);
  });

  testWidgets('TV: tudo pelo controle remoto', (t) async {
    final (c, api, _) = await preparar(quem: 'tv', tv: true);
    await montar(t, c, tv: true);
    await tecla(t, LogicalKeyboardKey.arrowDown);
    expect(find.byType(QuemTela), findsOneWidget);
    await foto(t, 'tv_quem');
    await tecla(t, LogicalKeyboardKey.arrowRight);
    await tecla(t, LogicalKeyboardKey.select);
    expect(find.text('Oi, Fran!'), findsOneWidget);
    await foto(t, 'tv_pessoa');
    await tecla(t, LogicalKeyboardKey.select); // "Fui na academia hoje" já tem o foco
    expect(api.dias, {'fran 2027-03-13': 'treino'});
    await foto(t, 'tv_confirma');
    await tecla(t, LogicalKeyboardKey.select);
    expect(find.byType(QuemTela), findsNothing);
    await tecla(t, LogicalKeyboardKey.select); // com os desafios escondidos, OK também abre
    expect(find.byType(DesafioTela), findsNothing);
    expect(find.byType(QuemTela), findsOneWidget);
    await fechar(t);
  });

  test('avatar: vira velhinho na 3ª falta e volta por correção ou na segunda', () {
    final (antes, depois) = (estadoDemoAntes(), estadoDemo());
    expect(Mudanca(antes, depois).envelheceu, {'leo'});
    expect(Mudanca(depois, antes).rejuvenesceu, {'leo'});
    final j = jsonDecode(jsonEncode(antes.json)) as Map<String, dynamic>;
    j['semana'] = '2027-03-15';
    for (final p in j['podio'] as List) {
      p['faltas'] = 0;
    }
    final m = Mudanca(depois, Estado(j));
    expect(m.rejuvenesceu, {'leo'});
    expect((m.faltou.isEmpty, m.animar), (true, true));
    expect(Mudanca(estadoDemoAntes(CasoDemo.dois), estadoDemo(CasoDemo.dois)).envelheceu, {'leo', 'fran', 'flavio'});
    // Quando o Flávio entra, o pódio muda de tamanho: sem animação.
    expect(Mudanca(estadoDemoAntes(CasoDemo.leo, false), estadoDemo()).animar, false);
  });

  test('calendário: tamanho dos meses, 6 semanas e virada de ano', () {
    expect(['2027-02', '2028-02', '2027-04', '2027-12'].map(diasNoMes), [28, 29, 30, 31]);
    expect(MedidasCalendario('2027-05').semanas, 6);
    expect(MedidasCalendario('2027-02').semanas, 4);
    // Na TV o mês tem sempre a mesma altura e o último dia cabe na tela.
    for (final (mes, semanas) in [('2027-02', 4), ('2027-01', 5), ('2027-05', 6)]) {
      final m = MedidasCalendarioTv(mes);
      expect((m.semanas, m.dia(1).top), (semanas, 42.0));
      expect(m.dia(m.total).bottom, closeTo(522, 0.01));
    }
    expect((somarMes('2026-12', 1), somarMes('2027-01', -1)), ('2027-01', '2026-12'));
  });

  test('calendário: sem internet mostra o que ficou salvo', () async {
    final (c, api, _) = await preparar();
    await c.atualizar();
    api.online = false;
    final prefs = await SharedPreferences.getInstance();
    final c2 = Controle(api: Api(cliente: api.cliente, endereco: 'https://api'), prefs: prefs, nativo: NativoFalso(), relogio: () => DateTime.fromMillisecondsSinceEpoch(api.agora));
    await c2.iniciar();
    await c2.abrirMes('2027-03');
    expect(c2.calendario('2027-03')!.faltas('leo'), 1);
    expect(c2.primeiroMes, '2027-01');
    await c2.abrirMes('2027-02');
    expect((c2.calendario('2027-02'), c2.mesFalhou('2027-02')), (null, true));
  });

  testWidgets('celular: calendário abre pelo botão, troca de mês e mostra o dia', (t) async {
    final (c, _, _) = await preparar();
    await montar(t, c);
    await foto(t, 'cel_inicio_calendario');
    await t.tap(find.text('Calendário'));
    await t.pumpAndSettle();
    expect(calendarioDaTela(t).mes, '2027-03');
    await t.timedDrag(find.byType(PageView), const Offset(300, 0), const Duration(milliseconds: 200));
    await t.pumpAndSettle();
    expect(calendarioDaTela(t).mes, '2027-02');
    await foto(t, 'cel_calendario');
    final q = t.getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PintorCalendario));
    await t.tapAt(q.topLeft + const Offset(20, 28)); // seta do topo
    await t.pumpAndSettle();
    expect(calendarioDaTela(t).mes, '2027-01');
    await t.tapAt(q.topRight + const Offset(-20, 28));
    await t.pumpAndSettle();
    expect(calendarioDaTela(t).mes, '2027-02');
    await t.tapAt(q.topLeft + MedidasCalendario('2027-02').dia(1).center * (q.width / 360));
    await t.pumpAndSettle();
    expect(find.text('Segunda, 01/02/2027'), findsOneWidget);
    expect(find.text('Leo: Falta'), findsOneWidget);
    await foto(t, 'cel_quadro');
    await fechar(t);
  });

  testWidgets('TV: calendário pelas setas, volta para onde estava e 2 minutos de espera', (t) async {
    final (c, api, _) = await preparar(quem: 'tv', tv: true);
    api.agora = DateTime.utc(2027, 3, 2, 15).millisecondsSinceEpoch;
    await montar(t, c, tv: true);
    const direita = LogicalKeyboardKey.arrowRight, esquerda = LogicalKeyboardKey.arrowLeft;
    const cima = LogicalKeyboardKey.arrowUp, baixo = LogicalKeyboardKey.arrowDown;
    (String, int?) onde() => (calendarioDaTv(t).mes, calendarioDaTv(t).foco);
    await tecla(t, direita);
    expect(onde(), ('2027-03', 2));
    await tecla(t, esquerda, 2);
    expect(onde(), ('2027-02', 28));
    await tecla(t, baixo);
    expect(onde(), ('2027-03', 7));
    await tecla(t, cima);
    expect(onde(), ('2027-03', 0));
    await tecla(t, esquerda, 3);
    expect(onde(), ('2027-01', 0)); // não passa do primeiro uso
    await tecla(t, baixo);
    await tecla(t, LogicalKeyboardKey.select);
    expect(find.text('Leo: Falta'), findsOneWidget);
    await foto(t, 'tv_quadro');
    await tecla(t, LogicalKeyboardKey.select);
    expect(find.text('Leo: Falta'), findsNothing);
    await foto(t, 'tv_calendario');
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(CalendarioTela), findsNothing);
    // Pela tela "Quem é você?", e volta para ela.
    await tecla(t, baixo, 2);
    await foto(t, 'tv_quem_calendario');
    await tecla(t, LogicalKeyboardKey.select);
    expect(find.byType(CalendarioTela), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(QuemTela), findsOneWidget);
    await tecla(t, LogicalKeyboardKey.select);
    await t.pump(const Duration(seconds: 110));
    expect(find.byType(CalendarioTela), findsOneWidget);
    await t.pump(const Duration(seconds: 12));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(CalendarioTela), findsNothing);
    await fechar(t);
  });

  testWidgets('demonstração: escolhas funcionam e não usam a API', (t) async {
    final (c, api, _) = await preparar(quem: null, tv: true);
    await montar(t, c, tv: true);
    await t.tap(find.text('Ver demonstração'));
    await t.pumpAndSettle();
    await foto(t, 'tv_demo');
    await t.tap(find.text('Todos com 3 faltas'));
    for (var i = 0; i < 7; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    await foto(t, 'tv_velhinhos');
    expect(['leo', 'fran', 'flavio'].every(pintorDaTela(t).estado.velhinho), true);
    await tecla(t, LogicalKeyboardKey.arrowRight);
    await foto(t, 'tv_calendario_demo');
    expect(calendarioDaTv(t).mes, mesDemo);
    expect(api.pedidos, isEmpty);
    await fechar(t);
  });

  testWidgets('TV: rodapé e correção alcançáveis pelas setas', (t) async {
    final (c, api, _) = await preparar(quem: 'tv', tv: true);
    api.estado = Estado({...api.estado.json, 'premios': [{'degrau': 12, 'texto': 'Acampamento 3'}, {'degrau': 16, 'texto': 'Prêmio à escolha'}]});
    await montar(t, c, tv: true);
    await tecla(t, LogicalKeyboardKey.arrowUp);
    await tecla(t, LogicalKeyboardKey.select);
    expect(find.byType(PessoaTela), findsOneWidget);
    await tecla(t, LogicalKeyboardKey.arrowDown, 2);
    await tecla(t, LogicalKeyboardKey.select);
    expect(find.byType(CorrigirTela), findsOneWidget);
    await foto(t, 'tv_corrigir');
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await tecla(t, LogicalKeyboardKey.arrowDown, 2);
    await tecla(t, LogicalKeyboardKey.arrowRight);
    await tecla(t, LogicalKeyboardKey.select);
    expect(find.text('Configurações'), findsWidgets);
    expect(find.text('Lista de prendas'), findsNothing);
    expect(find.text('Lista de desafios'), findsNothing);
    expect(find.textContaining('Abrir a Escalada sozinha'), findsOneWidget);
    await foto(t, 'tv_config');
    await t.ensureVisible(find.text('Prêmio da Escalada'));
    await t.tap(find.text('Prêmio da Escalada'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Prêmio do topo'), findsOneWidget);
    expect(find.text('Prêmio à escolha'), findsOneWidget);
    await foto(t, 'tv_premio');
    await fechar(t);
  });

  testWidgets('TV: 15 segundos parados voltam ao pódio', (t) async {
    final (c, _, _) = await preparar(quem: 'tv', tv: true);
    await montar(t, c, tv: true);
    await tecla(t, LogicalKeyboardKey.arrowDown);
    await tecla(t, LogicalKeyboardKey.select);
    await t.pump(const Duration(seconds: 13));
    expect(find.byType(PessoaTela), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(PessoaTela), findsNothing);
    await fechar(t);
  });

  testWidgets('TV: recebe a falta do banco em 15 segundos, anima e volta ao layout', (t) async {
    final (c, api, nativo) = await preparar(quem: 'tv', tv: true);
    await montar(t, c, tv: true);
    expect(pintorDaTela(t).mudanca, isNull);
    api.estado = estadoDemo(CasoDemo.leo, false);
    await t.pump(const Duration(seconds: 15));
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 50));
    expect(pintorDaTela(t).mudanca, isNotNull);
    for (final ms in [350, 500, 700, 700]) {
      await t.pump(Duration(milliseconds: ms));
      await foto(t, 'anima_${pintorDaTela(t).t.toStringAsFixed(2)}');
    }
    expect(nativo.sons, 1);
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    expect(pintorDaTela(t).mudanca, isNull);
    expect(pintorDaTela(t).t, 1);
    await fechar(t);
  });

  testWidgets('chave recusada volta para a tela do PIN', (t) async {
    final (c, api, _) = await preparar(quem: 'tv', tv: true);
    await montar(t, c, tv: true);
    await tecla(t, LogicalKeyboardKey.arrowDown);
    api.chaveValida = false;
    await t.pump(const Duration(seconds: 15));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('PIN da TV'), findsOneWidget);
    await foto(t, 'tv_pin');
    await fechar(t);
  });

  testWidgets('empate e calendário da TV para conferir no olho', (t) async {
    await t.runAsync(() async {
      final g = ui.PictureRecorder();
      final tela = Canvas(g)..drawColor(const Color(0xFF14161C), BlendMode.src);
      void quadro(int n, void Function() pintar) {
        tela.save();
        tela.translate(970.0 * (n % 3), 550.0 * (n ~/ 3));
        tela.clipRect(const Rect.fromLTWH(0, 0, 960, 540));
        pintar();
        tela.restore();
      }

      const tv = Size(960, 540);
      Estado empate(int colocacao, int faltas) {
        final j = jsonDecode(jsonEncode(estadoDemo(CasoDemo.empate, false).json)) as Map<String, dynamic>;
        final ordem = colocacao == 1 ? ['leo', 'fran', 'sofa'] : ['sofa', 'leo', 'fran'];
        j['podio'] = [
          for (final (i, id) in ordem.indexed)
            {'id': id, 'nome': nomes[id], 'posicao': i + 1, 'colocacao': id == 'sofa' ? i + 1 : colocacao, 'pontos': id == 'sofa' ? 40 : 40 - 10 * colocacao, 'faltas': id == 'sofa' ? 0 : faltas},
        ];
        return Estado(j);
      }

      quadro(0, () => PintorPodio(estadoDemo(CasoDemo.empate), medidas: medidasTv).paint(tela, tv));
      quadro(1, () => PintorPodio(empate(1, 2), medidas: medidasTv).paint(tela, tv));
      quadro(2, () => PintorPodio(empate(2, 3), medidas: medidasTv).paint(tela, tv));
      final m = Mudanca(estadoDemoAntes(CasoDemo.empate), estadoDemo(CasoDemo.empate));
      quadro(3, () => PintorPodio(m.depois, medidas: medidasTv, mudanca: m, t: 0.62).paint(tela, tv));
      quadro(4, () => PintorPodio(estadoDemo(CasoDemo.estrela), medidas: medidasTv).paint(tela, tv));
      for (final (i, mes) in ['2027-02', '2027-05'].indexed) {
        final j = mesFalso(mes);
        (j['dias'] as List)[2]['leo'] = i == 0 ? 'preguica' : 'bonus';
        quadro(6 + i, () => PintorCalendarioTv(mes, Calendario(j), foco: i == 0 ? 0 : 31).paint(tela, tv));
      }
      quadro(5, () => PintorPodio(estadoDemo(CasoDemo.empate, false), medidas: medidasTv).paint(tela, tv));
      quadro(8, () => PintorCalendarioTv('2027-05', null, foco: 1).paint(tela, tv));
      await salvar(await g.endRecording().toImage(2900, 1640), 'empate_e_calendario');
    });
  });

  testWidgets('estados do pódio para conferir no olho', (t) async {
    Estado variar(void Function(Map<String, dynamic>) f) {
      final j = jsonDecode(jsonEncode(estadoDemo(CasoDemo.leo, false).json)) as Map<String, dynamic>;
      f(j);
      return Estado(j);
    }

    List<Map<String, dynamic>> podio(List<(String, int, int)> l) => [
      for (final (i, (id, pts, f)) in l.indexed) {'id': id, 'nome': nomes[id], 'posicao': i + 1, 'pontos': pts, 'faltas': f},
    ];
    final casos = [
      variar((j) {
        j['podio'] = podio([('leo', 60, 1), ('fran', 40, 2), ('sofa', 30, 0)]);
        j['botao']['texto'] = 'Leo: treinar 2 vezes em 3 dias ou fazer o café da manhã';
      }),
      variar((j) {
        j['podio'] = podio([('sofa', 120, 0), ('leo', 0, 6), ('fran', 0, 6)]);
        j['botao']['texto'] = 'Leo: treinar hoje ou lavar a louça\nFran: treinar 2 dias seguidos ou lavar o banheiro';
      }),
      variar((j) {
        j['podio'] = podio([('fran', 50, 3), ('leo', 40, 1), ('sofa', 40, 0)]);
        j['dias']['leo'] = ['doente', 'viagem', 'treino', 'falta', 'folga', 'preguica', 'folga'];
        j['manchete'] = {'texto': 'O sofá ficou no banco de reservas!', 'falta': false};
      }),
      variar((j) => j['podio'] = podio([('leo', 60, 0), ('fran', 40, 1), ('sofa', 10, 0)])),
    ];
    await t.runAsync(() async {
      // Quadros da troca de avatar, ida e volta, e um mês de 6 semanas.
      final g = ui.PictureRecorder();
      final tela = Canvas(g)..drawColor(const Color(0xFF14161C), BlendMode.src);
      final (antes, depois) = (estadoDemoAntes(CasoDemo.fran, false), estadoDemo(CasoDemo.fran, false));
      for (final (i, passo) in [0.3, 0.42, 0.5, 0.58, 1.0].indexed) {
        for (final (l, m) in [Mudanca(antes, depois), Mudanca(depois, antes)].indexed) {
          tela.save();
          tela.translate(370.0 * i, 340.0 * l);
          tela.clipRect(const Rect.fromLTWH(0, 0, 360, 335));
          PintorPodio(m.depois, mudanca: m, t: passo).paint(tela, medidasCelular.tamanho);
          tela.restore();
        }
      }
      tela.translate(1850, 0);
      final maio = PintorCalendario('2027-05', Calendario(mesFalso('2027-05')), foco: 31);
      maio.paint(tela, maio.medidas.tamanho);
      await salvar(await g.endRecording().toImage(2220, 680), 'troca_avatar');
      for (final (n, m) in [('cel', medidasCelular), ('tv', medidasTv)]) {
        final g = ui.PictureRecorder();
        final tela = Canvas(g)..drawColor(const Color(0xFF14161C), BlendMode.src);
        final largura = m.tamanho.width + 10;
        for (final (i, e) in casos.indexed) {
          tela.save();
          tela.translate(n == 'cel' ? largura * i : largura * (i % 2), n == 'cel' ? 0 : (m.tamanho.height + 10) * (i ~/ 2));
          PintorPodio(e, medidas: m).paint(tela, m.tamanho);
          tela.restore();
        }
        await salvar(await g.endRecording().toImage((largura * (n == 'cel' ? 4 : 2)).round(), (m.tamanho.height * (n == 'cel' ? 1 : 2) + 10).round()), 'casos_$n');
      }
    });
  });

  group('Escalada', () {
    // Fora do relógio de mentira, senão a imagem nunca fica pronta.
    setUpAll(Cenario.unico.preparar);

    test('filme: anda dia a dia até a posição da API e nunca desce', () {
      for (final caso in ['exemplo', 'virada', 'fran', 'leo', 'flavio', 'tres', 'sofa']) {
        final (_, e) = escaladaDemo(caso);
        final cenas = filmeDoMes(e);
        for (var i = 1; i < cenas.length; i++) {
          expect(cenas[i].de, cenas[i - 1].para, reason: '$caso, cena $i');
          for (final id in [...pessoas, 'sofa']) {
            expect(cenas[i].para[id]! >= cenas[i].de[id]!, true);
          }
        }
        expect(cenas.last.para, e.degraus, reason: caso);
        expect(cenas.where((c) => c.fogos).length, e.vencedor == null ? 0 : 1);
        expect(cenas.expand((c) => c.estrelas).length, e.jogam.map(e.estrelas).reduce((a, b) => a + b));
      }
    });

    test('novidades mostram só o último acontecimento', () {
      List<Cena> de(String caso) => novidades(escaladaDemo(caso).$1, escaladaDemo(caso).$2);
      final virada = de('virada');
      expect(virada.map((c) => c.fala).nonNulls, [('fran', 'Tchau, Leo!')]);
      expect(virada.last.para, escaladaDemo('virada').$2.degraus);
      expect(de('sofa').first.faltou, ['leo']);
      expect(de('tres').last.vitoria, isNull);
      final (antes, _) = escaladaDemo('fran');
      expect(novidades(antes, antes), isEmpty);
      // Um dia corrigido para menos também leva à posição da API.
      final volta = novidades(escaladaDemo('fran').$2, antes);
      expect(volta.last.para, antes.degraus);
      expect(volta.last.manchete, frases['corrigido']!.first);
    });

    test('balões do desafio só aparecem com os desafios ligados', () {
      final j = jsonDecode(jsonEncode(escaladaDemo('virada').$2.json)) as Map<String, dynamic>;
      (j['dias'] as List)[24]['desafios'] = [{'desafiante': 'leo', 'desafiado': 'fran', 'desafio': 'treinar amanhã'}];
      List<(String, String)> falas() => filmeDoMes(Escalada(j)).map((c) => c.fala).nonNulls.toList();
      expect(falas().where((f) => f.$2.startsWith('Duvido')), isEmpty);
      desafiosLigados = true;
      addTearDown(() => desafiosLigados = false);
      expect(falas(), containsAllInOrder([('leo', 'Duvido treinar amanhã!'), ('fran', 'Deixa comigo!')]));
    });

    testWidgets('manchetes: mais de 20, em uma linha, sem falar de peso ou corpo', (t) async {
      const grupo = ['faltaram', 'estrelas'];
      final todas = {
        for (final tipo in frases.keys)
          for (var i = 0; i < frases[tipo]!.length; i++) ...[
            if (!grupo.contains(tipo)) for (final id in pessoas) frase(tipo, i, id: id, quanto: 12),
            if (grupo.contains(tipo)) for (final (ids, n) in [(['leo', 'fran'], 2), (['leo', 'fran'], 3), (['fran', 'flavio'], 3), (pessoas, 3)]) fraseDeGrupo(tipo, i, ids, n, quanto: ids.length),
          ],
      };
      expect(todas, containsAll(['Os três faltaram! O sofá sobe 3!', 'Fran e Flávio ganharam estrela!', 'Cadê o Flávio? O sofá não parou!', 'Os dois faltaram! O sofá sobe 2!']));
      expect(frases.values.expand((l) => l).length, greaterThanOrEqualTo(20));
      for (final f in todas) {
        expect(f, isNot(matches(RegExp(r'peso|gord|magr|barrig|quilo|kg|corpo|[{}]', caseSensitive: false))));
        expect(PintorPodio.largura(f, 35, FontWeight.w500), lessThan(900), reason: f);
      }
    });

    testWidgets('TV: esquerda abre, OK toca e pausa o filme, Voltar volta e 2 minutos de espera', (t) async {
      final (c, _, _) = await preparar(quem: 'tv', tv: true);
      await montar(t, c, tv: true);
      await tecla(t, LogicalKeyboardKey.arrowLeft);
      expect(posicoes(t), {'leo': 9, 'fran': 8, 'sofa': 1});
      await foto(t, 'tv_escalada');
      final motor = montanhaDaTela(t).motor;
      await tecla(t, LogicalKeyboardKey.select);
      await correr(t, 6);
      expect(motor.cena.dia, startsWith('Sem. 1'));
      await tecla(t, LogicalKeyboardKey.select);
      expect(find.text('Pausado'), findsOneWidget);
      final parado = motor.tp;
      await correr(t, 1);
      expect(motor.tp, parado);
      await tecla(t, LogicalKeyboardKey.select);
      await correr(t, 60);
      expect(motor.cena.dura, double.infinity); // o filme acabou e ficou ao vivo
      expect(posicoes(t), {'leo': 9, 'fran': 8, 'sofa': 1});
      await t.pump(const Duration(minutes: 1));
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(EscaladaTela), findsNothing);
      // Pelo botão de "Quem é você?", e Voltar retorna para lá.
      await tecla(t, LogicalKeyboardKey.arrowDown, 3);
      await foto(t, 'tv_quem_escalada');
      await tecla(t, LogicalKeyboardKey.select);
      expect(find.byType(EscaladaTela), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(QuemTela), findsOneWidget);
      await fechar(t);
    });

    /// Chega um treino: o pódio anima e depois a TV abre a Escalada.
    Future<(Controle, ApiFalsa)> treinoNaTv(WidgetTester t) async {
      final (c, api, _) = await preparar(quem: 'tv', tv: true);
      await montar(t, c, tv: true);
      api.estado = estadoDemo(CasoDemo.leo, false);
      api.escalada = escaladaFalsa();
      await t.pump(const Duration(seconds: 15));
      await t.pump(const Duration(milliseconds: 100));
      return (c, api);
    }

    testWidgets('TV: depois de uma marcação abre sozinha, mostra a subida e volta', (t) async {
      final (c, _) = await treinoNaTv(t);
      expect(find.byType(EscaladaTela), findsNothing); // o pódio anima primeiro
      await correr(t, 4.5);
      expect(find.byType(EscaladaTela), findsOneWidget);
      expect(montanhaDaTela(t).motor.cena.para, {'leo': 9, 'fran': 8, 'sofa': 1});
      await correr(t, 1.6);
      expect(montanhaDaTela(t).motor.cena.para, {'leo': 10, 'fran': 8, 'sofa': 1});
      await correr(t, 11.5);
      expect(find.byType(EscaladaTela), findsNothing);
      expect(c.subida, isNull);
      await correr(t, 20);
      expect(find.byType(EscaladaTela), findsNothing);
      await fechar(t);
    });

    testWidgets('TV: quem está usando o controle não é interrompido', (t) async {
      final (c, api, _) = await preparar(quem: 'tv', tv: true);
      await montar(t, c, tv: true);
      await tecla(t, LogicalKeyboardKey.arrowDown);
      api.escalada = escaladaFalsa();
      api.estado = estadoDemo(CasoDemo.leo, false);
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(seconds: 5));
        await tecla(t, LogicalKeyboardKey.arrowRight);
      }
      expect(find.byType(QuemTela), findsOneWidget);
      expect(find.byType(EscaladaTela), findsNothing);
      await fechar(t);
    });

    testWidgets('TV: a opção desligada não abre a Escalada', (t) async {
      final (c, api, _) = await preparar(quem: 'tv', tv: true, salvo: {'escalada_sozinha': false});
      await montar(t, c, tv: true);
      api.escalada = escaladaFalsa();
      api.estado = estadoDemo(CasoDemo.leo, false);
      await correr(t, 24);
      expect(find.byType(EscaladaTela), findsNothing);
      await fechar(t);
    });

    testWidgets('ao vivo: chega um treino com a tela aberta e só ele aparece', (t) async {
      final (c, api, _) = await preparar(quem: 'tv', tv: true);
      await montar(t, c, tv: true);
      await tecla(t, LogicalKeyboardKey.arrowLeft);
      api.escalada = escaladaFalsa();
      api.estado = estadoDemo(CasoDemo.leo, false);
      await correr(t, 15);
      final motor = montanhaDaTela(t).motor;
      expect((motor.cena.de['leo'], motor.cena.para['leo'], motor.cena.foco), (9, 10, 'leo'));
      await correr(t, 4);
      expect((motor.cena.dura, motor.cena.para['leo']), (double.infinity, 10));
      await fechar(t);
    });

    testWidgets('virada de mês: a festa do vencedor toca uma vez só', (t) async {
      final (_, fran) = escaladaDemo('fran');
      final (c, api, _) = await preparar(salvo: {'esc_2027-02': jsonEncode({...fran.json, 'mes': '2027-02'})});
      final j = jsonDecode(jsonEncode(api.estado.json)) as Map<String, dynamic>;
      j['titulos']['meses'] = [{'mes': '2027-02', 'vencedor': 'fran', 'leo': 14, 'fran': 16, 'sofa': 7}];
      api.estado = Estado(j);
      await montar(t, c);
      Future<void> abrirTela() async {
        await t.ensureVisible(find.text('Escalada'));
        await t.tap(find.text('Escalada'));
        await correr(t, 1);
      }

      await abrirTela();
      expect(montanhaDaTela(t).motor.cena.vitoria, 'fran');
      await correr(t, 12);
      expect(posicoes(t), {'leo': 9, 'fran': 8, 'sofa': 1});
      expect(montanhaDaTela(t).motor.cena.vitoria, isNull);
      await t.binding.handlePopRoute();
      await correr(t, 1);
      await abrirTela();
      expect(montanhaDaTela(t).motor.cena.vitoria, isNull);
      await t.binding.handlePopRoute();
      await correr(t, 1);
      await t.ensureVisible(find.text('Títulos'));
      await t.tap(find.text('Títulos'));
      await correr(t, 1);
      expect(find.text('Fevereiro 2027'), findsOneWidget);
      await foto(t, 'cel_titulos');
      await fechar(t);
    });

    testWidgets('celular: em pé mostra degraus e o prêmio do topo; deitado ocupa a tela', (t) async {
      final (c, _, _) = await preparar();
      await montar(t, c);
      await foto(t, 'cel_inicio_escalada');
      await t.tap(find.text('Escalada'));
      await correr(t, 1);
      expect(find.text('Café na cama'), findsNothing); // mesmo se vier um dado antigo
      expect(find.textContaining('Acampamento'), findsNothing);
      expect(find.text('Topo'), findsOneWidget);
      await foto(t, 'cel_escalada');
      // A montanha preenche o que sobra da tela, e tudo cabe sem rolar.
      final cena = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PintorEscalada);
      expect(t.getSize(cena).height, greaterThan(t.getSize(cena).width));
      expect(t.getRect(find.textContaining('Deite o celular')).bottom, inInclusiveRange(800, 844));
      final pintor = t.widget<CustomPaint>(cena).painter as PintorEscalada;
      for (final (nome, noite) in [('dia', .3), ('noite', 1.0)]) {
        for (final foco in ['grupo', 'topo']) {
          pintor.motor.posicao([Cena(dura: 9, de: const {'leo': 1, 'fran': 0, 'sofa': 5}, para: const {'leo': 1, 'fran': 0, 'sofa': 5}, foco: foco, zoom: foco == 'topo' ? 1 : 2.3, manchete: 'O sofá está na frente dos dois!', cor: CorManchete.vermelha, dia: 'Sem. 5 · qui', ceu: noite)], estrelas: const {'leo': 1});
          await correr(t, .5);
          await foto(t, 'cel_escalada_${nome}_$foco');
        }
      }
      // Celular pequeno: a cena não some, e a lista rola.
      t.view.physicalSize = const Size(640, 1136);
      await correr(t, .5);
      expect(t.takeException(), isNull);
      expect(t.getSize(cena).height, greaterThanOrEqualTo(180));
      await foto(t, 'cel_escalada_pequeno');
      t.view.physicalSize = const Size(780, 1688);
      await correr(t, .5);
      await t.tap(find.text('Ver o filme do mês'));
      await correr(t, 1);
      expect(find.text('Pausar o filme'), findsOneWidget);
      t.view.physicalSize = const Size(1688, 780);
      await correr(t, 1);
      expect(find.text('Topo'), findsNothing);
      expect(t.getSize(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PintorEscalada)).height, 390);
      await foto(t, 'cel_escalada_deitado');
      await fechar(t);
    });

    test('sem internet abre com os últimos dados salvos', () async {
      final (c, api, _) = await preparar();
      await c.atualizar();
      api.online = false;
      final c2 = Controle(api: Api(cliente: api.cliente, endereco: 'https://api'), prefs: await SharedPreferences.getInstance(), nativo: NativoFalso(), relogio: () => DateTime.fromMillisecondsSinceEpoch(api.agora));
      await c2.iniciar();
      expect(c2.escalada()!.degraus['leo'], 9);
    });

    testWidgets('quadros da demonstração para conferir no olho', (t) async {
      await t.runAsync(() async {
        await Cenario.unico.preparar();
        final g = ui.PictureRecorder();
        final tela = Canvas(g);
        var n = 0;
        void quadro(MotorEscalada m) {
          tela.save();
          tela.translate(970.0 * (n % 3), 550.0 * (n ~/ 3));
          PintorEscalada(m, Cenario.unico).paint(tela, const Size(960, 540));
          tela.restore();
          n++;
        }

        MotorEscalada ate(List<Cena> cenas, bool Function(Cena) qual, double depois, Escalada e) {
          final m = MotorEscalada(acaso: Sorteio(7).call)..filme(cenas);
          for (var i = 0; i < 9000 && !qual(m.cena); i++) {
            m.passo(.04);
          }
          for (var i = 0; i < depois * 25; i++) {
            m.passo(.04);
          }
          return m;
        }

        for (final caso in ['tres', 'leo', 'flavio', 'sofa']) {
          final (_, e) = escaladaDemo(caso);
          quadro(ate(filmeDoMes(e), (c) => c.fogos, 5, e));
        }
        final (antes, v) = escaladaDemo('virada');
        quadro(ate(novidades(antes, v), (c) => c.fala != null, 1.2, v));
        // Os três e o Sofá no mesmo degrau, na montanha e no topo.
        quadro(MotorEscalada()..posicao([aoVivo(Escalada({...v.json, 'degraus': const {'leo': 7, 'fran': 7, 'flavio': 7, 'sofa': 7}}))], estrelas: const {}));
        // Os velhinhos, parados e andando.
        quadro(MotorEscalada()..posicao([Cena(dura: 9, de: const {'leo': 5, 'fran': 6, 'flavio': 7, 'sofa': 8}, para: const {'leo': 5, 'fran': 6, 'flavio': 7, 'sofa': 8}, manchete: 'O sofá está na frente dos três!', cor: CorManchete.vermelha, dia: 'Sem. 2 · qui', ceu: .4, zoom: 3, velhos: const {'leo', 'fran', 'flavio'})], estrelas: const {}));
        final (_, x) = escaladaDemo('exemplo');
        quadro(ate([Cena(dura: 2, de: const {'leo': 9, 'fran': 10, 'flavio': 8, 'sofa': 8}, para: const {'leo': 10, 'fran': 11, 'flavio': 9, 'sofa': 8}, manchete: 'Treino feito!', cor: CorManchete.verde, dia: 'Sem. 3 · qui', ceu: .6, zoom: 3, velhos: const {'leo', 'fran', 'flavio'})], (_) => true, 1, x));
        // Mês que fecha sem ninguém no topo: bandeira ao lado de quem estava mais alto.
        final j = {...v.json, 'vencedor': 'leo+flavio', 'venceu_em': '2027-01-31'};
        quadro(ate(vitoria(Escalada(j)), (c) => c.fogos, 5, v));
        await salvar(await g.endRecording().toImage(2900, 1640), 'escalada_casos');
      });
    });

    testWidgets('demonstração da vitória pela TV, sem usar a API', (t) async {
      final (c, api, _) = await preparar(quem: null, tv: true);
      await montar(t, c, tv: true);
      await t.tap(find.text('Ver demonstração'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Vitória dos três'));
      await t.pumpAndSettle();
      await t.tap(find.text('Vitória dos três'));
      await correr(t, 9);
      expect(montanhaDaTela(t).motor.cena.vitoria, 'leo+fran+flavio');
      await foto(t, 'tv_vitoria');
      expect(api.pedidos, isEmpty);
      await fechar(t);
    });
  });
}
