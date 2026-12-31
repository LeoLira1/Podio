import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../modelo.dart' show vencedores;
import '../participantes.dart';
import 'bonecos.dart';
import 'cenas.dart';
import 'montanha.dart';

final corDaBandeira = {for (final p in participantes) p.id: p.bandeira, 'sofa': const Color(0xFF9A92EE)};
const _amarelo = Color(0xFFFFD166), _estrela = Color(0xFFFFC23D), _branco = Color(0xFFFFFFFF), _painel = Color.fromRGBO(20, 18, 66, .82);

/// Lugar de cada um no degrau, ao longo da trilha. Com duas pessoas é o desenho
/// aprovado; com mais, os lugares são refeitos para ninguém esconder ninguém.
Map<String, double> _desvios(List<String> todos) => _desvioDe[todos.join()] ??= () {
  final n = todos.length - 1;
  if (n < 3) return {for (final (i, k) in todos.indexed) k: k == 'sofa' ? -58.0 : const [-13.0, 15.0][i]};
  return {for (final (i, k) in todos.indexed) k: k == 'sofa' ? 32.0 - 28 * (n - 1) - 45 : 32.0 - 28 * (n - 1 - i)};
}();
final _desvioDe = <String, Map<String, double>>{};

/// Distância de alguém na trilha. No topo ela acaba, então todos recuam juntos.
double _lugar(num n, String k, List<String> todos) {
  final d = _desvios(todos), s = arco(n), ultimo = d.values.reduce(math.max);
  return s + d[k]! - math.max(0, s + ultimo - comprimento);
}
const _manchetes = {CorManchete.verde: Color(0xFF0F8A72), CorManchete.vermelha: Color(0xFFB83232), CorManchete.laranja: Color(0xFFA8620F), CorManchete.rosa: Color(0xFFA23563)};
const _confetes = [_amarelo, Color(0xFFFF7FA5), Color(0xFF5DE0B5), Color(0xFF7CC4FF), _branco];

enum _Tipo { confete, poeira, brilho, risco }

class _Particula {
  _Particula(this.tipo, this.x, this.y, this.vx, this.vy, this.g, this.vida, this.tam, this.cor, [this.giro = 0]) : total = vida;

  final _Tipo tipo;
  double x, y, vx, vy, vida;
  final double g, total, tam, giro;
  final Color cor;
}

class _Onde {
  _Onde(this.n, this.anda, this.x, this.y, this.d);

  final double n, x, y, d;
  final bool anda;
}

/// O filme em andamento: a cena de agora, a câmera e as partículas. É o mesmo
/// motor de docs/escalada.html.
class MotorEscalada extends ChangeNotifier {
  MotorEscalada({double Function()? acaso, this.maxParticulas = 300}) : _acaso = acaso ?? math.Random().nextDouble;

  final double Function() _acaso;
  final int maxParticulas;

  List<Cena> _cenas = const [];
  int _i = 0;
  double _bt = 0, tp = 0;
  double camX = 495, camY = 190, camZ = 2.3, _noite = 0, _surge = 1;
  String _manchete = '';
  final _pt = <_Particula>[];
  Map<String, double> _fase = {}, _pulo = {};
  Map<String, int> _painelN = {}, estrelas = {};
  Map<int, double> _acesas = {};
  String? _bandeira;
  bool _semCamera = false;

  /// Chamado quando a última cena termina.
  VoidCallback? aoTerminar;

  bool get vazio => _cenas.isEmpty;
  Cena get cena => _cenas[_i];
  int get quantasParticulas => _pt.length;

  /// Quanto duram as cenas de agora, em segundos.
  double get duracao => _cenas.fold(0, (n, c) => n + c.dura);

  /// Começa do zero, como no início do mês.
  void filme(List<Cena> cenas) {
    _abrir(cenas, const {}, const {}, noite: 0);
    camX = 495;
    camY = 190;
    camZ = 2.3;
    _semCamera = false;
  }

  /// Começa com todos em uma posição e já com a câmera no lugar.
  void posicao(List<Cena> cenas, {required Map<String, int> estrelas}) {
    _abrir(cenas, cenas.first.de, estrelas, noite: cenas.first.ceu);
    _bandeira = cenas.first.vitoria;
    _semCamera = true;
    passo(0);
  }

