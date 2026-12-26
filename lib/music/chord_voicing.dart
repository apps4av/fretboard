import 'caged.dart';
import 'chord.dart';
import 'note.dart';
import 'tuning.dart';

/// A six-string guitar voicing, lowest string first. Null means the string is
/// muted.
class ChordVoicing {
  const ChordVoicing(this.frets);

  final List<int?> frets;

  /// `x` when the string is muted, `0` when it is played open, otherwise null.
  String? markerFor(int string) {
    if (string < 0 || string >= frets.length) return null;
    final int? fret = frets[string];
    if (fret == null) return 'x';
    if (fret == 0) return '0';
    return null;
  }

  bool mutesString(int string) =>
      string >= 0 && string < frets.length && frets[string] == null;
}

/// Builds the voicing whose `x` and `0` markers belong on the neck.
///
/// [shape] is the CAGED form being shown. Open-position templates are shifted
/// with that shape, then frets that are no longer chord tones are moved.
ChordVoicing chordVoicingFor({
  required Note root,
  required ChordType chord,
  required CagedShape shape,
  required Tuning tuning,
  required int fretCount,
  int inversion = 0,
}) {
  final List<FretWindow> windows = shape.windowsFor(
    root: root,
    tuning: tuning,
    fretCount: fretCount,
  );
  final int shift = windows.isEmpty ? 0 : windows.first.start;
  final List<int?>? special = _specialVoicing(
    root: root,
    chord: chord,
    shape: shape,
    tuning: tuning,
  );
  final List<int?> template = special ?? _templateFor(shape, chord);
  final int appliedShift = special == null ? shift : 0;
  final List<int?> frets = <int?>[
    for (final int? fret in template)
      fret == null ? null : (fret + appliedShift).clamp(0, fretCount),
  ];

  _fitToChord(
    frets: frets,
    root: root,
    chord: chord,
    tuning: tuning,
    fretCount: fretCount,
    window: windows.isEmpty ? null : windows.first,
  );

  if (identical(chord, powerChord) || chord.symbol == '5') {
    _mutePowerChordExtras(frets, root, tuning);
  }

  if (inversion > 0) {
    _placeBass(
      frets: frets,
      bassPitchClass: chord.bassDegree(inversion).spellFrom(root).pitchClass,
      chord: chord,
      root: root,
      tuning: tuning,
      fretCount: fretCount,
    );
  }

  return ChordVoicing(List<int?>.unmodifiable(frets));
}

List<int?> _templateFor(CagedShape shape, ChordType chord) {
  final Map<CagedShape, List<int?>> table =
      _templates[chord.symbol] ??
      (chord.degrees.any(
            (degree) => degree.number == 3 && degree.alteration < 0,
          )
          ? _templates['m']!
          : _templates['']!);
  return List<int?>.of(table[shape]!);
}

