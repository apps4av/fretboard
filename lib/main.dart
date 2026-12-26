import 'package:flutter/material.dart';

import 'audio/note_player.dart';
import 'screens/home_screen.dart';
import 'share/share_session.dart';
import 'state/fretboard_controller.dart';
import 'theme.dart';

void main() {
  runApp(const FretboardApp());
}

class FretboardApp extends StatefulWidget {
  const FretboardApp({super.key, this.notePlayer});

  /// Optional player so tests can record notes without making sound.
  final NotePlayer? notePlayer;

  @override
  State<FretboardApp> createState() => _FretboardAppState();
}

class _FretboardAppState extends State<FretboardApp> {
  final FretboardController _controller = FretboardController();
  late final ShareSession _session = ShareSession(controller: _controller);
  late final NotePlayer _notePlayer = widget.notePlayer ?? AudioNotePlayer();
  late final bool _ownsPlayer = widget.notePlayer == null;

  @override
  void dispose() {
    _session.dispose();
    _controller.dispose();
    if (_ownsPlayer) {
      _notePlayer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fretboard',
      debugShowCheckedModeBanner: false,
      theme: buildFretboardTheme(),
      home: HomeScreen(
        controller: _controller,
        session: _session,
        notePlayer: _notePlayer,
      ),
    );
  }
}
