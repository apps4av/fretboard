import 'package:audioplayers/audioplayers.dart';

import '../music/music.dart';
import 'guitar_samples.dart';

/// Plays the selected guitar notes.
abstract class NotePlayer {
  Future<void> play(List<FretboardNote> notes);

  Future<void> dispose();
}

/// Plays bundled steel-string picking samples, one player per sounding note.
class AudioNotePlayer implements NotePlayer {
  final List<AudioPlayer> _players = <AudioPlayer>[];

  @override
  Future<void> play(List<FretboardNote> notes) async {
    try {
      await _stopAll();
      for (final FretboardNote note in notes) {
        final AudioPlayer player = AudioPlayer();
        _players.add(player);
        final GuitarSample sample = guitarSampleFor(
          note.stringIndex,
          note.pitch,
        );
        await player.play(AssetSource(sample.assetPath, mimeType: 'audio/mp4'));
        if (sample.playbackRate != 1.0) {
          await player.setPlaybackRate(sample.playbackRate);
        }
      }
    } catch (_) {
      // Keep the neck usable if the device cannot start audio.
    }
  }

  Future<void> _stopAll() async {
    final List<AudioPlayer> current = List<AudioPlayer>.of(_players);
    _players.clear();
    for (final AudioPlayer player in current) {
      await player.stop();
      await player.dispose();
    }
  }

  @override
  Future<void> dispose() => _stopAll();
}

/// Records plays without making sound, for tests.
class SilentNotePlayer implements NotePlayer {
  final List<FretboardNote> played = <FretboardNote>[];
  final List<List<FretboardNote>> plays = <List<FretboardNote>>[];

  @override
  Future<void> play(List<FretboardNote> notes) async {
    plays.add(List<FretboardNote>.of(notes));
    played.addAll(notes);
  }

  @override
  Future<void> dispose() async {}
}
