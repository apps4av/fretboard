import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fretboard',
      debugShowCheckedModeBanner: false,
      theme: buildFretboardTheme(),
      home: HomeScreen(controller: _controller),
    );
  }
}
