import 'chord.dart';
import 'degree.dart';
import 'note.dart';
import 'scale.dart';

/// The notes currently highlighted on the fretboard: a root plus the degrees
/// of the chosen scale or chord.
class NoteSet {
  NoteSet({
    required this.root,
    required List<Degree> degrees,
    required this.name,
    required this.kindLabel,
  })  : degrees = List<Degree>.unmodifiable(degrees),
        _degreeByPitchClass = _indexByPitchClass(root, degrees);

  /// The scale or chord root, spelled as the user picked it.
  final Note root;

  final List<Degree> degrees;

  /// Full name shown in the header, such as `A Minor Pentatonic` or `Am7`.
  final String name;

  /// Either `Scale` or `Chord`, for labelling the header.
  final String kindLabel;

  final Map<int, Degree> _degreeByPitchClass;

  factory NoteSet.scale(Note root, ScaleType scale) => NoteSet(
        root: root,
        degrees: scale.degrees,
        name: '${root.name} ${scale.compactName}',
        kindLabel: 'Scale',
      );

  factory NoteSet.chord(Note root, ChordType chord) => NoteSet(
        root: root,
        degrees: chord.degrees,
        name: '${root.name}${chord.symbol}',
        kindLabel: 'Chord',
      );

  static Map<int, Degree> _indexByPitchClass(Note root, List<Degree> degrees) {
    final Map<int, Degree> result = <int, Degree>{};
    for (final Degree degree in degrees) {
      result.putIfAbsent(
        (root.pitchClass + degree.pitchClassOffset) % 12,
        () => degree,
      );
    }
    return Map<int, Degree>.unmodifiable(result);
  }

  bool contains(int pitchClass) =>
      _degreeByPitchClass.containsKey(pitchClass % 12);

  /// The degree sounded by [pitchClass], or null when it is outside the set.
  Degree? degreeFor(int pitchClass) => _degreeByPitchClass[pitchClass % 12];

  /// The spelled note for [pitchClass] within this set, falling back to a
  /// sharp spelling for pitches outside it.
  Note noteFor(int pitchClass) {
    final Degree? degree = degreeFor(pitchClass);
    if (degree == null) {
      return Pitch.fromMidi(60 + (pitchClass % 12)).note;
    }
    return degree.spellFrom(root);
  }

  /// The notes of the set in ascending order from the root.
  List<Note> get notes => degrees
      .map((Degree degree) => degree.spellFrom(root))
      .toList(growable: false);

  /// The note names of the set, such as `A C D E G`.
  String get noteSummary => notes.map((Note note) => note.name).join(' ');

  /// The degree labels of the set, such as `1 b3 4 5 b7`.
  String get degreeSummary =>
      degrees.map((Degree degree) => degree.label).join(' ');
}