/// Open-position fingerings, low E first. `-1` is stored as null after parse.
const Map<String, Map<CagedShape, List<int?>>> _templates =
    <String, Map<CagedShape, List<int?>>>{
      '': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 2, 0, 1, 0],
        CagedShape.a: <int?>[null, 0, 2, 2, 2, 0],
        CagedShape.g: <int?>[3, 2, 0, 0, 0, 3],
        CagedShape.e: <int?>[0, 2, 2, 1, 0, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 3, 2],
      },
      'm': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 1, 0, 1, 3],
        CagedShape.a: <int?>[null, 0, 2, 2, 1, 0],
        CagedShape.g: <int?>[3, 1, 0, 0, 3, 3],
        CagedShape.e: <int?>[0, 2, 2, 0, 0, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 3, 1],
      },
      '7': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 2, 3, 1, 0],
        CagedShape.a: <int?>[null, 0, 2, 0, 2, 0],
        CagedShape.g: <int?>[3, 2, 0, 0, 0, 1],
        CagedShape.e: <int?>[0, 2, 0, 1, 0, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 1, 2],
      },
      'maj7': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 2, 0, 0, 0],
        CagedShape.a: <int?>[null, 0, 2, 1, 2, 0],
        CagedShape.g: <int?>[3, 2, 0, 0, 0, 2],
        CagedShape.e: <int?>[0, 2, 1, 1, 0, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 2, 2],
      },
      'm7': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 1, 3, 1, 3],
        CagedShape.a: <int?>[null, 0, 2, 0, 1, 0],
        CagedShape.g: <int?>[3, 1, 0, 0, 3, 1],
        CagedShape.e: <int?>[0, 2, 0, 0, 0, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 1, 1],
      },
      'sus2': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 0, 0, 1, 3],
        CagedShape.a: <int?>[null, 0, 2, 2, 0, 0],
        CagedShape.g: <int?>[3, 0, 0, 0, 3, 3],
        CagedShape.e: <int?>[0, 2, 4, 4, 0, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 3, 0],
      },
      'sus4': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 3, 0, 1, 1],
        CagedShape.a: <int?>[null, 0, 2, 2, 3, 0],
        CagedShape.g: <int?>[3, 3, 0, 0, 1, 3],
        CagedShape.e: <int?>[0, 2, 2, 2, 0, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 3, 3],
      },
      '5': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 5, 5, null, null],
        CagedShape.a: <int?>[null, 0, 2, 2, null, null],
        CagedShape.g: <int?>[3, 5, 5, null, null, null],
        CagedShape.e: <int?>[0, 2, 2, null, null, null],
        CagedShape.d: <int?>[null, null, 0, 2, 3, null],
      },
      '6': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 2, 2, 1, 0],
        CagedShape.a: <int?>[null, 0, 2, 2, 2, 2],
        CagedShape.g: <int?>[3, 2, 0, 0, 0, 0],
        CagedShape.e: <int?>[0, 2, 2, 1, 2, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 0, 2],
      },
      'm6': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 1, 2, 1, 3],
        CagedShape.a: <int?>[null, 0, 2, 2, 1, 2],
        CagedShape.g: <int?>[3, 1, 0, 0, 3, 0],
        CagedShape.e: <int?>[0, 2, 2, 0, 2, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 0, 1],
      },
      'add9': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 2, 0, 3, 0],
        CagedShape.a: <int?>[null, 0, 2, 4, 2, 0],
        CagedShape.g: <int?>[3, 2, 0, 2, 0, 3],
        CagedShape.e: <int?>[0, 2, 4, 1, 0, 0],
        CagedShape.d: <int?>[null, 5, 4, 2, 3, 0],
      },
      'mMaj7': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 1, 4, 1, 3],
        CagedShape.a: <int?>[null, 0, 2, 1, 1, 0],
        CagedShape.g: <int?>[3, 1, 0, 0, 3, 2],
        CagedShape.e: <int?>[0, 2, 1, 0, 0, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 2, 1],
      },
      '9': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 2, 3, 3, 0],
        CagedShape.a: <int?>[null, 0, 2, 4, 2, 3],
        CagedShape.g: <int?>[3, 2, 0, 2, 0, 1],
        CagedShape.e: <int?>[0, 2, 0, 1, 0, 2],
        CagedShape.d: <int?>[null, null, 0, 2, 1, 0],
      },
      'maj9': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 2, 4, 3, 0],
        CagedShape.a: <int?>[null, 0, 2, 1, 0, 0],
        CagedShape.g: <int?>[3, 2, 0, 2, 0, 2],
        CagedShape.e: <int?>[0, 2, 1, 1, 0, 2],
        CagedShape.d: <int?>[null, null, 0, 2, 2, 0],
      },
      'm9': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 1, 3, 3, 3],
        CagedShape.a: <int?>[null, 0, 2, 4, 1, 3],
        CagedShape.g: <int?>[3, 1, 0, 3, 3, 1],
        CagedShape.e: <int?>[0, 2, 0, 0, 0, 2],
        CagedShape.d: <int?>[null, null, 0, 2, 1, 0],
      },
      '7#9': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 2, 3, 4, 3],
        CagedShape.a: <int?>[null, 0, 2, 3, 2, 3],
        CagedShape.g: <int?>[3, 2, 0, 3, 0, 1],
        CagedShape.e: <int?>[0, 2, 0, 1, 3, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 1, 3],
      },
      '7b9': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 2, 3, 2, 3],
        CagedShape.a: <int?>[null, 0, 2, 3, 2, 3],
        CagedShape.g: <int?>[3, 2, 0, 1, 0, 1],
        CagedShape.e: <int?>[0, 2, 0, 1, 3, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 1, 3],
      },
      '7sus4': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 3, 3, 1, 1],
        CagedShape.a: <int?>[null, 0, 2, 0, 3, 0],
        CagedShape.g: <int?>[3, 3, 0, 0, 1, 1],
        CagedShape.e: <int?>[0, 2, 0, 2, 0, 0],
        CagedShape.d: <int?>[null, null, 0, 2, 1, 3],
      },
      'dim': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 4, 2, 4, null],
        CagedShape.a: <int?>[null, 0, 1, 2, 1, null],
        CagedShape.g: <int?>[3, null, 2, 3, 2, 3],
        CagedShape.e: <int?>[null, null, 2, 3, 2, 3],
        CagedShape.d: <int?>[null, null, 0, 1, 3, 1],
      },
      'dim7': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 4, 2, 4, 2],
        CagedShape.a: <int?>[null, 0, 1, 2, 1, 2],
        CagedShape.g: <int?>[3, null, 2, 3, 2, 3],
        CagedShape.e: <int?>[null, null, 2, 3, 2, 3],
        CagedShape.d: <int?>[null, null, 0, 1, 0, 1],
      },
      'm7b5': <CagedShape, List<int?>>{
        CagedShape.c: <int?>[null, 3, 4, 3, 4, null],
        CagedShape.a: <int?>[null, 0, 1, 2, 1, 3],
        CagedShape.g: <int?>[3, null, 3, 3, 2, null],
        CagedShape.e: <int?>[0, 1, 2, 0, 3, 0],
        CagedShape.d: <int?>[null, null, 0, 1, 1, 1],
      },
    };

