import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'demo.dart';
import 'modelo.dart';
import 'nativo.dart';

enum Situacao { enviado, guardado, jaMarcado, recusado }

class Resposta {
  const Resposta(this.situacao, {this.tipo, this.mensagem});

  final Situacao situacao;
  final String? tipo;
  final String? mensagem;
}

const intervaloAtualizacao = Duration(seconds: 15);
const limiteDesatualizado = Duration(hours: 1);

/// Guarda a sessão, o último estado recebido e a fila de marcações sem internet.
class Controle extends ChangeNotifier {
  Controle({required this.api, required this.prefs, this.nativo = const Nativo(), this.tv = false, DateTime Function()? relogio})
    : _relogio = relogio ?? DateTime.now;

  final Api api;
  final SharedPreferences prefs;
  final Nativo nativo;
  final bool tv;
  final DateTime Function() _relogio;

  String? quem;
  Estado? _estado;
  Estado? _demo;
  int _recebidoEm = 0;
  int _acerto = 0;
  List<Map<String, dynamic>> fila = [];
  Timer? _timer;
  bool _encerrado = false;

  /// Último estado que o pódio desenhou; a próxima animação parte dele.
  Estado? mostrado;

  bool get demo => _demo != null;
  bool get entrou => quem != null || demo;
  Estado? get estado => _demo ?? _estado;

  /// Hora certa, pelo relógio da API (o do celular pode estar errado).
  int get _agora => _relogio().millisecondsSinceEpoch + _acerto;

