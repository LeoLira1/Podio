import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Os testes usam a fonte de verdade, para medir e comparar as telas.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fonte = FontLoader('OpenSans');
  for (final f in ['400Regular', '500Medium', '700Bold']) {
    fonte.addFont(
      File('assets/fonts/OpenSans_$f.ttf').readAsBytes().then((b) => ByteData.sublistView(b)),
    );
  }
  await fonte.load();
  await testMain();
}
