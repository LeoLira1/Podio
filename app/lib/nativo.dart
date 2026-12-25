import 'package:flutter/services.dart';

/// Ponte com o Android (MainActivity.kt): saber se é TV, tocar o som da falta e
/// enviar marcações pendentes mesmo com o app fechado.
class Nativo {
  const Nativo();

  static const _canal = MethodChannel('podio');

  Future<T?> _chamar<T>(String metodo) async {
    try {
      return await _canal.invokeMethod<T>(metodo);
    } on Exception {
      return null;
    }
  }

  Future<bool> ehTv() async => await _chamar<bool>('ehTv') ?? false;
  Future<void> tocarFalta() => _chamar<void>('tocarFalta');
  Future<void> agendarEnvio() => _chamar<void>('agendarEnvio');

  /// Marcações que o Android já enviou enquanto o app estava fechado.
  Future<List<String>> jaEnviadas() async =>
      (await _chamar<List<Object?>>('jaEnviadas'))?.cast<String>() ?? [];
}
