import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/widgets/fretboard_geometry.dart';

FretboardGeometry geometryFor({
  Size size = const Size(700, 420),
  bool leftHanded = false,
  int fretCount = 12,
}) => FretboardGeometry(
  size: size,
  stringCount: 6,
  fretCount: fretCount,
  leftHanded: leftHanded,
);

void main() {
  group('fret spacing', () {
    final FretboardGeometry geometry = geometryFor();

    test('the nut is at the start and the last fret at the end', () {
      expect(geometry.fretFraction(0), 0);
      expect(geometry.fretFraction(12), closeTo(1, 1e-9));
    });

    test('frets get closer together up the neck', () {
      double previous = double.infinity;
      for (int fret = 1; fret <= 12; fret++) {
        final double width = geometry.fretBandWidth(fret);
        expect(
          width,
          lessThan(previous),
          reason: 'fret $fret should be narrower than the one below',
        );
        previous = width;
      }
    });

    test('the twelfth fret is clearly narrower than the first', () {
      expect(
        geometry.fretBandWidth(12),
        lessThan(geometry.fretBandWidth(1) * 0.8),
      );
    });

    test('even the top fret stays wide enough to hold a dot', () {
      expect(geometry.fretBandWidth(12), greaterThan(20));
      expect(geometry.dotRadius(12), greaterThanOrEqualTo(7));
    });

    test('a fretted note sits between its fret and the one below', () {
      for (int fret = 1; fret <= 12; fret++) {
        expect(
          geometry.noteFretFraction(fret),
          greaterThan(geometry.fretFraction(fret - 1)),
        );
        expect(
          geometry.noteFretFraction(fret),
          lessThan(geometry.fretFraction(fret)),
        );
      }
    });

    test('the middle of a fret is halfway between its wires', () {
      for (int fret = 1; fret <= 12; fret++) {
        expect(
          geometry.noteFretFraction(fret),
          closeTo(
            (geometry.fretFraction(fret - 1) + geometry.fretFraction(fret)) / 2,
            1e-9,
          ),
        );
      }
    });
  });

  group('layout', () {
    final FretboardGeometry geometry = geometryFor();

    test('the neck runs across the screen with the nut on the left', () {
      expect(
        geometry.lengthCoordinate(0),
        lessThan(geometry.lengthCoordinate(1)),
      );
      expect(geometry.lengthCoordinate(0), geometry.openLane);
    });

    test('the low E is at the bottom and the high E at the top', () {
      expect(
        geometry.stringCoordinate(0),
        greaterThan(geometry.stringCoordinate(5)),
      );
      expect(
        geometry.stringCoordinate(0),
        greaterThan(geometry.size.height / 2),
      );
      expect(geometry.stringCoordinate(5), lessThan(geometry.size.height / 2));
    });

    test('strings are evenly spaced and inside the neck', () {
      for (int index = 1; index < 6; index++) {
        expect(
          geometry.stringCoordinate(index - 1) -
              geometry.stringCoordinate(index),
          closeTo(geometry.stringSpacing, 1e-9),
        );
      }
      expect(geometry.stringCoordinate(5), greaterThan(geometry.neckRect.top));
      expect(geometry.stringCoordinate(0), lessThan(geometry.neckRect.bottom));
    });

    test('frets move right along the neck at a fixed height per string', () {
      final Offset fifth = geometry.noteCenter(0, 5);
      final Offset twelfth = geometry.noteCenter(0, 12);
      expect(fifth.dx, lessThan(twelfth.dx));
      expect(fifth.dy, closeTo(twelfth.dy, 1e-9));
    });

    test('open strings are placed before the nut', () {
      final Offset open = geometry.noteCenter(0, 0);
      expect(open.dx, lessThan(geometry.lengthCoordinate(0)));
      expect(open.dx, lessThan(geometry.noteCenter(0, 1).dx));
      expect(open.dx, greaterThan(0));
    });

    test('a mute mark sits outside the open-string note', () {
      final Offset mute = geometry.muteMarkerCenter(0);
      final Offset open = geometry.noteCenter(0, 0);
      expect(mute.dx, lessThan(open.dx));
      expect(mute.dy, closeTo(open.dy, 1e-9));
    });

    test('the neck leaves room above it for the fret numbers', () {
      expect(geometry.neckRect.top, geometry.numberLane);
      expect(geometry.neckRect.height, geometry.neckBreadth);
    });
  });

  group('a left-handed neck mirrors the right-handed one', () {
    final FretboardGeometry right = geometryFor();
    final FretboardGeometry left = geometryFor(leftHanded: true);

    test('the nut swaps to the right', () {
      expect(left.lengthCoordinate(0), greaterThan(left.lengthCoordinate(1)));
      expect(left.noteCenter(0, 0).dx, greaterThan(left.noteCenter(0, 12).dx));
    });

    test('the strings stay where they are', () {
      for (int index = 0; index < 6; index++) {
        expect(left.stringCoordinate(index), right.stringCoordinate(index));
      }
    });
  });

  group('string thickness', () {
    test('tapers from the low string to the high one', () {
      final FretboardGeometry geometry = geometryFor();
      for (int index = 1; index < 6; index++) {
        expect(
          geometry.stringThickness(index),
          lessThan(geometry.stringThickness(index - 1)),
        );
      }
      expect(geometry.stringThickness(0), greaterThan(1));
    });
  });

  group('hit testing', () {
    final FretboardGeometry geometry = geometryFor();

    test('a tap on a dot finds that position', () {
      for (final (int, int) position in <(int, int)>[(0, 1), (3, 5), (5, 12)]) {
        expect(
          geometry.hitTest(geometry.noteCenter(position.$1, position.$2)),
          position,
        );
      }
    });

    test('a tap before the nut finds the open string', () {
      expect(geometry.hitTest(geometry.noteCenter(4, 0)), (4, 0));
    });

    test('a tap past the last fret finds nothing', () {
      expect(geometry.hitTest(const Offset(699, 200)), isNotNull);
      expect(geometry.hitTest(const Offset(900, 200)), isNull);
    });

    test('a tap above the top string finds nothing', () {
      expect(geometry.hitTest(const Offset(300, -80)), isNull);
    });

    test('round-trips every position on the neck', () {
      for (int string = 0; string < 6; string++) {
        for (int fret = 0; fret <= 12; fret++) {
          expect(
            geometry.hitTest(geometry.noteCenter(string, fret)),
            (string, fret),
            reason: 'string $string fret $fret did not round-trip',
          );
        }
      }
    });

    test('round-trips on a left-handed neck too', () {
      final FretboardGeometry mirrored = geometryFor(leftHanded: true);
      for (int string = 0; string < 6; string++) {
        for (int fret = 0; fret <= 12; fret++) {
          expect(
            mirrored.hitTest(mirrored.noteCenter(string, fret)),
            (string, fret),
            reason: 'string $string fret $fret did not round-trip',
          );
        }
      }
    });

    test('scribble points round-trip through neck space', () {
      final FretboardGeometry geometry = geometryFor();
      const Offset local = Offset(240, 180);
      final Offset sketch = geometry.sketchFromLocal(local);
      final Offset back = geometry.localFromSketch(sketch);
      expect(back.dx, closeTo(local.dx, 1e-9));
      expect(back.dy, closeTo(local.dy, 1e-9));
    });

    test('a scribble stays on the same fret when the neck is mirrored', () {
      final FretboardGeometry right = geometryFor();
      final FretboardGeometry left = geometryFor(leftHanded: true);
      final Offset note = right.noteCenter(2, 5);
      final Offset sketch = right.sketchFromLocal(note);
      final Offset mirrored = left.localFromSketch(sketch);
      expect(left.hitTest(mirrored), (2, 5));
    });

    test('works on a narrow phone-width neck too', () {
      final FretboardGeometry narrow = geometryFor(size: const Size(390, 430));
      for (int string = 0; string < 6; string++) {
        for (int fret = 0; fret <= 12; fret++) {
          expect(
            narrow.hitTest(narrow.noteCenter(string, fret)),
            (string, fret),
            reason: 'string $string fret $fret did not round-trip',
          );
        }
      }
    });
  });
}
