import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podio/demo.dart';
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
  testWidgets('versão da TV ocupa 1920 x 1080', (tester) async {
    await tester.runAsync(() async {
      final i = await pintar(PintorPodio(estadoDemo(), medidas: medidasTv), 2);
      expect((i.width, i.height), (1920, 1080));
      await salvar(i, 'tv');
    });
  });

  testWidgets('demonstração igual ao HTML aprovado', (tester) async {
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(await File('../docs/layout.png').readAsBytes());
      final html = (await codec.getNextFrame()).image;
      final app = await pintar(PintorPodio(estadoDemo()), 3, altura: html.height);
      await Directory('build/telas').create(recursive: true);
      await File('build/telas/podio_demo.png')
          .writeAsBytes((await app.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      expect(app.width, html.width);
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
      final img = (await (await desc.instantiateCodec()).getNextFrame()).image;
      await File('build/telas/diferenca.png')
          .writeAsBytes((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      final parte = diferentes / (a.length / 4);
      // ignore: avoid_print
      print('Pixels diferentes do HTML: ${(parte * 100).toStringAsFixed(3)}%');
      expect(parte, lessThan(0.015));
    });
  });
}
