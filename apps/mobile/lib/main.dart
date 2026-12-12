import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'src/mobile_controller.dart';
import 'src/theme.dart';
import 'src/ui/home_screen.dart';
import 'src/ui/pair_screen.dart';
import 'src/ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(appSystemUiOverlayStyle);
  runApp(const CodexLinkApp());
}

class CodexLinkApp extends StatefulWidget {
  const CodexLinkApp({super.key});

  @override
  State<CodexLinkApp> createState() => _CodexLinkAppState();
}

class _CodexLinkAppState extends State<CodexLinkApp>
    with WidgetsBindingObserver {
  late final MobileController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileController();
    _controller.initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _controller.config != null) {
      unawaited(_controller.reconnect());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodexLink',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: appSystemUiOverlayStyle,
        child: child ?? const SizedBox.shrink(),
      ),
      home: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (!_controller.initialized) {
            return const _SplashScreen();
          }
          if (_controller.config == null) {
            return PairScreen(controller: _controller);
          }
          return HomeScreen(
            key: ValueKey(_controller.config!.deviceId),
            controller: _controller,
          );
        },
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WireframeBot(size: 150),
            SizedBox(height: 8),
            Text(
              'CodexLink',
              style: TextStyle(
                fontSize: 31,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.9,
                color: textPrimary,
              ),
            ),
            SizedBox(height: 20),
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
