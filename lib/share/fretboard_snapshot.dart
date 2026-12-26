import '../music/music.dart';
import '../state/fretboard_controller.dart';
import '../state/sketch.dart';

/// The choices that decide what both people see on the neck.
class FretboardSnapshot {
  const FretboardSnapshot({
    required this.rootLetter,
    required this.rootAccidental,
    required this.mode,
    required this.scaleName,
    required this.chordName,
    required this.inversion,
    required this.cagedLetter,
    required this.tuningName,
    required this.leftHanded,
    required this.fretCount,
    required this.focusedString,
    required this.focusedFret,
    required this.selectedPositions,
    required this.strokes,
  });

  factory FretboardSnapshot.fromController(FretboardController controller) {
    final FretboardNote? focused = controller.focusedNote;
    return FretboardSnapshot(
      rootLetter: controller.root.letter.index,
      rootAccidental: controller.root.accidental,
      mode: controller.mode.name,
      scaleName: controller.scale.name,
      chordName: controller.chord.name,
      inversion: controller.inversion,
      cagedLetter: controller.caged?.letter,
      tuningName: controller.tuning.name,
      leftHanded: controller.leftHanded,
      fretCount: controller.fretCount,
      focusedString: focused?.stringIndex,
      focusedFret: focused?.fret,
      selectedPositions: <(int, int)>[
        for (final FretboardNote note in controller.selectedNotes)
          (note.stringIndex, note.fret),
      ],
      strokes: copyStrokes(controller.strokes),
    );
  }

  factory FretboardSnapshot.fromJson(Map<String, Object?> json) {
    return FretboardSnapshot(
      rootLetter: json['rootLetter']! as int,
      rootAccidental: json['rootAccidental']! as int,
      mode: json['mode']! as String,
      scaleName: json['scaleName']! as String,
      chordName: json['chordName']! as String,
      inversion: json['inversion']! as int,
      cagedLetter: json['cagedLetter'] as String?,
      tuningName: json['tuningName']! as String,
      leftHanded: json['leftHanded']! as bool,
      fretCount: json['fretCount']! as int,
      focusedString: json['focusedString'] as int?,
      focusedFret: json['focusedFret'] as int?,
      selectedPositions: _positionsFromJson(json['selected']),
      strokes: _strokesFromJson(json['strokes']),
    );
  }

  final int rootLetter;
  final int rootAccidental;
  final String mode;
  final String scaleName;
  final String chordName;
  final int inversion;
  final String? cagedLetter;
  final String tuningName;
  final bool leftHanded;
  final int fretCount;
  final int? focusedString;
  final int? focusedFret;
  final List<(int, int)> selectedPositions;
  final List<SketchStroke> strokes;

  Map<String, Object?> toJson() => <String, Object?>{
    'rootLetter': rootLetter,
    'rootAccidental': rootAccidental,
    'mode': mode,
    'scaleName': scaleName,
    'chordName': chordName,
    'inversion': inversion,
    'cagedLetter': cagedLetter,
    'tuningName': tuningName,
    'leftHanded': leftHanded,
    'fretCount': fretCount,
    'focusedString': focusedString,
    'focusedFret': focusedFret,
    'selected': <Map<String, int>>[
      for (final (int stringIndex, int fret) in selectedPositions)
        <String, int>{'string': stringIndex, 'fret': fret},
    ],
    'strokes': <Map<String, Object?>>[
      for (final SketchStroke stroke in strokes) stroke.toJson(),
    ],
  };

  /// Writes this snapshot onto [controller]. Unknown names are ignored so a
  /// bad message cannot crash the other screen.
  bool applyTo(FretboardController controller) {
    if (rootLetter < 0 || rootLetter >= Letter.values.length) return false;

    final SelectionMode? nextMode = _modeNamed(mode);
    final ScaleType? nextScale = _scaleNamed(scaleName);
    final ChordType? nextChord = _chordNamed(chordName);
    final Tuning? nextTuning = _tuningNamed(tuningName);
    if (nextMode == null ||
        nextScale == null ||
        nextChord == null ||
        nextTuning == null) {
      return false;
    }

    CagedShape? nextCaged;
    if (cagedLetter != null) {
      nextCaged = _cagedNamed(cagedLetter!);
      if (nextCaged == null) return false;
    }

    controller.applySharedState(
      root: Note(Letter.values[rootLetter], rootAccidental),
      mode: nextMode,
      scale: nextScale,
      chord: nextChord,
      inversion: inversion,
      caged: nextCaged,
      tuning: nextTuning,
      leftHanded: leftHanded,
      fretCount: fretCount,
      focusedString: focusedString,
      focusedFret: focusedFret,
      selectedPositions: selectedPositions,
      strokes: strokes,
    );
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is FretboardSnapshot &&
      other.rootLetter == rootLetter &&
      other.rootAccidental == rootAccidental &&
      other.mode == mode &&
      other.scaleName == scaleName &&
      other.chordName == chordName &&
      other.inversion == inversion &&
      other.cagedLetter == cagedLetter &&
      other.tuningName == tuningName &&
      other.leftHanded == leftHanded &&
      other.fretCount == fretCount &&
      other.focusedString == focusedString &&
      other.focusedFret == focusedFret &&
      _samePositions(other.selectedPositions, selectedPositions) &&
      sameStrokes(other.strokes, strokes);

  @override
  int get hashCode => Object.hash(
    rootLetter,
    rootAccidental,
    mode,
    scaleName,
    chordName,
    inversion,
    cagedLetter,
    tuningName,
    leftHanded,
    fretCount,
    focusedString,
    focusedFret,
    Object.hashAll(selectedPositions),
    Object.hashAll(strokes),
  );
}

SelectionMode? _modeNamed(String name) {
  for (final SelectionMode mode in SelectionMode.values) {
    if (mode.name == name) return mode;
  }
  return null;
}

ScaleType? _scaleNamed(String name) {
  for (final ScaleType scale in allScaleTypes) {
    if (scale.name == name) return scale;
  }
  return null;
}

ChordType? _chordNamed(String name) {
  for (final ChordType chord in allChordTypes) {
    if (chord.name == name) return chord;
  }
  return null;
}

Tuning? _tuningNamed(String name) {
  for (final Tuning tuning in allTunings) {
    if (tuning.name == name) return tuning;
  }
  return null;
}

List<(int, int)> _positionsFromJson(Object? raw) {
  if (raw is! List) return const <(int, int)>[];
  return <(int, int)>[
    for (final Object? item in raw)
      if (item is Map && item['string'] is int && item['fret'] is int)
        (item['string']! as int, item['fret']! as int),
  ];
}

bool _samePositions(List<(int, int)> a, List<(int, int)> b) {
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

List<SketchStroke> _strokesFromJson(Object? raw) {
  if (raw is! List) return const <SketchStroke>[];
  return <SketchStroke>[
    for (final Object? item in raw)
      if (item is Map) SketchStroke.fromJson(item.cast<String, Object?>()),
  ];
}

CagedShape? _cagedNamed(String letter) {
  for (final CagedShape shape in allCagedShapes) {
    if (shape.letter == letter) return shape;
  }
  return null;
}
