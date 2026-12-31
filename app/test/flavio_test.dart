import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podio/controle.dart';
import 'package:podio/demo.dart';
import 'package:podio/modelo.dart';
import 'package:podio/podio/calendario.dart';
import 'package:podio/podio/escalada.dart';
import 'package:podio/podio/montanha.dart';
import 'package:podio/podio/pintor.dart';
import 'package:podio/telas/entrar.dart';
import 'package:podio/telas/escalada.dart';
import 'package:podio/telas/inicio.dart';

import 'layout_test.dart' show salvar;
import 'telas_test.dart' show ApiFalsa, NativoFalso, correr, escaladaFalsa, fechar, foto, montanhaDaTela, montar, pintorDaTela, posicoes, preparar, tecla;

/// A Escalada de [antes] já vista neste celular.
Map<String, Object> visto(Map<String, dynamic> antes) => {'esc_vista': jsonEncode(antes)};

/// A mesma montanha com o Flávio, que treinou todo dia útil.
Map<String, dynamic> comFlavio(Map<String, dynamic> j) {
  final r = jsonDecode(jsonEncode(j)) as Map<String, dynamic>;
  var n = 0;
  for (final (i, d) in (r['dias'] as List).indexed) {
    final fds = DateTime.parse(d['data'] as String).weekday > 5;
    d['flavio'] = fds ? 'folga' : i > 12 ? 'futuro' : 'treino';
    d['degraus']['flavio'] = d['flavio'] == 'treino' ? ++n : n;
  }
  r['degraus']['flavio'] = n;
  r['estrelas']['flavio'] = 0;
  return r..['pessoas'] = pessoas;
}

/// A API passa a responder com esta montanha; o pódio muda junto.
void mudou(ApiFalsa api, Map<String, dynamic> escalada) {
  api
    ..escalada = escalada
    ..estado = Estado({...api.estado.json, 'mudou': jsonEncode(escalada).hashCode});
}

final escalada = find.byType(EscaladaTela);

