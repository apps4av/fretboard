import 'chord.dart';
import 'degree.dart';
import 'note.dart';
import 'scale.dart';

/// The twelve chromatic degrees, used when every note on the neck is shown.
const List<Degree> chromaticDegrees = <Degree>[
  Degree(1),
  Degree(2, -1),
  Degree(2),
  Degree(3, -1),
  Degree(3),
  Degree(4),
  Degree(5, -1),
  Degree(5),
  Degree(6, -1),
  Degree(6),
  Degree(7, -1),
  Degree(7),
];

/// The notes currently highlighted on the fretboard: a root plus the degrees
/// of the chosen scale, chord, or the full chromatic set.
class NoteSet {
  NoteSet({
    required this.root,
    required List<Degree> degrees,
    required this.name,
    required this.kindLabel,
    this.inversion = 0,
    this.bassPitchClass,
  }) : degrees = List<Degree>.unmodifiable(degrees),
       _degreeByPitchClass = _indexByPitchClass(root, degrees);

  /// The scale, chord, or notes root, spelled as the user picked it.
  final Note root;

  final List<Degree> degrees;

  /// Full name shown in the header, such as `A Minor Pentatonic`, `Am7` or
  /// `A Notes`.
  final String name;

  /// `Scale`, `Chord` or `Notes`, for labelling the header.
  final String kindLabel;

  /// Chord inversion, 0 for root position. Always 0 for scales and notes.
  final int inversion;

  /// Pitch class of the bass note when a chord is inverted, otherwise null.
  final int? bassPitchClass;

  final Map<int, Degree> _degreeByPitchClass;

  /// Whether [pitchClass] is the inverted bass, and not the root.
  bool isBass(int pitchClass) =>
      bassPitchClass != null &&
      bassPitchClass != root.pitchClass &&
      pitchClass % 12 == bassPitchClass;

  factory NoteSet.scale(Note root, ScaleType scale) => NoteSet(
    root: root,
    degrees: scale.degrees,
    name: '${root.name} ${scale.compactName}',
    kindLabel: 'Scale',
  );

  factory NoteSet.chord(Note root, ChordType chord, {int inversion = 0}) {
    final int resolved = inversion.clamp(0, chord.maxInversion);
    final Degree bass = chord.bassDegree(resolved);
    final Note bassNote = bass.spellFrom(root).simplified();
    final String baseName = '${root.name}${chord.symbol}';
    return NoteSet(
      root: root,
      degrees: chord.degrees,
      name: resolved == 0 ? baseName : '$baseName/${bassNote.name}',
      kindLabel: 'Chord',
      inversion: resolved,
      bassPitchClass: resolved == 0 ? null : bassNote.pitchClass,
    );
  }

  /// Every pitch class, spelled from [root] so the labels follow the key.
  factory NoteSet.notes(Note root) => NoteSet(
    root: root,
    degrees: chromaticDegrees,
    name: '${root.name} Notes',
    kindLabel: 'Notes',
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
    return degree.spellFrom(root).simplified();
  }

  /// The notes of the set, starting from the root or from the inverted bass.
  List<Note> get notes {
    final List<Note> spelled = degrees
        .map((Degree degree) => degree.spellFrom(root).simplified())
        .toList(growable: false);
    if (inversion == 0 || inversion >= spelled.length) return spelled;
    return <Note>[
      ...spelled.sublist(inversion),
      ...spelled.sublist(0, inversion),
    ];
  }

  /// The note names of the set, such as `A C D E G`.
  String get noteSummary => notes.map((Note note) => note.name).join(' ');

  /// The degree labels of the set, such as `1 b3 4 5 b7`.
  String get degreeSummary =>
      degrees.map((Degree degree) => degree.label).join(' ');
}
