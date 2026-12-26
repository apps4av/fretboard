import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/music/music.dart';

List<int> semitonesOf(ScaleType scale) =>
    scale.degrees.map((Degree degree) => degree.pitchClassOffset).toList();

void main() {
  group('scale intervals', () {
    test('major', () {
      expect(semitonesOf(majorScale), <int>[0, 2, 4, 5, 7, 9, 11]);
    });

    test('natural minor', () {
      expect(semitonesOf(naturalMinorScale), <int>[0, 2, 3, 5, 7, 8, 10]);
    });

    test('minor pentatonic', () {
      expect(semitonesOf(minorPentatonicScale), <int>[0, 3, 5, 7, 10]);
    });

    test('major pentatonic', () {
      expect(semitonesOf(majorPentatonicScale), <int>[0, 2, 4, 7, 9]);
    });

    test('minor blues is the minor pentatonic plus the flat five', () {
      expect(semitonesOf(minorBluesScale), <int>[0, 3, 5, 6, 7, 10]);
      expect(
        semitonesOf(
          minorBluesScale,
        ).toSet().containsAll(semitonesOf(minorPentatonicScale)),
        isTrue,
      );
    });

    test('the modes are rotations of the major scale', () {
      const List<ScaleType> modes = <ScaleType>[
        majorScale,
        dorianScale,
        phrygianScale,
        lydianScale,
        mixolydianScale,
        naturalMinorScale,
        locrianScale,
      ];
      final List<int> major = semitonesOf(majorScale);
      for (int index = 0; index < modes.length; index++) {
        final int offset = major[index];
        final List<int> rotated = <int>[
          for (int step = 0; step < major.length; step++)
            (major[(index + step) % major.length] - offset + 12) % 12,
        ];
        expect(
          semitonesOf(modes[index]),
          rotated,
          reason: '${modes[index].name} should be mode ${index + 1}',
        );
      }
    });

    test('harmonic minor raises the seventh of natural minor', () {
      expect(semitonesOf(harmonicMinorScale), <int>[0, 2, 3, 5, 7, 8, 11]);
    });

    test('whole tone is six whole steps', () {
      expect(semitonesOf(wholeToneScale), <int>[0, 2, 4, 6, 8, 10]);
    });

    test('every scale starts on the root and has no duplicate pitches', () {
      for (final ScaleType scale in allScaleTypes) {
        expect(scale.degrees.first, const Degree(1), reason: scale.name);
        final List<int> semitones = semitonesOf(scale);
        expect(semitones.toSet().length, semitones.length, reason: scale.name);
        expect(
          semitones,
          orderedEquals(semitones.toList()..sort()),
          reason: '${scale.name} should be listed in ascending order',
        );
      }
    });
  });

  group('scale spelling', () {
    test('C major uses every letter once with no accidentals', () {
      final NoteSet set = NoteSet.scale(const Note(Letter.c), majorScale);
      expect(set.noteSummary, 'C D E F G A B');
    });

    test('A minor pentatonic spells A C D E G', () {
      final NoteSet set = NoteSet.scale(
        const Note(Letter.a),
        minorPentatonicScale,
      );
      expect(set.noteSummary, 'A C D E G');
      expect(set.degreeSummary, '1 b3 4 5 b7');
      expect(set.name, 'A Minor Pentatonic');
    });

    test('F# major names every tone with a sharp', () {
      final NoteSet set = NoteSet.scale(const Note(Letter.f, 1), majorScale);
      expect(set.noteSummary, 'F# G# A# B C# D# F');
    });

    test('D# major names every tone with a sharp', () {
      final NoteSet set = NoteSet.scale(const Note(Letter.d, 1), majorScale);
      expect(set.noteSummary, 'D# F G G# A# C D');
    });

    test('a seven-note scale never repeats a pitch class', () {
      for (final ScaleType scale in allScaleTypes) {
        if (scale.noteCount != 7) continue;
        for (final Note root in rootNoteChoices) {
          final List<int> pitchClasses = NoteSet.scale(
            root,
            scale,
          ).notes.map((Note note) => note.pitchClass).toList();
          expect(
            pitchClasses.toSet().length,
            7,
            reason: '${root.name} ${scale.name} repeats a pitch',
          );
        }
      }
    });
  });
}