  /// Dia de São Paulo (UTC-3; o Brasil não usa horário de verão desde 2019).
  String get hoje => _dia(_agora);
  static String _dia(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
      .subtract(const Duration(hours: 3)).toIso8601String().substring(0, 10);

  /// Aviso para a manchete quando os dados salvos têm mais de 1 hora.
  String? get avisoDesatualizado {
    if (demo || _estado == null) return null;
    if (_relogio().millisecondsSinceEpoch - _recebidoEm <= limiteDesatualizado.inMilliseconds) return null;
    final d = DateTime.fromMillisecondsSinceEpoch(_recebidoEm + _acerto, isUtc: true).subtract(const Duration(hours: 3));
    String dois(int n) => '$n'.padLeft(2, '0');
    return 'Desatualizado desde ${dois(d.day)}/${dois(d.month)} às ${dois(d.hour)}:${dois(d.minute)}';
  }

  Future<void> iniciar() async {
    quem = prefs.getString('quem');
    api.chave = prefs.getString('chave');
    if (api.chave == null) quem = null;
    _recebidoEm = prefs.getInt('recebido_em') ?? 0;
    _acerto = prefs.getInt('acerto') ?? 0;
    _estado = _lerEstado('estado');
    mostrado = _lerEstado('mostrado');
    await _recarregarFila();
  }

  Estado? _lerEstado(String nome) {
    try {
      final t = prefs.getString(nome);
      if (t == null) return null;
      final e = Estado(jsonDecode(t) as Map<String, dynamic>);
      e.podio.length;
      return e;
    } on Object {
      return null; // formato de uma versão antiga
    }
  }

  /// Tira da fila o que o Android já enviou com o app fechado.
  Future<void> _recarregarFila() async {
    final enviadas = await nativo.jaEnviadas();
    try {
      fila = (jsonDecode(prefs.getString('fila') ?? '[]') as List).cast<Map<String, dynamic>>().toList();
    } on Object {
      fila = [];
    }
    if (enviadas.isEmpty) return;
    fila.removeWhere((m) => enviadas.contains(m['id']));
    await _salvarFila();
  }

  Future<void> _salvarFila() => prefs.setString('fila', jsonEncode(fila));

  // ------------------------------------------------------------ atualização

  /// Busca agora e depois a cada 15 segundos. Chamado ao abrir e ao voltar.
  Future<void> acordar() async {
    _timer?.cancel();
    _timer = Timer.periodic(intervaloAtualizacao, (_) => atualizar());
    if (quem != null) await _recarregarFila();
    await atualizar();
  }

  void dormir() => _timer?.cancel();

  @override
  void dispose() {
    _encerrado = true;
    _timer?.cancel();
    super.dispose();
  }

  void _avisar() {
    if (!_encerrado) notifyListeners();
  }

  Future<void>? _emAndamento;

  Future<void> atualizar() => _emAndamento ??= _atualizar().whenComplete(() => _emAndamento = null);

  Future<void> _atualizar() async {
    if (quem == null || demo) return;
    try {
      await _enviarFila();
      final antes = _pedidos;
      final r = await api.pedir('GET', '/estado');
      // Uma marcação feita durante a busca já trouxe dados mais novos.
      if (antes == _pedidos) _receber(r);
      await _atualizarCalendario();
    } on SemInternet {
      // Fica com os últimos dados salvos; a manchete avisa depois de 1 hora.
    } on Recusado catch (e) {
      if (e.sair) await _esquecer();
    }
    _avisar();
  }

  // ------------------------------------------------------------- calendário

  final _calendarios = <String, Calendario>{};
  final _falharam = <String>{};
  String? _mesAberto;

  /// Estado que valia na última busca do mês atual.
  String? _calendarioDe;

  String get mesAtual => demo ? mesDemo : hoje.substring(0, 7);
  String get primeiroMes {
    final p = demo ? mesDemo : prefs.getString('primeiro_mes') ?? mesAtual;
    return p.compareTo(mesAtual) < 0 ? p : mesAtual;
  }

  /// O mês recebido por último ou o que ficou salvo no aparelho.
  Calendario? calendario(String mes) {
    if (demo) return calendarioDemo();
    if (_calendarios[mes] case final c?) return c;
    try {
      final t = prefs.getString('mes_$mes');
      return t == null ? null : _calendarios[mes] = Calendario(jsonDecode(t) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  /// A última busca deste mês não funcionou.
  bool mesFalhou(String mes) => _falharam.contains(mes);

  /// Mês que está na tela: passa a ser atualizado junto com o pódio.
  Future<void> abrirMes(String? mes) async {
    _mesAberto = mes;
    if (mes == null || demo || quem == null) return;
    try {
      await _buscarMes(mes);
    } on SemInternet {
      // Fica com o que está salvo.
    } on Recusado catch (e) {
      if (e.sair) await _esquecer();
    }
    _avisar();
  }

  Future<void> _buscarMes(String mes) async {
    try {
      final j = (await api.pedir('GET', '/calendario?mes=$mes'))['calendario'];
      if (j == null || quem == null) return;
      final texto = jsonEncode(j);
      _falharam.remove(mes);
      if (texto == prefs.getString('mes_$mes')) return;
      final c = _calendarios[mes] = Calendario(j as Map<String, dynamic>);
      await prefs.setString('mes_$mes', texto);
      await prefs.setString('primeiro_mes', c.primeiro);
    } on Exception {
      _falharam.add(mes);
      rethrow;
    }
  }

  /// O mês aberto acompanha o pódio; o atual fica salvo para ver sem internet.
  Future<void> _atualizarCalendario() async {
    if (_mesAberto case final m?) await _buscarMes(m);
    final e = _estado;
    if (e == null) return;
    final agora = jsonEncode(e.json);
    if (agora == _calendarioDe) return;
    if (mesAtual != _mesAberto) await _buscarMes(mesAtual);
    _calendarioDe = agora;
  }

  int _pedidos = 0;
  String? _gravado;
  int _gravadoEm = 0;

  void _receber(Map<String, dynamic> r) {
    if (r['estado'] == null || quem == null) return;
    _estado = Estado(r['estado'] as Map<String, dynamic>);
    _recebidoEm = _relogio().millisecondsSinceEpoch;
    _acerto = (r['agora'] as int) - _recebidoEm;
    // Só grava quando muda, ou a cada 5 minutos, para poupar a memória da TV.
    final texto = jsonEncode(_estado!.json);
    if (texto != _gravado || _recebidoEm - _gravadoEm > 300000) {
      _gravado = texto;
      _gravadoEm = _recebidoEm;
      prefs.setString('estado', texto);
      prefs.setInt('recebido_em', _recebidoEm);
      prefs.setInt('acerto', _acerto);
    }
  }

  void pintou(Estado e) {
    mostrado = e;
    if (!demo) prefs.setString('mostrado', jsonEncode(e.json));
  }

  Future<Map<String, dynamic>> _mudar(String metodo, String rota, [Object? corpo]) async {
    _pedidos++;
    try {
      final r = await api.pedir(metodo, rota, corpo);
      _receber(r);
      return r;
    } on Recusado catch (e) {
      if (e.sair) await _esquecer();
      rethrow;
    } finally {
      _pedidos++;
      _avisar();
    }
  }

  // ------------------------------------------------------------ entrar/sair

  Future<String?> entrar(String pessoa, String pin) async {
    try {
      final r = await api.pedir('POST', '/entrar', {
        'quem': pessoa, 'pin': pin, 'aparelho': tv ? 'TV' : 'Celular',
      });
      quem = r['quem'] as String;
      api.chave = r['chave'] as String;
      await prefs.setString('quem', quem!);
      await prefs.setString('chave', api.chave!);
      await prefs.setString('api', api.endereco);
      _receber(r);
      mostrado = null;
      _avisar();
      return null;
    } on Recusado catch (e) {
      return e.mensagem;
    } on SemInternet {
      return 'Sem internet. Confira a conexão e tente de novo.';
    }
  }

  Future<void> sair() async {
    try {
      await api.pedir('POST', '/sair');
    } on Exception {
      // Mesmo sem internet, este aparelho esquece a chave.
    }
    fila = [];
    await _salvarFila();
    await _esquecer();
    _avisar();
  }

  /// A fila fica: se a chave caiu, as marcações seguem depois de entrar de novo.
  Future<void> _esquecer() async {
    _gravado = null;
    quem = null;
    api.chave = null;
    _estado = null;
    mostrado = null;
    _calendarios.clear();
    _calendarioDe = null;
    for (final k in ['quem', 'chave', 'estado', 'mostrado', 'primeiro_mes', ...prefs.getKeys().where((k) => k.startsWith('mes_'))]) {
      await prefs.remove(k);
    }
  }

  // -------------------------------------------------------------- marcações

  /// [tipo] nulo apaga a marcação do dia.
  Future<Resposta> marcar(String pessoa, String? tipo, {String? data, bool corrigir = false}) async {
    if (demo) return _marcarDemo(pessoa, tipo, data, corrigir);
    final dia = data ?? hoje;
    final pendente = fila.where((m) => m['pessoa'] == pessoa && m['data'] == dia).firstOrNull;
    if (!corrigir && fechaODia(pendente?['tipo'], tipo)) {
      return Resposta(Situacao.jaMarcado, tipo: pendente!['tipo'] as String?);
    }
    final m = {
      'id': '${_relogio().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}',
      'pessoa': pessoa, 'data': dia, 'tipo': tipo, 'corrigir': corrigir, 'marcado_em': _agora,
    };
    // Primeiro guarda no aparelho, depois envia: nada se perde no caminho.
    if (pendente != null) _tirar(pendente);
    fila.add(m);
    await _salvarFila();
    final r = await _enviarFila(ate: m['id']! as String);
    if (r.situacao == Situacao.guardado) {
      final salvo = _estado?.ultimos(pessoa).where((d) => d['data'] == dia).firstOrNull?['situacao'];
      if (!corrigir && fechaODia(salvo, tipo)) {
        _tirar(m);
        await _salvarFila();
        _avisar();
        return Resposta(Situacao.jaMarcado, tipo: salvo as String);
      }
      await nativo.agendarEnvio();
    }
    _avisar();
    return r;
  }

  Future<Resposta> desfazer(String pessoa, String data) {
    // Vale também sem internet: o pedido pode ter chegado sem a resposta voltar,
    // então o "apagar" entra na fila no lugar da marcação.
    return marcar(pessoa, null, data: data, corrigir: true);
  }

  final _resultados = <String?, Resposta>{};
  void _tirar(Map<String, dynamic> m) => fila.removeWhere((x) => x['id'] == m['id']);

  Future<Resposta>? _envio;

  /// Envia em ordem, um pedido por vez.
  Future<Resposta> _enviarFila({String? ate}) async {
    while (_envio != null) {
      await _envio;
    }
    final f = _envio = _enviar(ate);
    try {
      return await f;
    } finally {
      _envio = null;
    }
  }

  Future<Resposta> _enviar(String? ate) async {
    while (fila.isNotEmpty && quem != null) {
      final m = fila.first;
      final corpo = {
        for (final k in ['pessoa', 'data', 'tipo', 'corrigir', 'marcado_em']) k: m[k],
        'atrasada': _agora - (m['marcado_em'] as int) > 60000,
      };
      Resposta r;
      try {
        final j = await _mudar('POST', '/dias', corpo);
        r = Resposta(j['ja_marcado'] == true && m['corrigir'] != true ? Situacao.jaMarcado : Situacao.enviado, tipo: j['tipo'] as String?);
      } on SemInternet {
        break;
      } on Recusado catch (e) {
        if (e.sair) return Resposta(Situacao.recusado, mensagem: e.mensagem);
        r = Resposta(Situacao.recusado, mensagem: e.mensagem);
      }
      _tirar(m);
      await _salvarFila();
      _resultados[m['id'] as String] = r;
    }
    // Outra chamada pode ter enviado esta marcação enquanto esperávamos.
    return _resultados[ate] ?? const Resposta(Situacao.guardado);
  }

  // -------------------------------------------- desafios, listas e regra

  /// Devolve a mensagem de erro, ou nulo se deu certo.
  Future<String?> _tentar(String metodo, String rota, [Object? corpo]) async {
    if (demo) return 'Na demonstração isso não muda nada.';
    try {
      await _mudar(metodo, rota, corpo);
      return null;
    } on Recusado catch (e) {
      return e.mensagem;
    } on SemInternet {
      return 'Sem internet. Tente de novo daqui a pouco.';
    }
  }

  Future<String?> desafiar(String pessoa, Map<String, dynamic> desafio, Map<String, dynamic> prenda) async {
    if (demo) {
      _demo = demoDesafiar(_demo!, pessoa, (desafio['mostrar'] ?? desafio['texto']) as String, prenda['texto'] as String);
      _avisar();
      return null;
    }
    return _tentar('POST', '/desafios', {'desafiado': pessoa, 'desafio': desafio['id'], 'prenda': prenda['id']});
  }

  Future<String?> configurar(String modo, int meta) => _tentar('PUT', '/configuracoes', {'modo': modo, 'meta': meta});

  Future<String?> salvarOpcao(String? id, Map<String, dynamic> item) =>
      _tentar(id == null ? 'POST' : 'PUT', id == null ? '/opcoes' : '/opcoes/$id', item);

  Future<String?> apagarOpcao(String id) => _tentar('DELETE', '/opcoes/$id');

  // ----------------------------------------------------------- demonstração

  Estado? _mostradoReal;

  void entrarDemo([CasoDemo caso = CasoDemo.leo]) {
    _mostradoReal = mostrado;
    _demo = estadoDemo(caso);
    mostrado = estadoDemoAntes(caso); // começa com a animação da falta
    _avisar();
  }

  void sairDemo() {
    _demo = null;
    mostrado = _mostradoReal;
    _avisar();
    atualizar();
  }

  Resposta _marcarDemo(String pessoa, String? tipo, String? data, bool corrigir) {
    final e = _demo!;
    if (data != null && data != e.hoje) {
      return const Resposta(Situacao.recusado, mensagem: 'Na demonstração só dá para mudar o dia de hoje.');
    }
    final atual = e.ultimos(pessoa).last['situacao'] as String;
    if (!corrigir && fechaODia(atual, tipo)) return Resposta(Situacao.jaMarcado, tipo: atual);
    _demo = demoMarcar(e, pessoa, tipo);
    _avisar();
    return const Resposta(Situacao.enviado);
  }
}