  /// Troca as cenas sem mexer na câmera nem nas partículas.
  void continuar(List<Cena> cenas, {Map<String, int>? estrelas}) {
    _cenas = cenas;
    _i = 0;
    _bt = 0;
    if (estrelas != null) this.estrelas = {...estrelas};
    // Alguém pode ter entrado no jogo com a tela aberta.
    for (final k in cena.todos) {
      _fase[k] ??= 0;
      _pulo[k] ??= 0;
      _painelN[k] ??= 0;
    }
    _comecou();
  }

  void _abrir(List<Cena> cenas, Map<String, num> onde, Map<String, int> comEstrelas, {required double noite}) {
    _cenas = cenas;
    _i = 0;
    _bt = tp = 0;
    _surge = 1;
    _manchete = '';
    _pt.clear();
    _noite = noite;
    _bandeira = null;
    final todos = cena.todos;
    _fase = {for (final k in todos) k: 0};
    _pulo = {for (final k in todos) k: 0};
    _painelN = {for (final k in todos) k: (onde[k] ?? 0).toInt()};
    estrelas = {...comEstrelas};
    final alto = [for (final k in todos) if (k != 'sofa') _painelN[k]!].fold(0, math.max);
    _acesas = {for (final n in acampamentos) n: alto >= n ? 1 : 0};
  }

  _Onde _pos(Cena b, String k) {
    final j = b.quando[k] ?? (0.0, 1.0);
    final x = b.dura.isFinite ? lim((_bt / b.dura - j.$1) / (j.$2 - j.$1), 0, 1) : 1.0;
    final n = mix(b.de[k]!.toDouble(), b.para[k]!.toDouble(), suave(x));
    final p = ponto(_lugar(n, k, b.todos));
    return _Onde(n, b.para[k]! > b.de[k]! && x > 0 && x < 1, p.x, p.y, p.d);
  }

  void _solta(int n, _Particula Function(int) nova) {
    for (var i = 0; i < n && _pt.length < maxParticulas; i++) {
      _pt.add(nova(i));
    }
  }

  _Particula _confete(double x, double y) {
    final vx = (_acaso() - .5) * 150, vy = -70 - _acaso() * 130, s = 2 + _acaso() * 2, c = _confetes[(_acaso() * 5).floor()];
    return _Particula(_Tipo.confete, x, y, vx, vy, 190, 1.7, s, c, _acaso() * 6);
  }

  _Particula _poeira(double x, double y) {
    final px = x + (_acaso() - .5) * 8, vx = (_acaso() - .5) * 16, vy = -6 - _acaso() * 10;
    return _Particula(_Tipo.poeira, px, y, vx, vy, 0, .6, 2 + _acaso() * 2.4, const Color(0xFFFFE9C9));
  }

  void _fogo() {
    final x = 110 + _acaso() * 740, y = 80 + _acaso() * 150, k = _confetes[(_acaso() * 5).floor()], k2 = _confetes[(_acaso() * 5).floor()];
    _pt.add(_Particula(_Tipo.brilho, x, y, 0, 0, 0, .35, 34, const Color(0xFFFFF6D8)));
    _solta(60, (i) {
      final fora = i < 38, r = (fora ? i / 38 : i / 22) * tau, v = (fora ? 120 : 62) + _acaso() * 26;
      return _Particula(_Tipo.risco, x, y, math.cos(r) * v, math.sin(r) * v, 48, 1.7, fora ? 3.6 : 3, fora ? k : k2);
    });
  }

  /// O que estoura no começo de uma cena: estrela, presente ou vitória.
  void _comecou() {
    final b = cena;
    for (final p in b.estrelas) {
      estrelas[p] = (estrelas[p] ?? 0) + 1;
    }
    final festa = b.calma ? const <String>[] : b.premio.isNotEmpty ? b.premio : b.acampou.isNotEmpty ? b.acampou : b.vitoria != null ? vencedores(b.vitoria) : b.estrelas;
    for (final k in festa) {
      final p = ponto(_lugar(b.para[k]!, k, b.todos));
      _solta(b.vitoria != null ? 70 : 30, (_) => _confete(p.x, p.y - 50));
    }
    if (b.vitoria != null) _bandeira = b.vitoria;
  }

