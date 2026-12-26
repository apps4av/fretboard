import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/audio/guitar_samples.dart';
import 'package:fretboard/music/music.dart';

void main() {
  test('open A on the A string uses the recorded A2 sample', () {
    final GuitarSample sample = guitarSampleFor(1, Pitch.parse('A2'));
    expect(sample.assetPath, 'guitar/INSGuitarSteel_StringA_Vel02_A2_01.m4a');
    expect(sample.playbackRate, 1.0);
    expect(sample.sampledMidi, 45);
  });

  test('a fretted note uses the matching string and pitch', () {
    final GuitarSample sample = guitarSampleFor(0, Pitch.parse('A2'));
    expect(
      sample.assetPath,
      'guitar/INSGuitarSteel_StringLowE_Vel02_A2_01.m4a',
    );
    expect(sample.playbackRate, 1.0);
  });

  test('sharps are written with s in the sample filename', () {
    expect(guitarSampleNoteToken(Pitch.parse('F#3').midi), 'Fs3');
    final GuitarSample sample = guitarSampleFor(2, Pitch.parse('F#3'));
    expect(sample.assetPath, 'guitar/INSGuitarSteel_StringD_Vel02_Fs3_01.m4a');
  });

  test('drop D open string shifts the low E sample down a whole step', () {
    final GuitarSample sample = guitarSampleFor(0, Pitch.parse('D2'));
    expect(
      sample.assetPath,
      'guitar/INSGuitarSteel_StringLowE_Vel02_E2_01.m4a',
    );
    expect(sample.sampledMidi, 40);
    expect(sample.playbackRate, closeTo(0.8909, 0.0001));
  });

  test('low E B2 uses the nearest recorded sample on that string', () {
    final GuitarSample sample = guitarSampleFor(0, Pitch.parse('B2'));
    expect(sample.sampledMidi, anyOf(46, 48));
    expect(sample.playbackRate, isNot(1.0));
    expect(File('assets/${sample.assetPath}').existsSync(), isTrue);
  });

  test('every standard-tuning position has a bundled sample file', () {
    final Fretboard board = Fretboard(tuning: standardTuning, fretCount: 15);
    for (int string = 0; string < board.stringCount; string++) {
      for (int fret = 0; fret <= board.fretCount; fret++) {
        final Pitch pitch = board.tuning.pitchAt(string, fret);
        final GuitarSample sample = guitarSampleFor(string, pitch);
        expect(
          File('assets/${sample.assetPath}').existsSync(),
          isTrue,
          reason: sample.assetPath,
        );
      }
    }
  });

  test('every recorded sample file is present', () {
    for (int string = 0; string < guitarSampleMidis.length; string++) {
      for (final int midi in guitarSampleMidis[string]) {
        final String path = guitarSampleAssetPath(string, midi);
        expect(File('assets/$path').existsSync(), isTrue, reason: path);
      }
    }
  });
}
