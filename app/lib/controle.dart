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
    _conferirNovidade = !tv;
    novidade = null;
    _timer?.cancel();
    _timer = Timer.periodic(intervaloAtualizacao, (_) => atualizar());
    if (quem != null) await _recarregarFila();
    await atualizar();
  }

  void dormir() {
    _timer?.cancel();
    novidade = null;
  }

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
      _procurarNovidade();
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
  Calendario? calendario(String mes) => demo ? calendarioDemo() : _guardado(_calendarios, mes, 'mes_', Calendario.new);

  T? _guardado<T>(Map<String, T> lidos, String mes, String prefixo, T Function(Map<String, dynamic>) ler) {
    if (lidos[mes] case final v?) return v;
    try {
      final t = prefs.getString('$prefixo$mes');
      return t == null ? null : lidos[mes] = ler(jsonDecode(t) as Map<String, dynamic>);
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
    await _tentarBuscar(() => _buscarMes(mes));
  }

  Future<void> _tentarBuscar(Future<void> Function() buscar) async {
    try {
      await buscar();
    } on SemInternet {
      // Fica com o que está salvo.
    } on Recusado catch (e) {
      if (e.sair) await _esquecer();
    }
    _avisar();
  }

  Future<void> _buscarMes(String mes) async {
    final j = await _buscar('/calendario?mes=$mes', 'calendario', 'mes_$mes', mes);
    if (j == null) return;
    final c = _calendarios[mes] = Calendario(j);
    await prefs.setString('primeiro_mes', c.primeiro);
  }

  /// Busca, salva no aparelho e devolve só se mudou. Quem falha fica marcado.
  Future<Map<String, dynamic>?> _buscar(String rota, String campo, String salvo, String marca) async {
    try {
      final j = (await api.pedir('GET', rota))[campo];
      if (j == null || quem == null) return null;
      final texto = jsonEncode(j);
      _falharam.remove(marca);
      if (texto == prefs.getString(salvo)) return null;
      await prefs.setString(salvo, texto);
      return j as Map<String, dynamic>;
    } on Exception {
      _falharam.add(marca);
      rethrow;
    }
  }

  // --------------------------------------------------------------- escalada

  final _escaladas = <String, Escalada>{};
  (Escalada, Escalada)? _demoEscalada;

  /// A montanha do mês atual (ou de [mes]): a última recebida ou a salva.
  Escalada? escalada([String? mes]) {
    if (_demoEscalada case (_, final depois)?) return depois;
    return _guardado(_escaladas, mes ?? mesAtual, 'esc_', Escalada.new);
  }

  /// Como a montanha estava antes do que ainda não foi mostrado nela.
  Escalada? subida;
  void viuSubida() => subida = null;

  /// Vitória cuja cena ainda não tocou neste aparelho.
  Escalada? get vitoriaNova {
    if (demo) return _demoVitoria ? _demoEscalada!.$2 : null;
    final m = _estado?.escaladas.where((m) => m['vencedor'] != null).firstOrNull;
    if (m == null || (m['mes'] as String).compareTo(somarMes(mesAtual, -1)) < 0) return null;
    if (prefs.getString('vitoria_vista') == '${m['mes']} ${m['vencedor']}') return null;
    final e = escalada(m['mes'] as String);
    return e?.vencedor == m['vencedor'] ? e : null;
  }

  bool _demoVitoria = false;
  void viuVitoria() {
    final v = vitoriaNova;
    if (demo) {
      _demoVitoria = false;
    } else if (v != null) {
      prefs.setString('vitoria_vista', '${v.mes} ${v.vencedor}');
    }
  }

  /// Abrir a Escalada sozinha: na TV, depois de um treino ou de uma falta; no
  /// celular, depois de marcar o treino e ao abrir o app com novidade.
  bool get escaladaSozinha => prefs.getBool('escalada_sozinha') ?? true;
  Future<void> escolherEscaladaSozinha(bool v) async {
    await prefs.setBool('escalada_sozinha', v);
    _avisar();
  }

  /// Chamado ao abrir a tela; depois ela acompanha o pódio.
  Future<void> abrirEscalada() async {
    if (demo || quem == null) return;
    await _tentarBuscar(() => _buscarEscalada(mesAtual));
  }

  Future<void> _buscarEscalada(String mes) async {
    final antes = escalada(mes);
    final j = await _buscar('/escalada?mes=$mes', 'escalada', 'esc_$mes', 'esc_$mes');
    if (j == null) return;
    final e = _escaladas[mes] = Escalada(j);
    if (mes != mesAtual) return;
    // Compara com o que a TV mostrou por último; "Desfazer" volta ao mesmo lugar.
    final de = subida?.mes == mes ? subida : antes;
    bool mexeu(String p) => (de!.degraus[p] ?? 0) != e.degraus[p] || p != 'sofa' && de.estrelas(p) != e.estrelas(p);
    subida = de != null && e.degraus.keys.any(mexeu) ? de : null;
  }

  // ------------------------------------------- a Escalada sozinha no celular

  /// A montanha que este celular mostrou por último, mesmo depois de fechar.
  Escalada? _vista;
  Escalada? get _montanhaVista {
    if (_vista != null) return _vista;
    try {
      final t = prefs.getString('esc_vista');
      return t == null ? null : _vista = Escalada(jsonDecode(t) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  /// A tela mostrou [e] (ou a pessoa pulou): nada disso é novidade de novo.
  void viuMontanha(Escalada e) {
    if (tv || demo || e.mes != mesAtual) return;
    _vista = e;
    novidade = null;
    prefs.setString('esc_vista', jsonEncode(e.json));
  }

  bool _conferirNovidade = false;

  /// De onde a Escalada deve partir para mostrar o que aconteceu desde a última
  /// vez. Só existe logo depois de abrir o app ou de voltar a ele.
  Escalada? novidade;

  void _procurarNovidade() {
    if (!_conferirNovidade || _estado == null) return;
    _conferirNovidade = false;
    final agora = escalada(), vista = _montanhaVista;
    if (agora == null || agora.mes != mesAtual) return;
    final de = vista == null || !escaladaSozinha ? null : _partida(vista, agora);
    // Primeiro uso, opção desligada ou só uma correção: guarda e não mostra.
    de == null ? viuMontanha(agora) : novidade = de;
  }

  /// Depois de entrar, o que já existe na montanha não é novidade.
  void _guardarPrimeira() {
    final e = escalada();
    if (e != null && _montanhaVista == null) viuMontanha(e);
  }

  Escalada? _partida(Escalada vista, Escalada agora) {
    final festa = vitoriaNova;
    final temFesta = festa != null && (vista.mes == festa.mes ? vista.vencedor != festa.vencedor : vista.mes.compareTo(festa.mes) < 0);
    final virou = vista.mes != agora.mes;
    final de = agora.partindoDe(virou ? null : vista);
    return temFesta || de.subiuAte(agora) ? de : null;
  }

  /// Depois de "Fui na academia hoje": de onde sobe, ou nulo se não há o que
  /// mostrar (guardado sem internet, desfeito, opção desligada).
  Future<Escalada?> subidaDaMarca(String pessoa, String data) async {
    if (tv || demo || !escaladaSozinha) return null;
    try {
      await _acompanhando?.timeout(const Duration(seconds: 3));
    } on TimeoutException {
      return null;
    }
    final agora = escalada();
    if (agora == null || !const ['treino', 'bonus'].contains(agora.situacao(data, pessoa))) return null;
    if (_montanhaVista case final vista? when vista.mes == agora.mes) {
      final de = agora.partindoDe(vista);
      if (de.situacao(data, pessoa) != agora.situacao(data, pessoa) && de.subiuAte(agora)) return de;
    }
    final de = agora.semMarca(pessoa, data);
    return de.subiuAte(agora) ? de : null;
  }

  Future<void>? _acompanhando;

  /// O mês aberto acompanha o pódio; o atual fica salvo para ver sem internet.
  Future<void> _atualizarCalendario() async {
    if (_mesAberto case final m?) await _buscarMes(m);
    final e = _estado;
    if (e == null) return;
    final agora = jsonEncode(e.json);
    if (agora == _calendarioDe) return;
    if (mesAtual != _mesAberto) await _buscarMes(mesAtual);
    await _buscarEscalada(mesAtual);
    // Na virada, a festa é do mês que acabou de fechar.
    final passado = somarMes(mesAtual, -1);
    final m = e.escaladas.where((m) => m['mes'] == passado).firstOrNull;
    if (m?['vencedor'] != null && escalada(passado)?.vencedor != m!['vencedor']) await _buscarEscalada(passado);
    _calendarioDe = agora;
  }

  /// Depois de marcar aqui, calendário e Escalada já ficam em dia.
  Future<void> _acompanhar() => _tentarBuscar(_atualizarCalendario);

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
      _conferirNovidade = false;
      if (!tv) unawaited(atualizar().then((_) => _guardarPrimeira()));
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
    _escaladas.clear();
    subida = novidade = _vista = null;
    _calendarioDe = null;
    for (final k in ['quem', 'chave', 'estado', 'mostrado', 'primeiro_mes', ...prefs.getKeys().where((k) => k.startsWith('mes_') || k.startsWith('esc_'))]) {
      await prefs.remove(k);
    }
  }

  // -------------------------------------------------------------- marcações

  /// [tipo] nulo apaga a marcação do dia.
  Future<Resposta> marcar(String pessoa, String? tipo, {String? data, bool corrigir = false}) async {
    if (demo) return _marcarDemo(pessoa, tipo, data, corrigir);
    // No meio de uma marcação a Escalada não abre por conta própria.
    _conferirNovidade = false;
    novidade = null;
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
    } else if (r.situacao == Situacao.enviado) {
      unawaited(_acompanhando = _acompanhar());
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

  Future<String?> salvarPremio(int degrau, String texto) => _tentar('PUT', '/premios/$degrau', {'texto': texto});

  Future<String?> apagarOpcao(String id) => _tentar('DELETE', '/opcoes/$id');

  // ----------------------------------------------------------- demonstração

  Estado? _mostradoReal;

  /// [montanha] escolhe o exemplo da Escalada (demo_escalada.dart).
  void entrarDemo([CasoDemo caso = CasoDemo.leo, String montanha = 'exemplo']) {
    _mostradoReal = mostrado;
    _demoEscalada = escaladaDemo(montanha);
    _demoVitoria = _demoEscalada!.$2.vencedor != null && _demoEscalada!.$1.vencedor == null;
    subida = montanha == 'exemplo' ? null : _demoEscalada!.$1;
    _demo = estadoDemo(caso);
    mostrado = estadoDemoAntes(caso); // começa com a animação da falta
    _avisar();
  }

  void sairDemo() {
    _demo = null;
    _demoEscalada = subida = null;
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
