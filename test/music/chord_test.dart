import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/music/music.dart';

List<int> semitonesOf(ChordType chord) =>
    chord.degrees.map((Degree degree) => degree.semitonesFromRoot).toList();

void main() {
  group('chord intervals', () {
    test('triads', () {
      expect(semitonesOf(majorTriad), <int>[0, 4, 7]);
      expect(semitonesOf(minorTriad), <int>[0, 3, 7]);
      expect(semitonesOf(diminishedTriad), <int>[0, 3, 6]);
      expect(semitonesOf(augmentedTriad), <int>[0, 4, 8]);
    });

    test('suspended chords replace the third', () {
      expect(semitonesOf(suspendedSecond), <int>[0, 2, 7]);
      expect(semitonesOf(suspendedFourth), <int>[0, 5, 7]);
      for (final ChordType chord in <ChordType>[
        suspendedSecond,
        suspendedFourth,
      ]) {
        expect(semitonesOf(chord).contains(3), isFalse);
        expect(semitonesOf(chord).contains(4), isFalse);
      }
    });

    test('a power chord is just root and fifth', () {
      expect(semitonesOf(powerChord), <int>[0, 7]);
    });

    test('sevenths', () {
      expect(semitonesOf(dominantSeventh), <int>[0, 4, 7, 10]);
      expect(semitonesOf(majorSeventh), <int>[0, 4, 7, 11]);
      expect(semitonesOf(minorSeventh), <int>[0, 3, 7, 10]);
      expect(semitonesOf(halfDiminishedSeventh), <int>[0, 3, 6, 10]);
      expect(semitonesOf(diminishedSeventh), <int>[0, 3, 6, 9]);
    });

    test('a diminished seventh stacks four equal minor thirds', () {
      final List<int> tones = semitonesOf(diminishedSeventh);
      for (int index = 1; index < tones.length; index++) {
        expect(tones[index] - tones[index - 1], 3);
      }
    });

    test('ninth chords reach past the octave', () {
      expect(semitonesOf(dominantNinth), <int>[0, 4, 7, 10, 14]);
      expect(semitonesOf(minorNinth), <int>[0, 3, 7, 10, 14]);
      expect(semitonesOf(addNinth), <int>[0, 4, 7, 14]);
    });

    test('every chord contains its root', () {
      for (final ChordType chord in allChordTypes) {
        expect(chord.degrees.first, const Degree(1), reason: chord.name);
      }
    });

    test('no two chords share a name or a symbol', () {
      final Set<String> names = allChordTypes
          .map((ChordType chord) => chord.name)
          .toSet();
      final Set<String> symbols = allChordTypes
          .map((ChordType chord) => chord.symbol)
          .toSet();
      expect(names.length, allChordTypes.length);
      expect(symbols.length, allChordTypes.length);
    });
  });

  group('chord spelling', () {
    test('C major is C E G', () {
      expect(
        NoteSet.chord(const Note(Letter.c), majorTriad).noteSummary,
        'C E G',
      );
    });

    test('A minor 7 is A C E G and is named Am7', () {
      final NoteSet set = NoteSet.chord(const Note(Letter.a), minorSeventh);
      expect(set.noteSummary, 'A C E G');
      expect(set.name, 'Am7');
      expect(set.degreeSummary, '1 b3 5 b7');
    });

    test('C diminished 7 names its tones with sharps', () {
      expect(
        NoteSet.chord(const Note(Letter.c), diminishedSeventh).noteSummary,
        'C D# F# A',
      );
    });

    test('G7 is G B D F', () {
      expect(
        NoteSet.chord(const Note(Letter.g), dominantSeventh).noteSummary,
        'G B D F',
      );
    });

    test('a triad never repeats a pitch class', () {
      for (final ChordType chord in allChordTypes) {
        if (chord.family != ChordFamily.triads || chord == powerChord) continue;
        for (final Note root in rootNoteChoices) {
          final List<int> pitchClasses = NoteSet.chord(
            root,
            chord,
          ).notes.map((Note note) => note.pitchClass).toList();
          expect(
            pitchClasses.toSet().length,
            pitchClasses.length,
            reason: '${root.name}${chord.symbol} repeats a pitch',
          );
        }
      }
    });
  });

  group('NoteSet membership', () {
    test('contains answers for pitch classes in and out of the set', () {
      final NoteSet aMinorPentatonic = NoteSet.scale(
        const Note(Letter.a),
        minorPentatonicScale,
      );
      expect(
        aMinorPentatonic.contains(const Note(Letter.a).pitchClass),
        isTrue,
      );
      expect(
        aMinorPentatonic.contains(const Note(Letter.c).pitchClass),
        isTrue,
      );
      expect(
        aMinorPentatonic.contains(const Note(Letter.b).pitchClass),
        isFalse,
      );
      expect(
        aMinorPentatonic.contains(const Note(Letter.f).pitchClass),
        isFalse,
      );
    });

    test('degreeFor names the role of each note', () {
      final NoteSet cMajor = NoteSet.scale(const Note(Letter.c), majorScale);
      expect(cMajor.degreeFor(0)?.label, '1');
      expect(cMajor.degreeFor(4)?.label, '3');
      expect(cMajor.degreeFor(7)?.label, '5');
      expect(cMajor.degreeFor(1), isNull);
    });

    test('pitch classes wrap, so octaves do not matter', () {
      final NoteSet cMajor = NoteSet.scale(const Note(Letter.c), majorScale);
      expect(cMajor.contains(12), isTrue);
      expect(cMajor.degreeFor(24)?.label, '1');
    });

    test('inversions rename the chord and put the bass first', () {
      final NoteSet root = NoteSet.chord(const Note(Letter.a), minorTriad);
      expect(root.name, 'Am');
      expect(root.noteSummary, 'A C E');
      expect(root.bassPitchClass, isNull);

      final NoteSet first = NoteSet.chord(
        const Note(Letter.a),
        minorTriad,
        inversion: 1,
      );
      expect(first.name, 'Am/C');
      expect(first.noteSummary, 'C E A');
      expect(first.isBass(const Note(Letter.c).pitchClass), isTrue);
      expect(first.isBass(const Note(Letter.a).pitchClass), isFalse);

      final NoteSet second = NoteSet.chord(
        const Note(Letter.a),
        minorTriad,
        inversion: 2,
      );
      expect(second.name, 'Am/E');
      expect(second.noteSummary, 'E A C');
    });

    test('a seventh chord can take a third inversion', () {
      expect(dominantSeventh.maxInversion, 3);
      expect(minorTriad.maxInversion, 2);
      expect(powerChord.maxInversion, 1);
      final NoteSet third = NoteSet.chord(
        const Note(Letter.a),
        dominantSeventh,
        inversion: 3,
      );
      expect(third.name, 'A7/G');
      expect(third.noteSummary, 'G A C# E');
    });

    test('the notes set holds every pitch class', () {
      final NoteSet notes = NoteSet.notes(const Note(Letter.a));
      expect(notes.name, 'A Notes');
      expect(notes.kindLabel, 'Notes');
      expect(notes.degrees, hasLength(12));
      for (int pitchClass = 0; pitchClass < 12; pitchClass++) {
        expect(notes.contains(pitchClass), isTrue);
        expect(notes.degreeFor(pitchClass), isNotNull);
      }
      expect(notes.noteSummary, 'A A# B C C# D D# E F F# G G#');
      expect(notes.degreeSummary, '1 b2 2 b3 3 4 b5 5 b6 6 b7 7');
    });
  });
}