  void passo(double dt) {
    if (vazio) return;
    tp += dt;
    _bt += dt;
    var b = cena;
    if (_bt >= b.dura) {
      if (_i < _cenas.length - 1) {
        _i++;
        _bt = 0;
        b = cena;
        _comecou();
      } else {
        _bt = b.dura;
        aoTerminar?.call();
        notifyListeners();
        return;
      }
    }
    if (b.manchete != _manchete) {
      _manchete = b.manchete;
      _surge = 0;
    }
    _surge = math.min(1, _surge + dt * 3.2);
    _noite += (b.ceu - _noite) * math.min(1, dt * 1.6);

    final a = <String, _Onde>{};
    for (final k in b.todos) {
      final q = a[k] = _pos(b, k);
      if (q.anda) {
        final o = (_fase[k]! / math.pi).floor();
        _fase[k] = _fase[k]! + dt * (b.corre ? 17 : k == 'sofa' ? 10 : 11);
        if ((_fase[k]! / math.pi).floor() != o) _solta(k == 'sofa' ? 4 : 2, (_) => _poeira(q.x, q.y - 1));
      }
      final h = (q.n + .03).floor();
      if (h != _painelN[k]) {
        _painelN[k] = h;
        _pulo[k] = 1;
      }
      _pulo[k] = math.max(0, _pulo[k]! - dt * 2.4);
    }
    for (final (n, _, _) in _barracas) {
      if (a.entries.any((x) => x.key != 'sofa' && x.value.n >= n - .02)) _acesas[n] = math.min(1, _acesas[n]! + dt * 2);
    }

    var f = b.foco, z = b.zoom;
    double x, y;
    if (b.faltou.isNotEmpty) {
      f = _bt / b.dura < .45 ? (b.faltou.length > 1 ? 'grupo' : b.faltou.first) : 'sofa';
      z = 2.3;
    }
    if (f == 'topo') {
      (x, y) = (480, 270);
    } else if (f == 'grupo') {
      final gente = [for (final k in b.todos) if (k != 'sofa') a[k]!];
      double ponta(double Function(_Onde) de, double Function(double, double) f) => gente.map(de).reduce(f);
      final (x1, x2) = (ponta((q) => q.x, math.min), ponta((q) => q.x, math.max));
      final (y1, y2) = (ponta((q) => q.y, math.min), ponta((q) => q.y, math.max));
      x = (x1 + x2) / 2;
      y = (y1 + y2) / 2;
      z = math.min(z, math.min(larguraCena / (x2 - x1 + 430), alturaCena / (y2 - y1 + 250)));
      y -= 92 / z;
    } else {
      x = a[f]!.x;
      y = a[f]!.y - (b.fala != null ? 136 : 92) / z;
    }
    var v = b.fogos ? 1.1 : b.faltou.isNotEmpty || b.fala != null ? 4.2 : 2.6;
    if (b.abertura) {
      if (_bt < .9) (x, y, z) = (495, 190, 2.3);
      v = 1.9;
    }
    final e = _semCamera ? 1.0 : 1 - math.exp(-dt * v);
    _semCamera = false;
    camZ = mix(camZ, z, e);
    camX = mix(camX, x, e);
    camY = mix(camY, y, e);

    if (b.fogos && _acaso() < dt * 3.4 && _bt < b.dura - .7) _fogo();
    if (b.vitoria != null && !b.fogos && !b.calma && _acaso() < dt * 14) {
      final donos = vencedores(b.vitoria), k = a[donos[(tp * 4).floor() % donos.length]]!;
      _solta(1, (_) => _confete(k.x + (_acaso() - .5) * 90, k.y - 90));
    }
    for (final (n, tx, ty) in _barracas) {
      if (_acesas[n]! > .9 && _acaso() < dt * 5) {
        _pt.add(_Particula(_Tipo.brilho, tx - 28, ty - 12, (_acaso() - .5) * 8, -22 - _acaso() * 16, 0, .9, 1.2, _estrela));
      }
    }
    for (final p in _pt) {
      p.vida -= dt;
      p.vy += p.g * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (p.tipo == _Tipo.risco) {
        p.vx *= 1 - dt * 1.5;
        p.vy *= 1 - dt * 1.5;
      } else if (p.tipo == _Tipo.confete) {
        p.vx *= 1 - dt * 1.2;
        p.vy = math.min(p.vy, 55);
      }
    }
    _pt.removeWhere((p) => p.vida <= 0);
    notifyListeners();
  }

