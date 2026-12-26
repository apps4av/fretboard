import 'note.dart';
import 'tuning.dart';

/// A closed fret range on the neck, inclusive of both ends.
class FretWindow {
  const FretWindow(this.start, this.end);

  final int start;
  final int end;

  bool contains(int fret) => fret >= start && fret <= end;

  @override
  bool operator ==(Object other) =>
      other is FretWindow && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '$start–$end';
}

/// One of the five CAGED chord shapes, defined by the open form it comes from.
///
/// The windows are measured from the shape's root on its home string, so the
/// same offsets keep working when the tuning changes.
enum CagedShape {
  c(
    letter: 'C',
    rootString: 1,
    startOffset: -3,
    endOffset: 0,
    barreOffset: 0,
    barreFromString: 3,
    barreToString: 5,
    mutedStrings: 0x01,
  ),
  a(
    letter: 'A',
    rootString: 1,
    startOffset: 0,
    endOffset: 2,
    barreOffset: 0,
    barreFromString: 1,
    barreToString: 5,
    mutedStrings: 0x01,
  ),
  g(
    letter: 'G',
    rootString: 0,
    startOffset: -3,
    endOffset: 0,
    barreOffset: 0,
    barreFromString: 2,
    barreToString: 4,
    mutedStrings: 0,
  ),
  e(
    letter: 'E',
    rootString: 0,
    startOffset: 0,
    endOffset: 2,
    barreOffset: 0,
    barreFromString: 0,
    barreToString: 5,
    mutedStrings: 0,
  ),
  d(
    letter: 'D',
    rootString: 2,
    startOffset: 0,
    endOffset: 3,
    barreOffset: 0,
    barreFromString: 2,
    barreToString: 5,
    mutedStrings: 0x03,
  );

  const CagedShape({
    required this.letter,
    required this.rootString,
    required this.startOffset,
    required this.endOffset,
    required this.barreOffset,
    required this.barreFromString,
    required this.barreToString,
    required this.mutedStrings,
  });

  /// `C`, `A`, `G`, `E` or `D`.
  final String letter;

  /// String the shape's root sits on, 0 for the lowest-sounding string.
  final int rootString;

  /// Frets from the root to the lowest fret of the shape. Negative when the
  /// shape reaches back towards the nut, as the C and G shapes do.
  final int startOffset;

  /// Frets from the root to the highest fret of the shape.
  final int endOffset;

  /// Frets from the window start to the barre. Each shape barres at the
  /// fret the index finger takes, which is the lowest fret of the window.
  final int barreOffset;

  /// Lowest-sounding string the barre covers, 0 for the 6th string.
  final int barreFromString;

  /// Highest-sounding string the barre covers, 5 for the 1st string.
  final int barreToString;

  /// Bit mask of strings this shape does not strum, bit 0 for the 6th string.
  /// C and A mute the low E; D mutes the low E and the A.
  final int mutedStrings;

  /// Whether [stringIndex] is left unplayed in this shape.
  bool mutesString(int stringIndex) =>
      stringIndex >= 0 &&
      stringIndex < 6 &&
      (mutedStrings & (1 << stringIndex)) != 0;

  String get name => '$letter shape';

  /// Every place this shape sits for [root] on [tuning], including octave
  /// repeats that still fall on a neck of [fretCount] frets.
  List<FretWindow> windowsFor({
    required Note root,
    required Tuning tuning,
    required int fretCount,
  }) {
    if (rootString >= tuning.stringCount) return const <FretWindow>[];

    final int? rootFret = _rootFret(root, tuning);
    if (rootFret == null) return const <FretWindow>[];

    int start = rootFret + startOffset;
    int end = rootFret + endOffset;
    while (start < 0) {
      start += 12;
      end += 12;
    }

    final List<FretWindow> windows = <FretWindow>[];
    while (start <= fretCount) {
      windows.add(FretWindow(start, end));
      start += 12;
      end += 12;
    }
    return windows;
  }

  /// Frets where the index finger barres this shape. Open positions use the
  /// nut instead, so they are omitted.
  List<int> barreFretsFor({
    required Note root,
    required Tuning tuning,
    required int fretCount,
  }) {
    final List<int> frets = <int>[];
    for (final FretWindow window in windowsFor(
      root: root,
      tuning: tuning,
      fretCount: fretCount,
    )) {
      if (window.start <= 0) continue;
      final int barre = window.start + barreOffset;
      if (barre >= 1 && barre <= fretCount) frets.add(barre);
    }
    return frets;
  }

  /// Lowest fret on the shape's home string that sounds [root], within one
  /// octave of the nut.
  int? _rootFret(Note root, Tuning tuning) {
    for (int fret = 0; fret < 12; fret++) {
      if (tuning.pitchAt(rootString, fret).pitchClass == root.pitchClass) {
        return fret;
      }
    }
    return null;
  }
}

/// The five CAGED shapes in the order they are named.
const List<CagedShape> allCagedShapes = CagedShape.values;

/// Human-readable span of [window] on a neck of [fretCount] frets, such as
/// `frets 5–7` or `fret 12`.
String fretWindowLabel(FretWindow window, int fretCount) {
  final int start = window.start.clamp(0, fretCount);
  final int end = window.end.clamp(0, fretCount);
  if (start == end) return 'fret $start';
  return 'frets $start–$end';
}

/// Where the windows sit and where to barre, such as `frets 5–7 · barre fret 5`.
String cagedPositionSummary({
  required CagedShape shape,
  required Note root,
  required Tuning tuning,
  required int fretCount,
}) {
  final List<FretWindow> windows = shape
      .windowsFor(root: root, tuning: tuning, fretCount: fretCount)
      .where((FretWindow window) => window.start <= fretCount)
      .toList();
  if (windows.isEmpty) return 'No window on this neck';

  final String spans = windows
      .map((FretWindow window) => fretWindowLabel(window, fretCount))
      .join('  ·  ');
  final List<int> barres = shape.barreFretsFor(
    root: root,
    tuning: tuning,
    fretCount: fretCount,
  );
  if (barres.isEmpty) return '$spans  ·  open shape';
  if (barres.length == 1) return '$spans  ·  barre fret ${barres.first}';
  return '$spans  ·  barre frets ${barres.join(', ')}';
}

/// Whether [fret] falls inside any of [windows]. A null list means every fret
/// is in play.
bool fretInWindows(int fret, List<FretWindow>? windows) {
  if (windows == null) return true;
  for (final FretWindow window in windows) {
    if (window.contains(fret)) return true;
  }
  return false;
}

/// The CAGED shape that sits closest to the nut for [root].
///
/// Open chords use this shape: A major is the A shape, D major is the D shape,
/// and F major is the E shape barred at the first fret.
CagedShape? homeCagedShape({
  required Note root,
  required Tuning tuning,
  required int fretCount,
}) {
  CagedShape? best;
  int bestStart = 1 << 20;
  for (final CagedShape shape in allCagedShapes) {
    final List<FretWindow> windows = shape.windowsFor(
      root: root,
      tuning: tuning,
      fretCount: fretCount,
    );
    if (windows.isEmpty) continue;
    final int start = windows.first.start;
    if (start < bestStart) {
      bestStart = start;
      best = shape;
    }
  }
  return best;
}
