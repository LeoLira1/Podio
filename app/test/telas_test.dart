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
import 'package:podio/telas/desafio.dart';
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
  Estado estado = estadoDemoAntes();
  final dias = <String, String?>{};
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
    return json(200, {...extra, 'agora': agora, 'estado': estado.json});
  });
}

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
    expect(find.text('Treino marcado! 💪'), findsOneWidget);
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
    expect(pintorDaTela(t).estado.podio.map((p) => p.id), ['fran', 'sofa', 'leo']);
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
    await tecla(t, LogicalKeyboardKey.select); // botão amarelo
    expect(find.byType(DesafioTela), findsOneWidget);
    await foto(t, 'tv_desafio');
    await fechar(t);
  });

  testWidgets('TV: rodapé e correção alcançáveis pelas setas', (t) async {
    final (c, _, _) = await preparar(quem: 'tv', tv: true);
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
    expect(find.text('Lista de prendas'), findsOneWidget);
    await foto(t, 'tv_config');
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
    api.estado = estadoDemo();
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

  testWidgets('estados do pódio para conferir no olho', (t) async {
    Estado variar(void Function(Map<String, dynamic>) f) {
      final j = jsonDecode(jsonEncode(estadoDemo().json)) as Map<String, dynamic>;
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
}