  static final _barracas = [
    for (final n in acampamentos) (n, ponto(arco(n)).x, ponto(arco(n)).y - 6),
  ];
}

class PintorEscalada extends CustomPainter {
  PintorEscalada(this.motor, this.cenario) : super(repaint: motor);

  final MotorEscalada motor;
  final Cenario cenario;

  static final _p = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    if (motor.vazio) return;
    final c = canvas, m = motor, b = m.cena, tp = m.tp, noite = m._noite;
    const w = larguraCena;
    // Em 16:9 (TV e celular deitado) a cena é a do modelo. No celular em pé ela é
    // mais alta: o chão fica no mesmo lugar, sobra céu em cima e a câmera chega
    // um pouco mais perto quando não está mostrando a montanha toda.
    final pedida = size.height * w / size.width, h = pedida > alturaCena + 2 ? pedida : alturaCena, sobra = h - alturaCena;
    final z = m.camZ * (sobra > 0 ? 1 + .2 * lim((m.camZ - 1.3) / .7, 0, 1) : 1);
    final cx = lim(m.camX, w / 2 / z, w - w / 2 / z), cy = lim(m.camY, h / 2 / z - sobra, alturaCena - h / 2 / z);
    final cores = ceu(noite), escuro = lim((noite - .62) / .2, 0, 1);

