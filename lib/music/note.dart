/// Letter names of the seven natural notes, in ascending order from C.
enum Letter { c, d, e, f, g, a, b }

const List<int> _letterSemitones = <int>[0, 2, 4, 5, 7, 9, 11];
const List<String> _letterNames = <String>['C', 'D', 'E', 'F', 'G', 'A', 'B'];

extension LetterInfo on Letter {
  /// Semitones above C for the natural form of this letter.
  int get semitones => _letterSemitones[index];

  String get name => _letterNames[index];

  /// The letter [steps] letters higher, wrapping around the alphabet.
  Letter transposeLetters(int steps) =>
      Letter.values[(index + steps) % Letter.values.length];
}

/// A spelled note: a letter plus an accidental, such as `E`, `F#` or `Bbb`.
///
/// Spelling is kept distinct from pitch because `F#` and `Gb` sound the same
/// but belong to different keys, and the fretboard labels notes by key.
class Note implements Comparable<Note> {
  const Note(this.letter, [this.accidental = 0]);

  final Letter letter;

  /// Semitones of alteration: -2 double flat, -1 flat, 0 natural, 1 sharp, 2
  /// double sharp.
  final int accidental;

  /// Position within the octave, 0 for C through 11 for B.
  int get pitchClass => (letter.semitones + accidental) % 12;

  String get accidentalSymbol {
    if (accidental == 0) return '';
    return (accidental < 0 ? 'b' : '#') * accidental.abs();
  }

  String get name => '${letter.name}$accidentalSymbol';

  /// Respells this note as the nearest name with at most one accidental,
  /// preferring sharps unless [preferFlats] is set.
  Note simplified({bool preferFlats = false}) {
    final List<Note> candidates = preferFlats ? _flatSpellings : _sharpSpellings;
    return candidates[pitchClass];
  }

  @override
  int compareTo(Note other) => pitchClass.compareTo(other.pitchClass);

  @override
  bool operator ==(Object other) =>
      other is Note &&
      other.letter == letter &&
      other.accidental == accidental;

  @override
  int get hashCode => Object.hash(letter, accidental);

  @override
  String toString() => name;

  /// Parses a note name such as `C`, `F#`, `Bb` or `Bbb`.
  static Note parse(String text) {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw FormatException('Empty note name', text);
    }
    final int letterIndex = _letterNames.indexOf(trimmed[0].toUpperCase());
    if (letterIndex < 0) {
      throw FormatException('Unknown note letter "${trimmed[0]}"', text);
    }
    int accidental = 0;
    for (final String symbol in trimmed.substring(1).split('')) {
      switch (symbol) {
        case '#':
        case '\u266f':
          accidental += 1;
        case 'b':
        case 'B':
        case '\u266d':
          accidental -= 1;
        default:
          throw FormatException('Unknown accidental "$symbol"', text);
      }
    }
    return Note(Letter.values[letterIndex], accidental);
  }
}

const List<Note> _sharpSpellings = <Note>[
  Note(Letter.c),
  Note(Letter.c, 1),
  Note(Letter.d),
  Note(Letter.d, 1),
  Note(Letter.e),
  Note(Letter.f),
  Note(Letter.f, 1),
  Note(Letter.g),
  Note(Letter.g, 1),
  Note(Letter.a),
  Note(Letter.a, 1),
  Note(Letter.b),
];

const List<Note> _flatSpellings = <Note>[
  Note(Letter.c),
  Note(Letter.d, -1),
  Note(Letter.d),
  Note(Letter.e, -1),
  Note(Letter.e),
  Note(Letter.f),
  Note(Letter.g, -1),
  Note(Letter.g),
  Note(Letter.a, -1),
  Note(Letter.a),
  Note(Letter.b, -1),
  Note(Letter.b),
];

/// The twelve root notes offered in the picker, spelled the way guitarists
/// usually name keys.
const List<Note> rootNoteChoices = <Note>[
  Note(Letter.c),
  Note(Letter.c, 1),
  Note(Letter.d),
  Note(Letter.e, -1),
  Note(Letter.e),
  Note(Letter.f),
  Note(Letter.f, 1),
  Note(Letter.g),
  Note(Letter.a, -1),
  Note(Letter.a),
  Note(Letter.b, -1),
  Note(Letter.b),
];

/// A note at a specific octave, using scientific pitch notation where middle C
/// is C4.
class Pitch {
  const Pitch(this.note, this.octave);

  final Note note;
  final int octave;

  /// MIDI note number, where C4 is 60.
  int get midi => (octave + 1) * 12 + note.letter.semitones + note.accidental;

  int get pitchClass => note.pitchClass;

  /// The pitch [semitones] higher, spelled with sharps.
  Pitch transpose(int semitones) => fromMidi(midi + semitones);

  static Pitch fromMidi(int midi, {bool preferFlats = false}) {
    final List<Note> spellings = preferFlats ? _flatSpellings : _sharpSpellings;
    final Note note = spellings[midi % 12];
    // The octave turns over at C, so derive it from the MIDI number directly.
    return Pitch(note, (midi ~/ 12) - 1);
  }

  /// Parses a pitch such as `E2`, `F#3` or `Bb4`.
  static Pitch parse(String text) {
    final RegExpMatch? match =
        RegExp(r'^([A-Ga-g][#b\u266f\u266d]*)(-?\d+)$').firstMatch(text.trim());
    if (match == null) {
      throw FormatException('Unrecognized pitch', text);
    }
    return Pitch(Note.parse(match.group(1)!), int.parse(match.group(2)!));
  }

  @override
  bool operator ==(Object other) =>
      other is Pitch && other.note == note && other.octave == octave;

  @override
  int get hashCode => Object.hash(note, octave);

  @override
  String toString() => '${note.name}$octave';
}
