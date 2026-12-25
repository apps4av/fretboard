import 'dart:math' as math;
import 'dart:ui';

/// Which way the neck runs on screen.
enum FretboardOrientation {
  /// Nut at the top, strings running down. Used on tall phone screens.
  vertical,

  /// Nut at the left, strings running across. Used on wide screens.
  horizontal,
}

/// Where everything sits on the neck for a given canvas size.
///
/// Kept apart from the painter so that both drawing and tap handling measure
/// the neck the same way.
class FretboardGeometry {
  FretboardGeometry({
    required this.size,
    required this.stringCount,
    required this.fretCount,
    required this.orientation,
    required this.leftHanded,
  });

  final Size size;
  final int stringCount;
  final int fretCount;
  final FretboardOrientation orientation;
  final bool leftHanded;

  bool get isVertical => orientation == FretboardOrientation.vertical;

  /// A left-handed neck is the mirror image of a right-handed one. Seen from
  /// the front the strings swap over; seen from the side the nut swaps ends.
  bool get mirrorStrings => isVertical && leftHanded;
  bool get mirrorFrets => !isVertical && leftHanded;

  /// Room along the edge of the neck for the fret numbers.
  double get numberLane => isVertical ? 28 : 22;

  /// Room before the nut for the open-string notes.
  double get openLane => isVertical ? 34 : 38;

  /// The size of the canvas across the strings.
  double get neckBreadth =>
      math.max(1, (isVertical ? size.width : size.height) - numberLane);

  /// The size of the canvas from the nut to the last fret.
  double get neckLength =>
      math.max(1, (isVertical ? size.height : size.width) - openLane);

  double get _breadthOrigin => numberLane;
  double get _lengthTotal => isVertical ? size.height : size.width;

  /// Strings sit in from the edge of the board rather than on it.
  double get _stringMargin => neckBreadth * 0.085;

  double get stringSpacing =>
      stringCount > 1 ? (neckBreadth - 2 * _stringMargin) / (stringCount - 1) : 0;

  /// Real fret spacing shrinks geometrically, which leaves the top frets too
  /// narrow to hold a labelled dot on a phone. Blending uniform spacing in
  /// keeps the taper of a real neck while keeping fret 22 readable.
  static const double _uniformBlend = 0.5;

  /// Position of fret wire [fret] along the neck, where 0 is the nut and 1 is
  /// the last fret.
  double fretFraction(int fret) {
    if (fretCount <= 0) return 0;
    final double proportional = _proportional(fret) / _proportional(fretCount);
    final double uniform = fret / fretCount;
    return proportional * (1 - _uniformBlend) + uniform * _uniformBlend;
  }

  /// The Rule of 18: each fret sits where the remaining string length is
  /// divided by the twelfth root of two.
  double _proportional(int fret) => 1 - math.pow(2, -fret / 12).toDouble();

  /// Where a fretted note sits: midway between the fret behind it and its own
  /// fret wire, which is roughly where a finger lands.
  double noteFretFraction(int fret) =>
      (fretFraction(fret - 1) + fretFraction(fret)) / 2;

  double fretBandWidth(int fret) =>
      (fretFraction(fret) - fretFraction(fret - 1)) * neckLength;

  /// Screen coordinate along the neck for a fraction from the nut.
  double lengthCoordinate(double fraction) {
    final double distance = fraction * neckLength;
    if (mirrorFrets) return (_lengthTotal - openLane) - distance;
    return openLane + distance;
  }

  /// Screen coordinate across the neck for a string, 0 being the lowest.
  double stringCoordinate(int stringIndex) {
    double offset = _stringMargin + stringIndex * stringSpacing;
    // Looking down at your own neck the low string is on the left, and a
    // left-handed neck swaps that. Side on, the low string is always at the
    // bottom and handedness flips the nut instead.
    final bool flip = isVertical ? mirrorStrings : true;
    if (flip) offset = neckBreadth - offset;
    return _breadthOrigin + offset;
  }

  /// Builds a point from a position along the neck and one across it.
  Offset pointAt({required double lengthCoord, required double breadthCoord}) =>
      isVertical
          ? Offset(breadthCoord, lengthCoord)
          : Offset(lengthCoord, breadthCoord);

  Offset fretLinePoint(int fret, int stringIndex) => pointAt(
        lengthCoord: lengthCoordinate(fretFraction(fret)),
        breadthCoord: stringCoordinate(stringIndex),
      );

  /// The center of the dot for a note, with fret 0 placed before the nut.
  Offset noteCenter(int stringIndex, int fret) {
    final double breadthCoord = stringCoordinate(stringIndex);
    if (fret == 0) {
      final double nut = lengthCoordinate(0);
      final double openCoord = mirrorFrets ? nut + openLane / 2 : nut - openLane / 2;
      return pointAt(lengthCoord: openCoord, breadthCoord: breadthCoord);
    }
    return pointAt(
      lengthCoord: lengthCoordinate(noteFretFraction(fret)),
      breadthCoord: breadthCoord,
    );
  }

  /// Dot size for a fret, shrinking with the frets but never below what a
  /// two-character label needs.
  double dotRadius(int fret) {
    final double alongNeck =
        (fret == 0 ? openLane : fretBandWidth(fret)) * 0.44;
    final double acrossNeck = stringSpacing * 0.45;
    return math.min(alongNeck, acrossNeck).clamp(7.0, 16.0);
  }

  /// Thickness of a string, tapering from the wound low strings to the plain
  /// high ones.
  double stringThickness(int stringIndex) {
    if (stringCount <= 1) return 2;
    final double t = stringIndex / (stringCount - 1);
    final double thickness = lerpDouble(2.9, 1.0, t)!;
    return thickness * (stringSpacing / 26).clamp(0.55, 1.1);
  }

  /// The rectangle covered by the neck, excluding the number lane.
  Rect get neckRect {
    final double start = lengthCoordinate(0);
    final double end = lengthCoordinate(1);
    final double low = math.min(start, end);
    final double high = math.max(start, end);
    return isVertical
        ? Rect.fromLTRB(_breadthOrigin, low, _breadthOrigin + neckBreadth, high)
        : Rect.fromLTRB(low, _breadthOrigin, high, _breadthOrigin + neckBreadth);
  }

  /// The string and fret nearest to [point], or null when the tap is too far
  /// from any position to be meant for one.
  (int string, int fret)? hitTest(Offset point) {
    final double breadthCoord = isVertical ? point.dx : point.dy;
    final double lengthCoord = isVertical ? point.dy : point.dx;

    int nearestString = 0;
    double nearestDistance = double.infinity;
    for (int index = 0; index < stringCount; index++) {
      final double distance = (stringCoordinate(index) - breadthCoord).abs();
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearestString = index;
      }
    }
    if (nearestDistance > stringSpacing) return null;

    final double distanceFromNut =
        mirrorFrets ? (_lengthTotal - openLane) - lengthCoord : lengthCoord - openLane;
    if (distanceFromNut < 0) {
      return distanceFromNut < -openLane ? null : (nearestString, 0);
    }
    final double fraction = distanceFromNut / neckLength;
    for (int fret = 1; fret <= fretCount; fret++) {
      if (fraction <= fretFraction(fret)) return (nearestString, fret);
    }
    return null;
  }
}
