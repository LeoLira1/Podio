import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podio/demo.dart';
import 'package:podio/podio/calendario.dart';
import 'package:podio/podio/cenas.dart';
import 'package:podio/podio/desenhos.dart';
import 'package:podio/podio/escalada.dart';
import 'package:podio/podio/montanha.dart';
import 'package:podio/podio/pintor.dart';

/// Compara o pódio em modo demonstração com a imagem do HTML aprovado
/// (docs/layout.png, gerada por docs/gerar_imagens.js no Chromium, em 3x).
Future<Uint8List> _pixels(ui.Image i) async =>
    (await i.toByteData())!.buffer.asUint8List();

Future<ui.Image> pintar(PintorPodio pintor, double escala, {int? altura}) {
  final g = ui.PictureRecorder();
  final Size(width: w, height: h) = pintor.medidas.tamanho * escala;
  final c = Canvas(g)..drawColor(const Color(0xFF14161C), BlendMode.src);
  pintor.paint(c, Size(w, h));
  return g.endRecording().toImage(w.round(), altura ?? h.round());
}

Future<void> salvar(ui.Image i, String nome) async {
  await Directory('build/telas').create(recursive: true);
  await File('build/telas/$nome.png')
      .writeAsBytes((await i.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('versão da TV ocupa 1920 x 1080', (tester) async {
    await tester.runAsync(() async {
      final i = await pintar(PintorPodio(estadoDemo(), medidas: medidasTv), 2);
      expect((i.width, i.height), (1920, 1080));
      await salvar(i, 'tv');
    });
  });

  /// Parte dos pixels bem diferentes entre o desenho do app e a referência.
  Future<double> comparar(String referencia, String nome, void Function(Canvas, double) pintar) async {
    final codec = await ui.instantiateImageCodec(await File('../docs/$referencia.png').readAsBytes());
    final html = (await codec.getNextFrame()).image;
    final g = ui.PictureRecorder();
    pintar(Canvas(g)..drawColor(const Color(0xFF14161C), BlendMode.src), html.width.toDouble());
    final app = await g.endRecording().toImage(html.width, html.height);
    await salvar(app, nome);
    final a = await _pixels(app), b = await _pixels(html);
    var diferentes = 0;
    final mapa = Uint8List(a.length);
    for (var i = 0; i < a.length; i += 4) {
      final d = [0, 1, 2].map((k) => (a[i + k] - b[i + k]).abs()).reduce((x, y) => x > y ? x : y);
      if (d > 48) diferentes++;
      mapa[i] = d;
      mapa[i + 1] = mapa[i + 2] = b[i + 1] ~/ 4;
      mapa[i + 3] = 255;
    }
    final buf = await ui.ImmutableBuffer.fromUint8List(mapa);
    final desc = ui.ImageDescriptor.raw(buf, width: app.width, height: app.height, pixelFormat: ui.PixelFormat.rgba8888);
    await salvar((await (await desc.instantiateCodec()).getNextFrame()).image, 'diferenca_$nome');
    final parte = diferentes / (a.length / 4);
    // ignore: avoid_print
    print('$nome: ${(parte * 100).toStringAsFixed(3)}% dos pixels diferentes do HTML');
    return parte;
  }

  testWidgets('pódio, calendário e velhinhos iguais aos HTMLs aprovados', (tester) async {
    await tester.runAsync(() async {
      final podio = PintorPodio(estadoDemo());
      expect(await comparar('layout', 'podio_demo', (c, w) => podio.paint(c, podio.medidas.tamanho * (w / 360))), lessThan(0.015));
      final cal = PintorCalendario(mesDemo, calendarioDemo());
      expect(await comparar('calendario', 'calendario_demo', (c, w) => cal.paint(c, cal.medidas.tamanho * (w / 360))), lessThan(0.018)); // muito texto pequeno: só bordas de letra
      final tv = PintorCalendarioTv(mesDemo, calendarioDemo(), foco: 28);
      expect(await comparar('calendario_tv', 'calendario_tv_demo', (c, w) => tv.paint(c, MedidasCalendarioTv.tamanho * (w / 960))), lessThan(0.012));
      for (final (id, arquivo) in [('leo', 'leo_velhinho'), ('fran', 'fran_velhinha')]) {
        expect(await comparar(arquivo, arquivo, (c, w) {
          c.scale(w / 84);
          desenharPessoa(c, id, 3);
        }), lessThan(0.01));
      }
    });
  });

  // Se o desenho da montanha mudar: GERAR=1 flutter test test/layout_test.dart
  test('montanha que vai no APK é a mesma do desenho', () async {
    final desenho = await Cenario.unico.desenhar();
    if (Platform.environment['GERAR'] == '1') {
      await File(Cenario.arquivo).writeAsBytes((await desenho.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    }
    final codec = await ui.instantiateImageCodec(await File(Cenario.arquivo).readAsBytes());
    expect(await _pixels((await codec.getNextFrame()).image), await _pixels(desenho));
  });

  /// As mesmas cenas do modelo aprovado, com o mesmo sorteio.
  test('Escalada igual ao HTML aprovado', () async {
    final modelo = jsonDecode(await File('../docs/escalada_cenas.json').readAsString()) as Map<String, dynamic>;
    const nome = {'L': 'leo', 'F': 'fran', 'S': 'sofa', 'G': 'grupo', 'T': 'topo'};
    Map<String, T> por<T>(Object? m) => {for (final e in (m as Map).entries) nome[e.key]!: e.value as T};
    List<String> ids(Object? v) => [for (final k in v is List ? v : [?v]) nome[k]!];
    final cenas = [
      for (final b in (modelo['cenas'] as List).cast<Map<String, dynamic>>())
        Cena(
          dura: (b['d'] as num).toDouble(),
          de: por<num>(b['de']),
          para: por<num>(b['pa']),
          quando: {for (final e in por<List>(b['j']).entries) e.key: ((e.value[0] as num).toDouble(), (e.value[1] as num).toDouble())},
          poses: por<String>(b['est']),
          foco: nome[b['foco']]!,
          zoom: (b['z'] as num).toDouble(),
          manchete: b['msg'],
          cor: CorManchete.values['vrap'.indexOf(b['cor'])],
          dia: b['dia'],
          ceu: (b['t'] as num).toDouble(),
          abertura: b['intro'] == 1,
          corre: b['corre'] == 1,
          fogos: b['fogo'] == 1,
          faltou: ids(b['falta']),
          estrelas: ids(b['estrela']),
          premio: ids(b['premio']),
          fala: b['fala'] == null ? null : (nome[b['fala'][0]]!, b['fala'][1]),
          vitoria: b['vit'] == 1 ? 'fran' : null,
        ),
    ];
    await Cenario.unico.preparar();
    final motor = MotorEscalada(acaso: Sorteio(12345).call, maxParticulas: 560)..filme(cenas);
    final pintor = PintorEscalada(motor, Cenario.unico);
    var feitos = 0;
    for (final (i, n) in (modelo['passos'] as List).cast<int>().indexed) {
      for (; feitos < n; feitos++) {
        motor.passo(1 / 40);
      }
      expect(await comparar('escalada_${i + 1}', 'escalada_${i + 1}', (c, w) => pintor.paint(c, const Size(960, 540) * (w / 960))), lessThan(0.006));
    }
  });
}
