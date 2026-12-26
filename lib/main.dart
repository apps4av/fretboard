import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'share/share_session.dart';
import 'state/fretboard_controller.dart';
import 'theme.dart';

void main() {
  runApp(const FretboardApp());
}

class FretboardApp extends StatefulWidget {
  const FretboardApp({super.key});

  @override
  State<FretboardApp> createState() => _FretboardAppState();
}

class _FretboardAppState extends State<FretboardApp> {
  final FretboardController _controller = FretboardController();
  late final ShareSession _session = ShareSession(controller: _controller);

  @override
  void dispose() {
    _session.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fretboard',
      debugShowCheckedModeBanner: false,
      theme: buildFretboardTheme(),
      home: HomeScreen(controller: _controller, session: _session),
    );
  }
}