    c.save();
    c.scale(size.width / w);
    c.clipRect(Rect.fromLTWH(0, 0, w, h));
    final meio = alturaCena - h / 2;
    // Cada camada anda uma parte ([k]) do que a câmera anda.
    void camada(double k, void Function() desenhar) {
      final zz = 1 + (z - 1) * k;
      c.save();
      c.translate(w / 2 - (w / 2 + (cx - w / 2) * k) * zz, h / 2 - (meio + (cy - meio) * k) * zz);
      c.scale(zz);
      desenhar();
      c.restore();
    }

    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, h * .86), [cores[0], cores[1]]));
    camada(.16, () => _astros(c, noite, escuro, tp, sobra));
    camada(.32, () {
      cheio(c, cenario.serra1, cores[2]);
      for (final (i, n) in cenario.nuvens.indexed) {
        if (!n.frente && i.isOdd) _nuvem(c, n, .5, noite, tp, sobra * i / 6);
      }
    });
    camada(.55, () {
      cheio(c, cenario.serra2, cores[3]);
      for (final (i, n) in cenario.nuvens.indexed) {
        if (!n.frente && i.isEven) _nuvem(c, n, .75, noite, tp, sobra * i / 6);
      }
      if (noite > .12 && noite < .6) {
        for (var i = 0; i < 4; i++) {
          final x = ((tp * 34 + i * 31) % 1200) - 100, y = 165 + i % 2 * 17 + math.sin(tp + i) * 7, asa = math.sin(tp * 8 + i) * 5;
          risco(c, [(x - 9, y - asa), (x, y), (x + 9, y - asa)], const Color.fromRGBO(40, 40, 80, .7), 2);
        }
      }
    });
    camada(1, () => _trilha(c, b, cores[4], escuro, tp));
    camada(1.15, () {
      for (final n in cenario.nuvens) {
        if (n.frente) _nuvem(c, n, .12, noite, tp);
      }
    });

    final neve = lim((300 - cy - sobra / 2 / z) / 110, 0, 1) * (z > 1.3 ? 1 : .5);
    if (neve > 0) {
      final cor = _branco.withValues(alpha: neve * .75);
      for (final (x, y, r, f) in cenario.flocos) {
        bola(c, (x + math.sin(tp + f) * 26 + tp * 14) % w, (y + tp * (26 + r * 13)) % h, r, cor);
      }
    }
    if (b.fala != null) _balao(c, b, (cx, cy, z), h);
    _painelDeCima(c, b, tp);
    c.restore();
  }

  void _astros(Canvas c, double noite, double escuro, double tp, double sobra) {
    if (escuro > 0) {
      for (final (x, y, r, f) in cenario.estrelas) {
        bola(c, x, y * (1 + sobra / alturaCena) - sobra, r, _branco.withValues(alpha: escuro * (.45 + .55 * math.sin(tp * 1.4 + f).abs())));
      }
    }
    c.save();
    c.translate(0, -sobra * .6);
    if (escuro > 0) {
      for (var q = 0; q < 2; q++) {
        double y(double x) => 105 + q * 48 + math.sin(x * .008 + tp * .5 + q * 2) * 26 + math.sin(x * .021 - tp * .7) * 9;
        final a = escuro * .34;
        c.drawPath(
          linha([for (var x = -40.0; x <= 1000; x += 26) (x, y(x)), for (var x = 1000.0; x >= -40; x -= 26) (x, y(x) - 88)])..close(),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.linear(const Offset(0, 20), const Offset(0, 190), [
              const Color.fromRGBO(120, 80, 255, 0),
              q == 1 ? Color.fromRGBO(150, 90, 255, .55 * a) : Color.fromRGBO(40, 220, 170, .6 * a),
              const Color.fromRGBO(40, 220, 170, 0),
            ], const [0, .55, 1]),
        );
      }
    }
    if (noite < .74) {
      final u = noite / .7, x = 150 + u * 680, y = 330 - math.sin(lim(u, 0, 1) * math.pi * .92 + .12) * 225;
      bola(c, x, y, 76, const Color.fromRGBO(255, 241, 184, .13));
      bola(c, x, y, 52, const Color.fromRGBO(255, 241, 184, .2));
      bola(c, x, y, 33, noite > .45 ? const Color(0xFFFFC861) : const Color(0xFFFFF0AE));
    }
    if (escuro > 0) {
      final y = mix(320, 150, suave(escuro));
      bola(c, 770, y, 58, Color.fromRGBO(231, 233, 255, escuro * .16));
      bola(c, 770, y, 31, Color.fromRGBO(241, 241, 255, escuro));
      for (final (a, d, r) in const [(-9, -7, 6.0), (9, 6, 8.0), (-6, 12, 4.0)]) {
        bola(c, 770.0 + a, y + d, r, Color.fromRGBO(211, 212, 242, escuro));
      }
    }
    c.restore();
  }

  void _nuvem(Canvas c, Nuvem n, double alfa, double noite, double tp, [double sobe = 0]) {
    final x = ((n.x + tp * n.v + 200) % 1360) - 200;
    final p = Path();
    for (final (a, b, r) in const [(0, 0, 17), (20, -9, 21), (43, -3, 18), (62, 2, 12), (22, 5, 17)]) {
      p.addOval(Rect.fromCircle(center: Offset(x + a * n.s, n.y - sobe + b * n.s), radius: r * n.s));
    }
    cheio(c, p, (noite > .7 ? const Color(0xFF8B90CC) : noite > .5 ? const Color(0xFFFFD2C0) : _branco).withValues(alpha: alfa));
  }

  void _trilha(Canvas c, Cena b, Color luz, double escuro, double tp) {
    final m = motor;
    // A luz do dia multiplica as cores da montanha pronta, em uma passada só.
    final filtro = ColorFilter.mode(luz, BlendMode.modulate);
    const quadro = Rect.fromLTWH(0, 0, larguraCena, alturaCena);
    if (cenario.imagem case final i?) {
      c.drawImageRect(i, Offset.zero & Size(i.width.toDouble(), i.height.toDouble()), quadro, _p
        ..filterQuality = FilterQuality.medium
        ..colorFilter = filtro);
    } else {
      c.saveLayer(quadro, Paint()..colorFilter = filtro);
      c.drawPicture(cenario.montanha);
      c.restore();
    }
    for (final (n, x, y) in MotorEscalada._barracas) {
      final a = m._acesas[n]!;
      if (a > 0) {
        final r = 62 + math.sin(tp * 11 + x) * 4;
        c.drawRect(
          Rect.fromLTWH(x - 90, y - 80, 140, 140),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.radial(Offset(x - 22, y - 8), r, [Color.fromRGBO(255, 170, 60, (.28 + escuro * .3) * a), const Color.fromRGBO(255, 140, 40, 0)], [2 / r, 1]),
        );
      }
      desenharBarraca(c, x, y, a > .4, tp);
    }
    _bandeiraEm(c, 509, 144, m._bandeira, tp);

    final onde = <String, _Onde>{};
    // Quem venceu sem chegar ao topo ganha uma bandeira ao lado.
    final donos = [for (final k in vencedores(m._bandeira)) if (b.para.containsKey(k)) k];
    for (final k in donos) {
      if (b.para[k]! < degrausTopo) {
        final p = m._pos(b, k);
        // Com três na montanha, a bandeira fica atrás do dono, no meio das costas.
        _bandeiraEm(c, p.x + (b.todos.length > 3 ? -6 : k == b.todos.first ? -20 : 20), p.y, k, tp);
      }
    }
    // Quem faltou fica na frente, para o cochilo aparecer.
    final sozinho = b.faltou.length == 1 ? b.faltou.first : null;
    for (final k in ['sofa', for (final p in b.todos) if (p != 'sofa' && p != sozinho) p, ?sozinho]) {
      final p = onde[k] = m._pos(b, k);
      c.save();
      c.translate(p.x, p.y - 2);
      final modo = p.anda ? 'anda' : b.poses[k] ?? '';
      if (k == 'sofa') {
        desenharSofaVivo(c, b.poses[k] ?? modo, m._fase[k]!, tp);
      } else {
        desenharGente(c, k, modo, m._fase[k]!, tp, p.d, velho: b.velhos.contains(k));
      }
      c.restore();
    }
    final u = lim(m._bt / .45, 0, 1);
    for (final k in b.premio) {
      c.save();
      c.translate(onde[k]!.x, onde[k]!.y - 88 - math.sin(tp * 3) * 2);
      desenharPresente(c, tp, u);
      c.restore();
    }
    for (final k in b.estrelas) {
      final q = u < 1 ? u * (1.7 - .7 * u) : 1.0;
      c.save();
      c.translate(onde[k]!.x, onde[k]!.y - 90 - math.sin(tp * 3) * 2);
      c.rotate(math.sin(tp * 2.4) * .16);
      desenharEstrela(c, 17 * q, _estrela);
      desenharEstrela(c, 10 * q, const Color(0xFFFFE89A));
      c.restore();
    }
    for (final p in m._pt) {
      final resta = p.vida / p.total;
      final cor = p.cor.withValues(alpha: lim(resta * 1.4, 0, 1) * (p.tipo == _Tipo.poeira ? .6 : 1));
      switch (p.tipo) {
        case _Tipo.confete:
          c.save();
          c.translate(p.x, p.y);
          c.rotate(p.giro + tp * 5);
          c.scale(1, math.sin(tp * 9 + p.giro));
          caixa(c, -p.tam, -p.tam * .6, p.tam * 2, p.tam * 1.3, 0, cor);
          c.restore();
        case _Tipo.risco:
          risco(c, [(p.x - p.vx * .13, p.y - p.vy * .13), (p.x, p.y)], cor, p.tam * math.max(.35, resta));
        case _Tipo.poeira:
          bola(c, p.x, p.y, p.tam * (2 - resta), cor);
        case _Tipo.brilho:
          bola(c, p.x, p.y, p.tam * math.max(.3, resta), cor);
      }
    }
  }

  /// Bandeira com a cor de quem venceu; no empate, uma faixa para cada um.
  void _bandeiraEm(Canvas c, double x, double y, String? dono, double tp) {
    risco(c, [(x, y), (x, y - 54)], const Color(0xFFEDE7FF), 3);
    bola(c, x, y - 55, 3, _amarelo);
    double onda(int i) => math.sin(tp * 6 - i * .8) * i * .42;
    void pano(int de, int ate, double alto, double baixo, Color cor) => cheio(c, linha([
      for (var i = de; i <= ate; i++) (x + 1 + i * 4.4, y + alto + onda(i)),
      for (var i = ate; i >= de; i--) (x + 1 + i * 4.4, y + baixo + onda(i)),
    ])..close(), cor);
    final donos = vencedores(dono), faixa = 21 / math.max(1, donos.length);
    if (donos.isEmpty) pano(0, 8, -53, -32, _amarelo);
    for (final (i, k) in donos.indexed) {
      pano(0, 8, -53 + faixa * i, -53 + faixa * (i + 1), corDaBandeira[k] ?? _amarelo);
    }
  }

  void _balao(Canvas c, Cena b, (double, double, double) camera, double h) {
    final (cx, cy, z) = camera;
    final (quem, texto) = b.fala!;
    final p = motor._pos(b, quem);
    final x = (p.x - cx) * z + larguraCena / 2, y = math.max(216.0, (p.y - cy) * z + h / 2 - 62 * z - 12);
    final u = lim((motor._bt - .45) * 4.5, .01, 1), s = u < 1 ? u * (1.6 - .6 * u) : 1.0;
    final largo = math.min(larguraCena - 28, _largura(texto, 34) + 48), bx = lim(x, largo / 2 + 14, larguraCena - largo / 2 - 14);
    c.save();
    c.translate(x, y);
    c.scale(s);
    c.translate(-x, -y);
    caixa(c, bx - largo / 2, y - 74, largo, 60, 20, _branco);
    poli(c, [(x - 13, y - 16), (x + 13, y - 16), (x, y + 4)], _branco);
    letras(c, texto, bx, y - 32, 34, const Color(0xFF26215C), max: largo - 40);
    c.restore();
  }

  static final _larguras = <String, double>{};
  static double _largura(String t, double tamanho) {
    if (_larguras.length > 200) _larguras.clear();
    return _larguras['$tamanho $t'] ??= larguraDoTexto(t, tamanho);
  }

  void _painelDeCima(Canvas c, Cena b, double tp) {
    final m = motor;
    c.save();
    c.translate(larguraCena / 2, 42);
    c.scale(m._surge < 1 ? 1 + math.sin(m._surge * math.pi) * .045 : 1);
    caixa(c, -464, -29, 928, 58, 16, _manchetes[b.cor]!);
    letras(c, b.manchete, 0, 12, 35, _branco, max: 900);
    c.restore();
    // Com quatro, o placar encolhe para não cobrir quem está no topo.
    final e = b.todos.length > 3 ? .81 : 1.0;
    for (final (i, k) in b.todos.indexed) {
      c.save();
      c.translate(16 + (i * 126 + 58) * e, 82 + 25 * e);
      c.scale(e * (1 + math.sin(m._pulo[k]! * math.pi) * .13));
      caixa(c, -58, -25, 116, 50, 25, _painel);
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: const Offset(-32, 0), radius: 21)));
      bola(c, -32, 0, 21, k == 'sofa' ? const Color(0xFF4A41A8) : participante(k).placar);
      c.translate(-34, k == 'sofa' ? 17 : 48);
      if (k == 'sofa') {
        c.scale(.72);
        desenharSofaVivo(c, '', 0, 0);
      } else {
        desenharGente(c, k, '', 0, 1, 1, velho: b.velhos.contains(k));
      }
      c.restore();
      letras(c, '${m._painelN[k]}', 22, 12, 34, _branco);
      final n = m.estrelas[k] ?? 0;
      // Muitas estrelas não cabem lado a lado: mostra uma e a quantidade.
      for (var q = 0; q < (n > 4 ? 1 : n); q++) {
        c.save();
        c.translate(-14.0 + q * 18, 20);
        desenharEstrela(c, 12, _estrela);
        c.restore();
      }
      if (n > 4) letras(c, '×$n', 12, 26, 17, _estrela);
      c.restore();
    }
    final w = _largura(b.dia, 32) + 40;
    caixa(c, larguraCena - 16 - w, 82, w, 50, 25, _painel);
    letras(c, b.dia, larguraCena - 16 - w / 2, 118, 32, const Color(0xFFFFD98F));
  }

  @override
  bool shouldRepaint(PintorEscalada o) => o.motor != motor || o.cenario != cenario;
}
