import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/music/music.dart';

void main() {
  group('Degree', () {
    test('unaltered degrees match the major scale', () {
      const List<int> expected = <int>[0, 2, 4, 5, 7, 9, 11];
      for (int number = 1; number <= 7; number++) {
        expect(Degree(number).semitonesFromRoot, expected[number - 1]);
      }
    });

    test('alterations shift by a semitone each', () {
      expect(const Degree(3, -1).semitonesFromRoot, 3);
      expect(const Degree(5, -1).semitonesFromRoot, 6);
      expect(const Degree(4, 1).semitonesFromRoot, 6);
      expect(const Degree(7, -2).semitonesFromRoot, 9);
    });

    test('compound degrees keep their octave but fold for pitch class', () {
      expect(const Degree(9).semitonesFromRoot, 14);
      expect(const Degree(9).pitchClassOffset, 2);
      expect(const Degree(13).semitonesFromRoot, 21);
      expect(const Degree(13).pitchClassOffset, 9);
    });

    test('labels read the way players write them', () {
      expect(const Degree(1).label, '1');
      expect(const Degree(3, -1).label, 'b3');
      expect(const Degree(4, 1).label, '#4');
      expect(const Degree(7, -2).label, 'bb7');
    });

    test('spelling follows the letter of the degree, not the pitch', () {
      const Note a = Note(Letter.a);
      expect(const Degree(3, -1).spellFrom(a).name, 'C');
      expect(const Degree(2, 1).spellFrom(a).name, 'B#');
      expect(
        const Degree(3, -1).spellFrom(a).pitchClass,
        const Degree(2, 1).spellFrom(a).pitchClass,
      );
    });

    test('spelling keeps sharp keys sharp', () {
      const Note fSharp = Note(Letter.f, 1);
      expect(const Degree(3).spellFrom(fSharp).name, 'A#');
      expect(const Degree(7).spellFrom(fSharp).name, 'E#');
    });

    test('spelling keeps flat keys flat', () {
      const Note eFlat = Note(Letter.e, -1);
      expect(const Degree(3).spellFrom(eFlat).name, 'G');
      expect(const Degree(4).spellFrom(eFlat).name, 'Ab');
      expect(const Degree(7, -1).spellFrom(eFlat).name, 'Db');
    });

    test('a diminished 7th is spelled as a double-flat 7th', () {
      expect(const Degree(7, -2).spellFrom(const Note(Letter.c)).name, 'Bbb');
    });

    test('compound degrees spell as their simple equivalent letter', () {
      expect(const Degree(9).spellFrom(const Note(Letter.c)).name, 'D');
      expect(const Degree(9, 1).spellFrom(const Note(Letter.c)).name, 'D#');
    });

    test('an unsupported degree number is rejected', () {
      expect(() => const Degree(8).semitonesFromRoot, throwsArgumentError);
    });
  });
}
