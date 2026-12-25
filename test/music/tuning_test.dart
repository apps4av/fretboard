import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/music/music.dart';

void main() {
  group('Tuning', () {
    test('standard tuning is E A D G B E from low to high', () {
      expect(standardTuning.stringSummary, 'E A D G B E');
      expect(standardTuning.stringCount, 6);
    });

    test('drop D lowers only the sixth string', () {
      expect(dropDTuning.strings.first.toString(), 'D2');
      expect(
        dropDTuning.strings.sublist(1),
        standardTuning.strings.sublist(1),
      );
    });

    test('half step down is standard minus one semitone on every string', () {
      for (int string = 0; string < standardTuning.stringCount; string++) {
        expect(
          halfStepDownTuning.strings[string].midi,
          standardTuning.strings[string].midi - 1,
        );
      }
    });

    test('open G sounds a G major triad across the open strings', () {
      final Set<int> pitchClasses = openGTuning.strings
          .map((Pitch pitch) => pitch.pitchClass)
          .toSet();
      final Set<int> gMajor = NoteSet.chord(const Note(Letter.g), majorTriad)
          .notes
          .map((Note note) => note.pitchClass)
          .toSet();
      expect(pitchClasses, gMajor);
    });

    test('open D sounds a D major triad across the open strings', () {
      final Set<int> pitchClasses =
          openDTuning.strings.map((Pitch pitch) => pitch.pitchClass).toSet();
      final Set<int> dMajor = NoteSet.chord(const Note(Letter.d), majorTriad)
          .notes
          .map((Note note) => note.pitchClass)
          .toSet();
      expect(pitchClasses, dMajor);
    });

    test('strings are listed from lowest to highest', () {
      for (final Tuning tuning in allTunings) {
        for (int string = 1; string < tuning.stringCount; string++) {
          expect(
            tuning.strings[string].midi,
            greaterThan(tuning.strings[string - 1].midi),
            reason: '${tuning.name} string $string is not above the one below',
          );
        }
      }
    });

    test('pitchAt walks up a string one semitone per fret', () {
      expect(standardTuning.pitchAt(0, 0).toString(), 'E2');
      expect(standardTuning.pitchAt(0, 5).toString(), 'A2');
      expect(standardTuning.pitchAt(0, 12).toString(), 'E3');
      expect(standardTuning.pitchAt(5, 3).toString(), 'G4');
    });

    test('the fifth fret of one string matches the next open string', () {
      // True everywhere in standard tuning except the G to B string pair.
      for (final int string in <int>[0, 1, 2, 4]) {
        expect(
          standardTuning.pitchAt(string, 5).midi,
          standardTuning.strings[string + 1].midi,
        );
      }
      expect(
        standardTuning.pitchAt(3, 4).midi,
        standardTuning.strings[4].midi,
      );
    });

    test('drop D puts a power chord under one finger', () {
      final Pitch sixth = dropDTuning.pitchAt(0, 5);
      final Pitch fifth = dropDTuning.pitchAt(1, 5);
      final Pitch fourth = dropDTuning.pitchAt(2, 5);
      expect(fifth.midi - sixth.midi, 7);
      expect(fourth.midi - fifth.midi, 5);
    });

    test('invalid positions are rejected', () {
      expect(() => standardTuning.pitchAt(6, 0), throwsRangeError);
      expect(() => standardTuning.pitchAt(0, -1), throwsRangeError);
    });

    test('every tuning has a distinct name', () {
      final Set<String> names =
          allTunings.map((Tuning tuning) => tuning.name).toSet();
      expect(names.length, allTunings.length);
    });
  });
}
