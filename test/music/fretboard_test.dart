import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/music/music.dart';

void main() {
  final NoteSet aMinorPentatonic = NoteSet.scale(
    const Note(Letter.a),
    minorPentatonicScale,
  );

  group('Fretboard', () {
    final Fretboard board = Fretboard(tuning: standardTuning);

    test('covers fifteen frets from the nut up, on every string', () {
      expect(board.fretCount, 15);
      expect(board.allNotes(null).length, 6 * 16);
      expect(board.stringCount, 6);
    });

    test('names the pitch at a position', () {
      expect(board.noteAt(0, 5, null).pitch.toString(), 'A2');
      expect(board.noteAt(5, 0, null).pitch.toString(), 'E4');
    });

    test('the twelfth fret is an octave above the open string', () {
      for (int string = 0; string < board.stringCount; string++) {
        expect(
          board.noteAt(string, 12, null).pitch.midi,
          board.noteAt(string, 0, null).pitch.midi + 12,
        );
      }
    });

    test('the notes set puts a label on every position', () {
      final NoteSet notes = NoteSet.notes(const Note(Letter.a));
      expect(board.notesIn(notes).length, board.allNotes(notes).length);
      expect(board.noteAt(0, 6, notes).isInSet, isTrue);
      expect(board.noteAt(0, 6, notes).spelledNote.name, 'A#');
      expect(board.noteAt(0, 6, notes).degree?.label, 'b2');
    });

    test('marks notes inside the set and leaves the rest alone', () {
      final FretboardNote a = board.noteAt(0, 5, aMinorPentatonic);
      expect(a.isInSet, isTrue);
      expect(a.isRoot, isTrue);
      expect(a.degree?.label, '1');
      expect(a.spelledNote.name, 'A');

      final FretboardNote bFlat = board.noteAt(0, 6, aMinorPentatonic);
      expect(bFlat.isInSet, isFalse);
      expect(bFlat.isRoot, isFalse);
      expect(bFlat.degree, isNull);
    });

    test('only the root degree counts as the root', () {
      final FretboardNote c = board.noteAt(0, 8, aMinorPentatonic);
      expect(c.degree?.label, 'b3');
      expect(c.isInSet, isTrue);
      expect(c.isRoot, isFalse);
    });

    test('A minor pentatonic has five notes per octave on each string', () {
      final List<FretboardNote> onLowE = board
          .notesIn(aMinorPentatonic)
          .where((FretboardNote note) => note.stringIndex == 0)
          .toList();
      // Frets 0 through 11 hold one full octave of the five-note scale:
      // E, G, A, C and D on the low E string.
      final List<FretboardNote> firstOctave = onLowE
          .where((FretboardNote note) => note.fret < 12)
          .toList();
      expect(firstOctave.map((FretboardNote note) => note.fret), <int>[
        0,
        3,
        5,
        8,
        10,
      ]);
      expect(
        firstOctave.map((FretboardNote note) => note.spelledNote.name),
        <String>['E', 'G', 'A', 'C', 'D'],
      );
    });

    test('the open string note returns at the twelfth fret', () {
      final List<int> frets = board
          .notesIn(aMinorPentatonic)
          .where((FretboardNote note) => note.stringIndex == 0)
          .map((FretboardNote note) => note.fret)
          .toList();
      expect(frets.first, 0);
      expect(frets, contains(12));
    });

    test('open strings are reported as fret 0', () {
      final FretboardNote open = board.noteAt(0, 0, aMinorPentatonic);
      expect(open.isOpenString, isTrue);
      expect(open.fret, 0);
      expect(open.spelledNote.name, 'E');
      expect(open.degree?.label, '5');
    });

    test('labels follow the chosen style', () {
      final FretboardNote note = board.noteAt(0, 8, aMinorPentatonic);
      expect(note.label(NoteLabel.noteName), 'C');
      expect(note.label(NoteLabel.degree), 'b3');
      expect(note.label(NoteLabel.none), '');
    });

    test('a longer neck reports more positions', () {
      final Fretboard long = Fretboard(tuning: standardTuning, fretCount: 22);
      expect(long.allNotes(null).length, 6 * 23);
      expect(
        long.notesIn(aMinorPentatonic).length,
        greaterThan(board.notesIn(aMinorPentatonic).length),
      );
    });

    test('the pattern repeats an octave higher on a longer neck', () {
      final Fretboard long = Fretboard(tuning: standardTuning, fretCount: 24);
      final List<int> frets = long
          .notesIn(aMinorPentatonic)
          .where((FretboardNote note) => note.stringIndex == 0)
          .map((FretboardNote note) => note.fret)
          .toList();
      for (final int fret in frets.where((int fret) => fret <= 12)) {
        expect(
          frets.contains(fret + 12),
          isTrue,
          reason: 'fret ${fret + 12} should repeat fret $fret',
        );
      }
    });

    test('lowestRootFret finds the root on the lowest string', () {
      expect(board.lowestRootFret(aMinorPentatonic), 5);
      // The next root up is fret 17, past the end of a fifteen-fret neck.
      expect(board.lowestRootFret(aMinorPentatonic, minimumFret: 6), isNull);
      expect(
        Fretboard(
          tuning: standardTuning,
          fretCount: 22,
        ).lowestRootFret(aMinorPentatonic, minimumFret: 6),
        17,
      );
    });
  });

  group('tuning changes move the shapes', () {
    final Fretboard standard = Fretboard(tuning: standardTuning);
    final Fretboard dropD = Fretboard(tuning: dropDTuning);

    List<int> sixthStringFrets(Fretboard board) => board
        .notesIn(aMinorPentatonic)
        .where((FretboardNote note) => note.stringIndex == 0)
        .map((FretboardNote note) => note.fret)
        .toList();

    test('drop D shifts the sixth string pattern up two frets', () {
      final List<int> inStandard = sixthStringFrets(standard);
      final List<int> inDropD = sixthStringFrets(dropD);

      expect(inStandard.where((int fret) => fret < 12), <int>[0, 3, 5, 8, 10]);
      expect(inDropD.where((int fret) => fret < 12), <int>[0, 2, 5, 7, 10]);

      // Lowering the string by a whole step moves each note two frets higher.
      for (final int fret in inStandard.where((int fret) => fret <= 10)) {
        expect(
          inDropD.contains(fret + 2),
          isTrue,
          reason: 'standard fret $fret should sit at ${fret + 2} in drop D',
        );
      }
    });

    test('drop D roots on the sixth string land two frets higher', () {
      expect(standard.lowestRootFret(aMinorPentatonic), 5);
      expect(dropD.lowestRootFret(aMinorPentatonic), 7);
    });

    test('the five higher strings are untouched by drop D', () {
      List<String> positions(Fretboard board) => board
          .notesIn(aMinorPentatonic)
          .where((FretboardNote note) => note.stringIndex > 0)
          .map((FretboardNote note) => '${note.stringIndex}:${note.fret}')
          .toList();

      expect(positions(dropD), positions(standard));
    });

    test('half step down moves every position up one fret', () {
      final Fretboard halfDown = Fretboard(tuning: halfStepDownTuning);
      for (int string = 0; string < 6; string++) {
        for (int fret = 0; fret < 12; fret++) {
          expect(
            halfDown.noteAt(string, fret + 1, null).pitch.midi,
            standard.noteAt(string, fret, null).pitch.midi,
          );
        }
      }
    });
  });

  group('inlay markers', () {
    test('sit on the frets players expect', () {
      expect(singleInlayFrets, containsAll(<int>[3, 5, 7, 9]));
      expect(doubleInlayFrets, contains(12));
      expect(singleInlayFrets.intersection(doubleInlayFrets), isEmpty);
    });
  });
}
