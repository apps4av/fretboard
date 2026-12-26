import 'note.dart';

/// Semitones above the root for each unaltered degree of the major scale,
/// including the compound degrees used by extended chords.
const Map<int, int> _majorScaleSemitones = <int, int>{
  1: 0,
  2: 2,
  3: 4,
  4: 5,
  5: 7,
  6: 9,
  7: 11,
  9: 14,
  11: 17,
  13: 21,
};

/// A scale degree or chord tone, such as `1`, `b3`, `#4` or `bb7`.
///
/// Degrees carry both a number and an alteration so that a note can be both
/// measured in semitones and spelled with the right letter: the b3 of A is C,
/// while its #2 is B#, and the two are the same pitch.
class Degree {
  const Degree(this.number, [this.alteration = 0]);

  /// Degree number, 1 through 7 for simple degrees and 9, 11 or 13 for
  /// compound ones.
  final int number;

  /// Semitones of alteration applied to the major-scale form of [number].
  final int alteration;

  /// Semitones above the root, which may exceed an octave for compound
  /// degrees.
  int get semitonesFromRoot {
    final int base =
        _majorScaleSemitones[number] ??
        (throw ArgumentError.value(number, 'number', 'Unsupported degree'));
    return base + alteration;
  }

  /// Position of this degree within a single octave, 0 through 11.
  int get pitchClassOffset => semitonesFromRoot % 12;

  /// Number of letter names above the root, so that a 3rd is two letters up.
  int get letterSteps => (number - 1) % 7;

  String get label {
    if (alteration == 0) return '$number';
    final String symbol = (alteration < 0 ? 'b' : '#') * alteration.abs();
    return '$symbol$number';
  }

  /// Spells this degree above [root], choosing the accidental that makes the
  /// letter land on the right pitch.
  Note spellFrom(Note root) {
    final Letter letter = root.letter.transposeLetters(letterSteps);
    final int target = (root.pitchClass + pitchClassOffset) % 12;
    int difference = (target - letter.semitones) % 12;
    if (difference > 6) difference -= 12;
    return Note(letter, difference);
  }

  @override
  bool operator ==(Object other) =>
      other is Degree &&
      other.number == number &&
      other.alteration == alteration;

  @override
  int get hashCode => Object.hash(number, alteration);

  @override
  String toString() => label;
}