List<int?>? _specialVoicing({
  required Note root,
  required ChordType chord,
  required CagedShape shape,
  required Tuning tuning,
}) {
  if (tuning.name != standardTuning.name) return null;
  if (shape == CagedShape.a &&
      root.pitchClass == 11 &&
      identical(chord, dominantSeventh)) {
    return <int?>[null, 2, 1, 2, 0, 2];
  }
  return null;
}

bool _isChordTone(int pitchClass, Note root, ChordType chord) {
  for (final degree in chord.degrees) {
    if ((root.pitchClass + degree.pitchClassOffset) % 12 == pitchClass % 12) {
      return true;
    }
  }
  return false;
}

void _fitToChord({
  required List<int?> frets,
  required Note root,
  required ChordType chord,
  required Tuning tuning,
  required int fretCount,
  required FretWindow? window,
}) {
  for (int string = 0; string < frets.length; string++) {
    final int? fret = frets[string];
    if (fret == null) continue;
    if (_isChordTone(tuning.pitchAt(string, fret).pitchClass, root, chord)) {
      continue;
    }
    final int? replacement = _nearestChordFret(
      string: string,
      around: fret,
      root: root,
      chord: chord,
      tuning: tuning,
      fretCount: fretCount,
      window: window,
    );
    frets[string] = replacement;
  }
}

int? _nearestChordFret({
  required int string,
  required int around,
  required Note root,
  required ChordType chord,
  required Tuning tuning,
  required int fretCount,
  required FretWindow? window,
}) {
  final int lo = window == null ? 0 : (window.start - 1).clamp(0, fretCount);
  final int hi = window == null
      ? fretCount
      : (window.end + 2).clamp(0, fretCount);
  int? best;
  int bestDistance = 1 << 20;
  for (int fret = lo; fret <= hi; fret++) {
    if (!_isChordTone(tuning.pitchAt(string, fret).pitchClass, root, chord)) {
      continue;
    }
    final int distance = (fret - around).abs();
    if (distance < bestDistance) {
      best = fret;
      bestDistance = distance;
    }
  }
  if (best != null) return best;
  for (int fret = 0; fret <= fretCount; fret++) {
    if (_isChordTone(tuning.pitchAt(string, fret).pitchClass, root, chord)) {
      return fret;
    }
  }
  return null;
}

void _mutePowerChordExtras(List<int?> frets, Note root, Tuning tuning) {
  int? rootString;
  for (int string = 0; string < frets.length; string++) {
    final int? fret = frets[string];
    if (fret == null) continue;
    if (tuning.pitchAt(string, fret).pitchClass == root.pitchClass) {
      rootString = string;
      break;
    }
  }
  if (rootString == null) return;
  for (int string = rootString + 3; string < frets.length; string++) {
    frets[string] = null;
  }
}

void _placeBass({
  required List<int?> frets,
  required int bassPitchClass,
  required ChordType chord,
  required Note root,
  required Tuning tuning,
  required int fretCount,
}) {
  int? bassString;
  int? bassFret;
  for (int string = 0; string < frets.length; string++) {
    for (int fret = 0; fret <= 5 && fret <= fretCount; fret++) {
      if (tuning.pitchAt(string, fret).pitchClass != bassPitchClass) continue;
      bassString = string;
      bassFret = fret;
      break;
    }
    if (bassString != null) break;
  }
  if (bassString == null || bassFret == null) return;

  for (int string = 0; string < bassString; string++) {
    frets[string] = null;
  }
  frets[bassString] = bassFret;
  for (int string = bassString + 1; string < frets.length; string++) {
    final int? fret = frets[string];
    if (fret == null) continue;
    if (_isChordTone(tuning.pitchAt(string, fret).pitchClass, root, chord)) {
      continue;
    }
    frets[string] = _nearestChordFret(
      string: string,
      around: fret,
      root: root,
      chord: chord,
      tuning: tuning,
      fretCount: fretCount,
      window: null,
    );
  }
}
