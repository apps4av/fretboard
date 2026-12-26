import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/music/music.dart';
import 'package:fretboard/widgets/fretboard_painter.dart';

void main() {
  test('coloring starts at the first fret when every shape is showing', () {
    expect(firstColoredFret(windows: null, barreFrets: const <int>[]), 1);
  });

  test('an open CAGED shape still colors from the first fret', () {
    expect(
      firstColoredFret(
        windows: const <FretWindow>[FretWindow(0, 3)],
        barreFrets: const <int>[12],
      ),
      1,
    );
  });

  test('a movable CAGED shape colors from its barre', () {
    expect(
      firstColoredFret(
        windows: const <FretWindow>[FretWindow(5, 7), FretWindow(17, 19)],
        barreFrets: const <int>[5, 17],
      ),
      5,
    );
  });

  test('chord tones before the barre are hidden', () {
    expect(
      chordHiddenBeforeBarre(
        chordMode: true,
        inChord: true,
        fret: 9,
        windows: const <FretWindow>[FretWindow(10, 13)],
        barreFrets: const <int>[10],
      ),
      isTrue,
    );
  });

  test('open-string notes stay visible in front of a barre', () {
    expect(
      chordHiddenBeforeBarre(
        chordMode: true,
        inChord: true,
        fret: 0,
        windows: const <FretWindow>[FretWindow(10, 13)],
        barreFrets: const <int>[10],
      ),
      isFalse,
    );
  });

  test('the barre fret and notes behind it stay visible', () {
    expect(
      chordHiddenBeforeBarre(
        chordMode: true,
        inChord: true,
        fret: 10,
        windows: const <FretWindow>[FretWindow(10, 13)],
        barreFrets: const <int>[10],
      ),
      isFalse,
    );
    expect(
      chordHiddenBeforeBarre(
        chordMode: true,
        inChord: true,
        fret: 12,
        windows: const <FretWindow>[FretWindow(10, 13)],
        barreFrets: const <int>[10],
      ),
      isFalse,
    );
  });

  test('open shapes and notes outside the chord are not hidden', () {
    expect(
      chordHiddenBeforeBarre(
        chordMode: true,
        inChord: true,
        fret: 0,
        windows: const <FretWindow>[FretWindow(0, 3), FretWindow(12, 15)],
        barreFrets: const <int>[12],
      ),
      isFalse,
    );
    expect(
      chordHiddenBeforeBarre(
        chordMode: true,
        inChord: true,
        fret: 0,
        windows: null,
        barreFrets: const <int>[],
      ),
      isFalse,
    );
    expect(
      chordHiddenBeforeBarre(
        chordMode: true,
        inChord: false,
        fret: 0,
        windows: const <FretWindow>[FretWindow(10, 13)],
        barreFrets: const <int>[10],
      ),
      isFalse,
    );
    expect(
      chordHiddenBeforeBarre(
        chordMode: false,
        inChord: true,
        fret: 0,
        windows: const <FretWindow>[FretWindow(10, 13)],
        barreFrets: const <int>[10],
      ),
      isFalse,
    );
  });
}
