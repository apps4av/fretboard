import 'package:audioplayers/audioplayers.dart';

import '../music/music.dart';
import 'guitar_samples.dart';

/// Plays one guitar note at a time.
abstract class NotePlayer {
  Future<void> play(FretboardNote note);

  Future<void> dispose();
}

/// Plays bundled steel-string picking samples.
class AudioNotePlayer implements NotePlayer {
  AudioNotePlayer({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<void> play(FretboardNote note) async {
    final GuitarSample sample = guitarSampleFor(note.stringIndex, note.pitch);
    try {
      await _player.stop();
      await _player.play(AssetSource(sample.assetPath, mimeType: 'audio/mp4'));
      if (sample.playbackRate != 1.0) {
        await _player.setPlaybackRate(sample.playbackRate);
      }
    } catch (_) {
      // Keep the neck usable if the device cannot start audio.
    }
  }

  @override
  Future<void> dispose() => _player.dispose();
}

/// Records plays without making sound, for tests.
class SilentNotePlayer implements NotePlayer {
  final List<FretboardNote> played = <FretboardNote>[];

  @override
  Future<void> play(FretboardNote note) async {
    played.add(note);
  }

  @override
  Future<void> dispose() async {}
}
