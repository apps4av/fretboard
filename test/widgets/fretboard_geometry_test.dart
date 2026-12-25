import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/widgets/fretboard_geometry.dart';

FretboardGeometry geometryFor({
  Size size = const Size(400, 700),
  FretboardOrientation orientation = FretboardOrientation.vertical,
  bool leftHanded = false,
  int fretCount = 22,
}) =>
    FretboardGeometry(
      size: size,
      stringCount: 6,
      fretCount: fretCount,
      orientation: orientation,
      leftHanded: leftHanded,
    );

void main() {
  group('fret spacing', () {
    final FretboardGeometry geometry = geometryFor();

    test('the nut is at the start and the last fret at the end', () {
      expect(geometry.fretFraction(0), 0);
      expect(geometry.fretFraction(22), closeTo(1, 1e-9));
    });

    test('frets get closer together up the neck', () {
      double previous = double.infinity;
      for (int fret = 1; fret <= 22; fret++) {
        final double width = geometry.fretBandWidth(fret);
        expect(width, lessThan(previous),
            reason: 'fret $fret should be narrower than the one below');
        previous = width;
      }
    });

    test('the low frets are clearly wider than the high ones', () {
      expect(
        geometry.fretBandWidth(1),
        greaterThan(geometry.fretBandWidth(22) * 1.5),
      );
    });

    test('even the top fret stays wide enough to hold a dot', () {
      expect(geometry.fretBandWidth(22), greaterThan(12));
      expect(geometry.dotRadius(22), greaterThanOrEqualTo(7));
    });

    test('a fretted note sits between its fret and the one below', () {
      for (int fret = 1; fret <= 22; fret++) {
        expect(geometry.noteFretFraction(fret),
            greaterThan(geometry.fretFraction(fret - 1)));
        expect(geometry.noteFretFraction(fret),
            lessThan(geometry.fretFraction(fret)));
      }
    });
  });

  group('vertical layout', () {
    final FretboardGeometry geometry = geometryFor();

    test('runs down the screen with the nut at the top', () {
      expect(geometry.isVertical, isTrue);
      expect(geometry.lengthCoordinate(0), lessThan(geometry.lengthCoordinate(1)));
      expect(geometry.lengthCoordinate(0), geometry.openLane);
    });

    test('the low string is on the left', () {
      expect(geometry.stringCoordinate(0), lessThan(geometry.stringCoordinate(5)));
    });

    test('strings are evenly spaced and inside the neck', () {
      for (int index = 1; index < 6; index++) {
        expect(
          geometry.stringCoordinate(index) - geometry.stringCoordinate(index - 1),
          closeTo(geometry.stringSpacing, 1e-9),
        );
      }
      expect(geometry.stringCoordinate(0), greaterThan(geometry.neckRect.left));
      expect(geometry.stringCoordinate(5), lessThan(geometry.neckRect.right));
    });

    test('open strings are placed before the nut', () {
      final Offset open = geometry.noteCenter(0, 0);
      final Offset firstFret = geometry.noteCenter(0, 1);
      expect(open.dy, lessThan(geometry.lengthCoordinate(0)));
      expect(open.dy, lessThan(firstFret.dy));
      expect(open.dy, greaterThan(0));
    });

    test('the neck leaves room for the fret numbers', () {
      expect(geometry.neckRect.left, geometry.numberLane);
      expect(geometry.neckRect.width, geometry.neckBreadth);
    });
  });

  group('horizontal layout', () {
    final FretboardGeometry geometry =
        geometryFor(size: const Size(900, 420), orientation: FretboardOrientation.horizontal);

    test('runs across the screen with the nut on the left', () {
      expect(geometry.isVertical, isFalse);
      expect(geometry.lengthCoordinate(0), lessThan(geometry.lengthCoordinate(1)));
    });

    test('the low string is at the bottom', () {
      expect(geometry.stringCoordinate(0), greaterThan(geometry.stringCoordinate(5)));
    });

    test('points map onto the x axis for frets', () {
      final Offset fifthFret = geometry.noteCenter(0, 5);
      final Offset twelfthFret = geometry.noteCenter(0, 12);
      expect(fifthFret.dx, lessThan(twelfthFret.dx));
      expect(fifthFret.dy, closeTo(twelfthFret.dy, 1e-9));
    });
  });

  group('left-handed necks mirror the right-handed ones', () {
    test('seen face on, the strings swap sides', () {
      final FretboardGeometry right = geometryFor();
      final FretboardGeometry left = geometryFor(leftHanded: true);

      expect(left.stringCoordinate(0), greaterThan(left.stringCoordinate(5)));
      expect(
        left.stringCoordinate(0),
        closeTo(right.stringCoordinate(5), 1e-9),
      );
      // The nut stays at the top either way.
      expect(left.lengthCoordinate(0), right.lengthCoordinate(0));
    });

    test('seen side on, the nut swaps ends and the strings stay put', () {
      final FretboardGeometry right = geometryFor(
        size: const Size(900, 420),
        orientation: FretboardOrientation.horizontal,
      );
      final FretboardGeometry left = geometryFor(
        size: const Size(900, 420),
        orientation: FretboardOrientation.horizontal,
        leftHanded: true,
      );

      expect(left.lengthCoordinate(0), greaterThan(left.lengthCoordinate(1)));
      expect(left.stringCoordinate(0), right.stringCoordinate(0));
      expect(left.noteCenter(0, 0).dx, greaterThan(left.noteCenter(0, 12).dx));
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
      for (final (int, int) position in <(int, int)>[
        (0, 1),
        (3, 5),
        (5, 12),
        (2, 22),
      ]) {
        final Offset center = geometry.noteCenter(position.$1, position.$2);
        expect(geometry.hitTest(center), position);
      }
    });

    test('a tap before the nut finds the open string', () {
      final Offset center = geometry.noteCenter(4, 0);
      expect(geometry.hitTest(center), (4, 0));
    });

    test('a tap past the last fret finds nothing', () {
      expect(geometry.hitTest(const Offset(200, 699.9)), isNotNull);
      expect(geometry.hitTest(const Offset(200, 900)), isNull);
    });

    test('a tap far off the side of the neck finds nothing', () {
      expect(geometry.hitTest(const Offset(-80, 300)), isNull);
    });

    test('round-trips every position on the neck', () {
      for (int string = 0; string < 6; string++) {
        for (int fret = 0; fret <= 22; fret++) {
          expect(
            geometry.hitTest(geometry.noteCenter(string, fret)),
            (string, fret),
            reason: 'string $string fret $fret did not round-trip',
          );
        }
      }
    });

    test('round-trips on a left-handed horizontal neck too', () {
      final FretboardGeometry mirrored = geometryFor(
        size: const Size(900, 420),
        orientation: FretboardOrientation.horizontal,
        leftHanded: true,
      );
      for (int string = 0; string < 6; string++) {
        for (int fret = 0; fret <= 22; fret++) {
          expect(
            mirrored.hitTest(mirrored.noteCenter(string, fret)),
            (string, fret),
            reason: 'string $string fret $fret did not round-trip',
          );
        }
      }
    });
  });
}
