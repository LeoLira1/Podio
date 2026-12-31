import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Endereço público da API, preenchido na compilação. Não é segredo.
const enderecoApi = String.fromEnvironment('API_URL');

/// A API respondeu, mas não aceitou o pedido.
class Recusado implements Exception {
  Recusado(this.status, this.mensagem, {this.sair = false});

  final int status;
  final String mensagem;
  final bool sair;
}

/// Não deu para falar com a API (sem internet ou serviço fora do ar).
class SemInternet implements Exception {}

class Api {
  Api({http.Client? cliente, this.endereco = enderecoApi})
    : _http = cliente ?? http.Client();

  final http.Client _http;
  final String endereco;
  String? chave;

  Future<Map<String, dynamic>> pedir(String metodo, String rota, [Object? corpo]) async {
    final http.Response r;
    try {
      final p = http.Request(metodo, Uri.parse('$endereco$rota'));
      // Sem este aviso, a API responde no formato antigo, com 3 lugares.
      p.headers['x-podio-versao'] = '2';
      if (chave != null) p.headers['authorization'] = 'Bearer $chave';
      if (corpo != null) {
        p.headers['content-type'] = 'application/json';
        p.body = jsonEncode(corpo);
      }
      r = await http.Response.fromStream(
        await _http.send(p),
      ).timeout(const Duration(seconds: 12));
    } on Exception {
      throw SemInternet();
    } on ArgumentError {
      throw SemInternet();
    }
    final Map<String, dynamic> j;
    try {
      j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } on Object {
      // Página de login do Wi-Fi ou erro da Cloudflare: tentar de novo depois.
      throw SemInternet();
    }
    if (r.statusCode >= 500) throw SemInternet();
    if (r.statusCode != 200) {
      throw Recusado(r.statusCode, j['erro'] as String? ?? 'Não deu certo.', sair: j['sair'] == true);
    }
    return j;
  }
}
