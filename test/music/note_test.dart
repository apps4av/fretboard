import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/music/music.dart';

void main() {
  group('Note', () {
    test('natural notes map to the expected pitch classes', () {
      expect(const Note(Letter.c).pitchClass, 0);
      expect(const Note(Letter.e).pitchClass, 4);
      expect(const Note(Letter.b).pitchClass, 11);
    });

    test('accidentals shift the pitch class and wrap within the octave', () {
      expect(const Note(Letter.f, 1).pitchClass, 6);
      expect(const Note(Letter.b, -1).pitchClass, 10);
      expect(const Note(Letter.c, -1).pitchClass, 11);
      expect(const Note(Letter.b, 1).pitchClass, 0);
    });

    test('enharmonic notes share a pitch class but are not equal', () {
      const Note fSharp = Note(Letter.f, 1);
      const Note gFlat = Note(Letter.g, -1);
      expect(fSharp.pitchClass, gFlat.pitchClass);
      expect(fSharp, isNot(gFlat));
    });

    test('names include double accidentals', () {
      expect(const Note(Letter.b, -2).name, 'Bbb');
      expect(const Note(Letter.f, 2).name, 'F##');
      expect(const Note(Letter.a).name, 'A');
    });

    test('simplified respells to one accidental in the chosen direction', () {
      expect(const Note(Letter.b, -2).simplified().name, 'A');
      expect(const Note(Letter.e, 1).simplified().name, 'F');
      expect(const Note(Letter.c, 1).simplified(preferFlats: true).name, 'Db');
      expect(const Note(Letter.c, 1).simplified().name, 'C#');
    });

    test('parse round-trips names', () {
      for (final String name in <String>['C', 'F#', 'Bb', 'Bbb', 'G##']) {
        expect(Note.parse(name).name, name);
      }
    });

    test('parse rejects nonsense', () {
      expect(() => Note.parse('H'), throwsFormatException);
      expect(() => Note.parse('C!'), throwsFormatException);
      expect(() => Note.parse(''), throwsFormatException);
    });
  });

  group('Pitch', () {
    test('middle C is MIDI 60', () {
      expect(const Pitch(Note(Letter.c), 4).midi, 60);
    });

    test('standard tuning open strings have the expected MIDI numbers', () {
      expect(Pitch.parse('E2').midi, 40);
      expect(Pitch.parse('A2').midi, 45);
      expect(Pitch.parse('D3').midi, 50);
      expect(Pitch.parse('G3').midi, 55);
      expect(Pitch.parse('B3').midi, 59);
      expect(Pitch.parse('E4').midi, 64);
    });

    test('A4 is 69, the usual reference pitch', () {
      expect(Pitch.parse('A4').midi, 69);
    });

    test('transpose moves by semitones and crosses octaves', () {
      expect(Pitch.parse('E2').transpose(12).toString(), 'E3');
      expect(Pitch.parse('B3').transpose(1).toString(), 'C4');
      expect(Pitch.parse('E4').transpose(8).toString(), 'C5');
    });

    test('flat spellings share the MIDI number of their sharp twins', () {
      expect(Pitch.parse('Eb2').midi, Pitch.parse('D#2').midi);
      expect(Pitch.parse('Eb2').midi, 39);
    });

    test('fromMidi can prefer flats', () {
      expect(Pitch.fromMidi(61).toString(), 'C#4');
      expect(Pitch.fromMidi(61, preferFlats: true).toString(), 'Db4');
    });

    test('parse rejects a pitch with no octave', () {
      expect(() => Pitch.parse('C#'), throwsFormatException);
    });
  });
}
