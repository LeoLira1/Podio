import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'controle.dart';
import 'nativo.dart';
import 'telas/entrar.dart';
import 'telas/inicio.dart';
import 'telas/pecas.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const nativo = Nativo();
  final tv = await nativo.ehTv();
  if (tv) {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  } else {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  final controle = Controle(api: Api(), prefs: await SharedPreferences.getInstance(), tv: tv);
  await controle.iniciar();
  runApp(PodioApp(controle));
}

class PodioApp extends StatefulWidget {
  const PodioApp(this.controle, {super.key});

  final Controle controle;

  @override
  State<PodioApp> createState() => _PodioAppState();
}

class _PodioAppState extends State<PodioApp> {
  final _navegador = GlobalKey<NavigatorState>();
  late final AppLifecycleListener _ciclo;
  Timer? _desloca;
  int _passo = 0;
  late bool _entrou = widget.controle.entrou;

  /// Passeio de poucos pixels, para a imagem parada não marcar a tela da TV.
  static const _passeio = [Offset.zero, Offset(3, 0), Offset(3, 3), Offset(0, 3), Offset(-3, 3), Offset(-3, 0), Offset(-3, -3), Offset(0, -3), Offset(3, -3)];

  @override
  void initState() {
    super.initState();
    final c = widget.controle;
    _ciclo = AppLifecycleListener(onResume: c.acordar, onPause: c.dormir);
    c.addListener(_conferirSessao);
    c.acordar();
    if (c.tv) {
      _desloca = Timer.periodic(const Duration(minutes: 3), (_) => setState(() => _passo++));
    }
  }

  /// A API não reconhece mais este aparelho: volta para o PIN, esteja onde estiver.
  void _conferirSessao() {
    if (_entrou && !widget.controle.entrou) _navegador.currentState?.popUntil((r) => r.isFirst);
    _entrou = widget.controle.entrou;
  }

  @override
  void dispose() {
    widget.controle.removeListener(_conferirSessao);
    _ciclo.dispose();
    _desloca?.cancel();
    widget.controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controle;
    return Escopo(
      controle: c,
      child: MaterialApp(
        title: 'Pódio',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navegador,
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'OpenSans', scaffoldBackgroundColor: fundo, colorScheme: const ColorScheme.dark(primary: amarelo, surface: fundo)),
        builder: (context, filho) {
          final conteudo = MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: filho!);
          return ColoredBox(
            color: fundo,
            child: c.tv
                ? Inatividade(
                    navegador: _navegador,
                    child: Transform.translate(offset: _passeio[_passo % _passeio.length], child: conteudo),
                  )
                : conteudo,
          );
        },
        home: const _Raiz(),
      ),
    );
  }
}

class _Raiz extends StatelessWidget {
  const _Raiz();

  @override
  Widget build(BuildContext context) {
    final c = Escopo.de(context);
    if (!c.entrou) return const EntrarTela();
    return c.tv ? const PodioTv() : const InicioTela();
  }
}