Future<void> marcarTreino(WidgetTester t) async {
  await t.tap(find.text('Fui na academia hoje'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(Cenario.unico.preparar);

  group('Flávio', () {
    test('uma lista só: artigo, nomes e quem joga', () {
      expect(pessoas, ['leo', 'fran', 'flavio']);
      expect((nomes['flavio'], artigo('flavio'), juntar(pessoas)), ('Flávio', 'o', 'Leo, Fran e Flávio'));
      expect(estadoDemo(CasoDemo.leo, false).jogam, ['leo', 'fran']);
      expect(estadoDemo().jogam, pessoas);
      expect(estadoDemo().podio, hasLength(4));
    });

    testWidgets('celular: aparece para entrar e, antes do primeiro login, não no pódio', (t) async {
      final (c, api, _) = await preparar(quem: null);
      await montar(t, c);
      expect([for (final p in pessoas) find.text(nomes[p]!).evaluate().length], [1, 1, 1]);
      await foto(t, 'cel_quem');
      await t.tap(find.text('Flávio'));
      await t.pumpAndSettle();
      expect(find.byType(PinTela), findsOneWidget);
      api.estado = estadoDemoAntes();
      for (final n in '123456'.split('')) {
        await t.tap(find.text(n));
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(find.text('Oi, Flávio!'), findsOneWidget);
      expect(find.text('Desafiar'), findsNothing);
      await foto(t, 'cel_inicio_flavio');
      await t.tap(find.text('Ver pódio'));
      await correr(t, 1);
      expect(pintorDaTela(t).estado.podio, hasLength(4));
      await fechar(t);
    });

    testWidgets('TV: só entra em "Quem é você?" depois do primeiro login', (t) async {
      final (c, api, _) = await preparar(quem: 'tv', tv: true);
      await montar(t, c, tv: true);
      expect(pintorDaTela(t).estado.podio, hasLength(3));
      await tecla(t, LogicalKeyboardKey.select);
      expect(find.byType(QuemTela), findsOneWidget);
      expect(find.text('Flávio'), findsNothing);
      api.estado = estadoDemoAntes();
      await c.atualizar();
      await t.pump();
      expect(find.text('Flávio'), findsOneWidget);
      await foto(t, 'tv_quem_tres');
      await tecla(t, LogicalKeyboardKey.arrowRight, 2);
      await tecla(t, LogicalKeyboardKey.select);
      expect(find.text('Oi, Flávio!'), findsOneWidget);
      await tecla(t, LogicalKeyboardKey.select);
      expect(api.dias, {'flavio 2027-03-13': 'treino'});
      await fechar(t);
    });

    testWidgets('feriado: treino é bônus, sem Preguiça, e vale sem internet', (t) async {
      final (c, api, _) = await preparar();
      api.agora = DateTime.utc(2027, 4, 21, 15).millisecondsSinceEpoch; // quarta-feira
      api.estado = Estado({...api.estado.json, 'feriados': {'2027-04-21': 'Tiradentes'}});
      await c.atualizar();
      api.online = false;
      await montar(t, c);
      expect(find.text('Preguiça'), findsNothing);
      await marcarTreino(t);
      expect(find.textContaining('Treino bônus'), findsOneWidget);
      await fechar(t);
    });

    testWidgets('pódio de 4 lugares para conferir no olho', (t) async {
      await t.runAsync(() async {
        Estado caso(List<(String, int, int, int)> l, {String? botao}) {
          final j = jsonDecode(jsonEncode(estadoDemo().json)) as Map<String, dynamic>;
          j['podio'] = [for (final (i, (id, col, pts, f)) in l.indexed) {'id': id, 'nome': nomes[id], 'posicao': i + 1, 'colocacao': col, 'pontos': pts, 'faltas': f}];
          if (botao != null) j['botao']['texto'] = botao;
          return Estado(j);
        }

        final casos = [
          // De 0 a 5 faltas em cada lugar.
          for (var i = 0; i < 4; i++)
            for (final f in [0, 1, 2, 3, 4, 5])
              if (f % 2 == i % 2)
                caso([for (final (n, id) in (i == 3 ? ['leo', 'fran', 'sofa', 'flavio'] : ['flavio', 'leo', 'fran', 'sofa']).indexed) (id, n + 1, 60 - 10 * n, id == 'sofa' ? 0 : n == i ? f : 5 - f)]),
          caso([('leo', 1, 50, 5), ('fran', 1, 50, 5), ('flavio', 1, 50, 5), ('sofa', 4, 0, 0)], botao: 'Leo, Fran e Flávio, o Sofá está a 50 pontos de vocês!'),
          caso([('sofa', 1, 150, 0), ('leo', 2, 0, 5), ('fran', 2, 0, 5), ('flavio', 2, 0, 5)], botao: 'Leo, Fran e Flávio, faltam 150 pontos para alcançar o Sofá!'),
          caso([('leo', 1, 50, 2), ('flavio', 1, 50, 2), ('sofa', 3, 20, 0), ('fran', 4, 10, 4)]),
          caso([('fran', 1, 50, 0), ('sofa', 2, 30, 0), ('leo', 3, 20, 3), ('flavio', 3, 20, 3)]),
        ];
        for (final (nome, base, colunas) in [('cel', medidasCelular, 8), ('tv', medidasTv, 4)]) {
          final m = medidasPara(base, casos.first), passo = m.tamanho + const Offset(10, 10);
          final g = ui.PictureRecorder();
          final tela = Canvas(g)..drawColor(const Color(0xFF14161C), BlendMode.src);
          for (final (i, e) in casos.indexed) {
            tela.save();
            tela.translate(passo.width * (i % colunas), passo.height * (i ~/ colunas));
            tela.clipRect(Offset.zero & m.tamanho);
            PintorPodio(e, medidas: base).paint(tela, m.tamanho);
            tela.restore();
          }
          await salvar(await g.endRecording().toImage((passo.width * colunas).round(), (passo.height * (casos.length / colunas).ceil()).round()), 'quatro_$nome');
        }
      });
    });

    testWidgets('celular pequeno: mês de 6 semanas cabe sem rolar e o feriado mostra o nome', (t) async {
      final (c, api, _) = await preparar();
      api
        ..estado = Estado({...estadoDemoAntes().json, 'feriados': {'2027-03-08': 'Dia de teste'}})
        ..agora = DateTime.utc(2027, 5, 31, 15).millisecondsSinceEpoch;
      await c.atualizar();
      await montar(t, c);
      t.view.physicalSize = const Size(720, 1280);
      await t.pump();
      c.entrarDemo();
      await t.pump();
      await t.ensureVisible(find.text('Calendário'));
      await t.tap(find.text('Calendário'));
      await correr(t, 1);
      final desenho = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PintorCalendario);
      expect(t.getBottomLeft(desenho).dy, lessThanOrEqualTo(640));
      expect(find.byType(Scrollable).evaluate().where((e) => (e.widget as Scrollable).axis == Axis.vertical && ModalRoute.of(e)!.isCurrent), isEmpty);
      await foto(t, 'cel_calendario_tres');
      final m = MedidasCalendario(mesDemo, quantos: 3), escala = t.getSize(desenho).width / MedidasCalendario.largura;
      await t.tapAt(t.getTopLeft(desenho) + m.dia(1).center * escala);
      await correr(t, 1);
      expect(find.text('Ano-Novo'), findsOneWidget);
      expect(find.text('Flávio: Descanso'), findsOneWidget);
      await foto(t, 'cel_quadro_feriado');
      await fechar(t);
    });

    testWidgets('pódio: tocar no dia de feriado mostra o nome', (t) async {
      final (c, api, _) = await preparar();
      api.estado = Estado({...estadoDemoAntes().json, 'feriados': {for (final (d as Map) in estadoDemoAntes().json['ultimos']['leo'] as List) d['data'] as String: 'Tiradentes'}});
      await c.atualizar();
      await montar(t, c);
      await t.tap(find.text('Ver pódio'));
      await correr(t, 5);
      final desenho = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PintorPodio);
      await t.tapAt(t.getTopLeft(desenho) + Offset(t.getSize(desenho).width * .33, t.getSize(desenho).height * .59));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('Tiradentes'), findsOneWidget);
      await foto(t, 'cel_podio_feriado');
      await fechar(t);
    });

    testWidgets('o pódio na tela usa as medidas do aparelho, com 3 e com 4 lugares', (t) async {
      for (final tv in [false, true]) {
        for (final flavio in [false, true]) {
          final (c, api, _) = await preparar(quem: tv ? 'tv' : 'leo', tv: tv);
          api.estado = estadoDemo(CasoDemo.leo, flavio);
          await c.atualizar();
          await montar(t, c, tv: tv);
          if (!tv) await t.tap(find.text('Ver pódio'));
          await correr(t, 1);
          final p = pintorDaTela(t), base = tv ? medidasTv : medidasCelular;
          expect(p.medidas, same(medidasPara(base, p.estado)), reason: 'tv $tv, flavio $flavio');
          expect((p.medidas.lugares, p.medidas.tamanho.width), (flavio ? 4 : 3, base.tamanho.width));
          await foto(t, '${tv ? 'tv' : 'cel'}_podio_${flavio ? 4 : 3}');
          await fechar(t);
        }
      }
    });

    test('calendário com três marcas cabe na TV e muda de tamanho no celular', () {
      final (dois, tres) = (MedidasCalendario('2027-01'), MedidasCalendario('2027-01', quantos: 3));
      expect(tres.tamanho.height, greaterThan(dois.tamanho.height));
      expect(calendarioDemo().jogam, pessoas);
      expect(calendarioDemo().dias.first['feriado'], 'Ano-Novo');
      expect(calendarioDemo(false).jogam, ['leo', 'fran']);
    });
  });

  group('Escalada no celular', () {
    /// Marca, e a API passa a responder com o treino de [data] já na montanha.
    Future<(Controle, ApiFalsa)> pronto(WidgetTester t, {Map<String, Object> salvo = const {}}) async {
      final (c, api, _) = await preparar(salvo: salvo);
      await c.atualizar();
      await montar(t, c);
      return (c, api);
    }

    /// Sexta, dia 12: o treino de hoje sobe um degrau.
    void sexta(ApiFalsa api) => api.agora = DateTime.utc(2027, 3, 12, 15).millisecondsSinceEpoch;

    testWidgets('depois de marcar abre com a subida, volta ao pódio e não repete', (t) async {
      final (c, api) = await pronto(t);
      sexta(api);
      await c.atualizar();
      expect(escalada, findsNothing); // primeiro uso
      mudou(api, {...escaladaFalsa(), 'hoje': '2027-03-12'});
      await marcarTreino(t);
      expect(escalada, findsNothing);
      expect(find.textContaining('Desfazer'), findsOneWidget);
      await correr(t, 6);
      expect(escalada, findsOneWidget);
      await correr(t, 1);
      expect((montanhaDaTela(t).motor.cena.de['leo'], montanhaDaTela(t).motor.cena.para['leo']), (9, 10));
      await foto(t, 'cel_escalada_marcou');
      await correr(t, 14);
      expect(escalada, findsNothing);
      expect(find.byType(PodioCelular), findsOneWidget);
      // Fecha e abre o app: já foi visto.
      await c.acordar();
      expect(c.novidade, isNull);
      await fechar(t);
    });

    testWidgets('Seguir abre na hora e Voltar sai na hora para o pódio', (t) async {
      final (c, api) = await pronto(t);
      sexta(api);
      await c.atualizar();
      mudou(api, {...escaladaFalsa(), 'hoje': '2027-03-12'});
      await marcarTreino(t);
      await t.tap(find.text('Seguir'));
      await correr(t, 1);
      expect(escalada, findsOneWidget);
      await t.binding.handlePopRoute();
      await correr(t, .6);
      expect(escalada, findsNothing);
      expect(find.byType(PodioCelular), findsOneWidget);
      await fechar(t);
    });

    testWidgets('tocar na montanha ou no filme cancela a volta automática', (t) async {
      final (c, api) = await pronto(t);
      sexta(api);
      await c.atualizar();
      mudou(api, {...escaladaFalsa(), 'hoje': '2027-03-12'});
      await marcarTreino(t);
      await t.tap(find.text('Seguir'));
      await correr(t, 1);
      await t.tap(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PintorEscalada));
      await correr(t, 20);
      expect(escalada, findsOneWidget);
      await fechar(t);
    });

    testWidgets('estrela no fim de semana também abre', (t) async {
      final (_, api) = await pronto(t);
      final j = escaladaFalsa(sexta: false);
      (j['dias'] as List)[12]['leo'] = 'bonus';
      j['estrelas'] = {'leo': 1, 'fran': 0};
      mudou(api, j);
      await marcarTreino(t);
      await t.tap(find.text('Seguir'));
      await correr(t, 2.5);
      expect(escalada, findsOneWidget);
      expect(montanhaDaTela(t).motor.cena.estrelas, ['leo']);
      await fechar(t);
    });

    testWidgets('sem internet, desfeito, doente ou desligado: vai ao pódio, sem Escalada', (t) async {
      final (c, api) = await pronto(t);
      sexta(api);
      await c.atualizar();
      api.online = false;
      await marcarTreino(t);
      expect(find.text('Seguir'), findsOneWidget);
      await correr(t, 8);
      expect((escalada.evaluate().length, find.byType(PodioCelular).evaluate().length), (0, 1));
      await t.binding.handlePopRoute();
      await correr(t, 1);
      await c.desfazer('leo', '2027-03-12');
      api.online = true;
      await c.atualizar();
      await marcarTreino(t);
      await t.tap(find.textContaining('Desfazer'));
      await correr(t, 8);
      expect((escalada.evaluate().length, api.dias.length), (0, 0));
      await c.escolherEscaladaSozinha(false);
      mudou(api, {...escaladaFalsa(), 'hoje': '2027-03-12'});
      await marcarTreino(t);
      await correr(t, 8);
      expect((escalada.evaluate().length, find.byType(PodioCelular).evaluate().length), (0, 1));
      await fechar(t);
    });

    testWidgets('abrir o app com novidade mostra uma vez e volta ao início', (t) async {
      final (c, api, _) = await preparar(salvo: visto(escaladaFalsa(sexta: false)));
      mudou(api, escaladaFalsa());
      await montar(t, c);
      await correr(t, 1);
      expect(escalada, findsOneWidget);
      expect(posicoes(t)['leo'], 9);
      await correr(t, 1);
      expect(posicoes(t)['leo'], 10);
      await correr(t, 14);
      expect(escalada, findsNothing);
      expect(find.text('Fui na academia hoje'), findsOneWidget);
      await c.acordar();
      await correr(t, 2);
      expect(escalada, findsNothing);
      await fechar(t);
    });

    testWidgets('pular com Voltar conta como visto, mesmo depois de fechar o app', (t) async {
      final (c, api, _) = await preparar(salvo: visto(escaladaFalsa(sexta: false)));
      mudou(api, escaladaFalsa());
      await montar(t, c);
      await correr(t, .8);
      expect(escalada, findsOneWidget);
      await t.binding.handlePopRoute();
      await correr(t, .6);
      expect(escalada, findsNothing);
      final outro = Controle(api: c.api, prefs: c.prefs, nativo: NativoFalso(), relogio: () => DateTime.fromMillisecondsSinceEpoch(api.agora));
      await outro.iniciar();
      await outro.acordar();
      expect(outro.novidade, isNull);
      outro.dormir();
      await fechar(t);
    });

    testWidgets('sem novidade, primeiro uso, sem internet, corrigido ou desligado: não abre', (t) async {
      final antes = escaladaFalsa(sexta: false);
      for (final (nome, salvo, agora, online) in [
        ('igual', visto(antes), antes, true), ('primeiro uso', <String, Object>{}, escaladaFalsa(), true),
        ('sem internet', visto(antes), escaladaFalsa(), false), ('desfeito', visto(escaladaFalsa()), antes, true),
        ('desligado', {...visto(antes), 'escalada_sozinha': false}, escaladaFalsa(), true),
      ]) {
        final (c, api, _) = await preparar(salvo: salvo);
        api
          ..escalada = agora
          ..online = online;
        await montar(t, c);
        await correr(t, 2);
        expect(escalada, findsNothing, reason: nome);
        await fechar(t);
      }
    });

    testWidgets('com outra tela aberta não interrompe', (t) async {
      final (c, api) = await pronto(t);
      await t.tap(find.text('Ver pódio'));
      await correr(t, 1);
      mudou(api, escaladaFalsa());
      await c.acordar();
      await correr(t, 2);
      expect(escalada, findsNothing);
      await fechar(t);
    });

    testWidgets('muitas novidades viram uma sequência de até 15 segundos', (t) async {
      final vazio = Escalada(comFlavio(escaladaFalsa())).partindoDe(null);
      final (c, api, _) = await preparar(salvo: visto(vazio.json));
      api
        ..escalada = comFlavio(escaladaFalsa())
        ..estado = estadoDemoAntes();
      await montar(t, c);
      await correr(t, 1);
      expect(escalada, findsOneWidget);
      expect(montanhaDaTela(t).motor.duracao, lessThanOrEqualTo(15));
      await correr(t, 4);
      await foto(t, 'cel_escalada_novidades');
      await correr(t, 13);
      expect(escalada, findsNothing);
      await fechar(t);
    });

    testWidgets('virada de mês: a festa uma vez e a montanha do zero', (t) async {
      final (_, fran) = escaladaDemo('fran');
      final fevereiro = {...fran.json, 'mes': '2027-02'};
      final aberto = {...fevereiro, 'vencedor': null, 'venceu_em': null};
      final (c, api, _) = await preparar(salvo: {...visto(aberto), 'esc_2027-02': jsonEncode(fevereiro)});
      final j = jsonDecode(jsonEncode(api.estado.json)) as Map<String, dynamic>;
      j['titulos']['meses'] = [{'mes': '2027-02', 'vencedor': 'fran', 'leo': 14, 'fran': 16, 'sofa': 7}];
      api.estado = Estado(j);
      await montar(t, c);
      await correr(t, 1);
      expect(escalada, findsOneWidget);
      expect(montanhaDaTela(t).motor.cena.vitoria, 'fran');
      await correr(t, 18);
      expect(escalada, findsNothing);
      await c.acordar();
      expect(c.novidade, isNull);
      await fechar(t);
    });
  });
}
