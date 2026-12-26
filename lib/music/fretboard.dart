import 'degree.dart';
import 'note.dart';
import 'note_set.dart';
import 'tuning.dart';

/// One position on the neck, together with what it sounds and how it relates
/// to the selected note set.
class FretboardNote {
  const FretboardNote({
    required this.stringIndex,
    required this.fret,
    required this.pitch,
    required this.spelledNote,
    this.degree,
    this.isBass = false,
  });

  /// Index into the tuning's strings, 0 for the lowest-sounding string.
  final int stringIndex;

  /// Fret number, with 0 meaning the open string.
  final int fret;

  final Pitch pitch;

  /// The note name to show, spelled for the selected set where it belongs to
  /// one.
  final Note spelledNote;

  /// The degree this position plays within the selected set, or null when the
  /// position is outside the set.
  final Degree? degree;

  bool get isInSet => degree != null;

  /// True when this position sounds the inverted bass of the current chord.
  final bool isBass;

  bool get isRoot =>
      degree != null && degree!.number == 1 && degree!.alteration == 0;

  bool get isOpenString => fret == 0;

  /// The text shown on the dot for the given label style.
  String label(NoteLabel style) => switch (style) {
    NoteLabel.none => '',
    NoteLabel.noteName => spelledNote.name,
    NoteLabel.degree => degree?.label ?? '',
  };

  @override
  String toString() =>
      'string $stringIndex fret $fret: ${pitch.note.name} (${degree?.label ?? '-'})';
}

/// What to write on the highlighted dots.
enum NoteLabel {
  noteName('Notes'),
  degree('Degrees'),
  none('Clean');

  const NoteLabel(this.label);

  final String label;
}

/// Frets that carry a position marker on a standard guitar neck.
const Set<int> singleInlayFrets = <int>{3, 5, 7, 9, 15, 17, 19, 21};

/// Frets that carry a double marker, one octave apart.
const Set<int> doubleInlayFrets = <int>{12, 24};

/// A neck with a tuning and a fret count, which maps a [NoteSet] onto
/// positions.
class Fretboard {
  const Fretboard({required this.tuning, this.fretCount = 15});

  final Tuning tuning;

  /// Number of frets past the nut, so 15 gives frets 0 through 15 — an octave
  /// plus a few frets, enough to see the next CAGED shape start.
  final int fretCount;

  int get stringCount => tuning.stringCount;

  FretboardNote noteAt(int stringIndex, int fret, NoteSet? set) {
    final Pitch pitch = tuning.pitchAt(stringIndex, fret);
    final Degree? degree = set?.degreeFor(pitch.pitchClass);
    return FretboardNote(
      stringIndex: stringIndex,
      fret: fret,
      pitch: pitch,
      spelledNote: set?.noteFor(pitch.pitchClass) ?? pitch.note,
      degree: degree,
      isBass: set?.isBass(pitch.pitchClass) ?? false,
    );
  }

  /// Every position on the neck, including open strings.
  List<FretboardNote> allNotes(NoteSet? set) => <FretboardNote>[
    for (int string = 0; string < stringCount; string++)
      for (int fret = 0; fret <= fretCount; fret++) noteAt(string, fret, set),
  ];

  /// Only the positions that belong to [set].
  List<FretboardNote> notesIn(NoteSet set) => allNotes(
    set,
  ).where((FretboardNote note) => note.isInSet).toList(growable: false);

  /// The lowest fret at or above [minimumFret] where [set]'s root is playable
  /// on the lowest string, which is where a player usually starts a shape.
  int? lowestRootFret(NoteSet set, {int minimumFret = 0}) {
    for (int fret = minimumFret; fret <= fretCount; fret++) {
      if (tuning.pitchAt(0, fret).pitchClass == set.root.pitchClass) {
        return fret;
      }
    }
    return null;
  }
}
