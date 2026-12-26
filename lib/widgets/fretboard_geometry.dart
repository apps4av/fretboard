import 'dart:math' as math;
import 'dart:ui';

/// Where everything sits on the neck for a given canvas size.
///
/// The neck always lies side on: the nut at the left, the frets running across
/// to the right, the low E string along the bottom and the high E along the
/// top. A left-handed neck is the mirror image, with the nut at the right.
///
/// Kept apart from the painter so that both drawing and tap handling measure
/// the neck the same way.
class FretboardGeometry {
  FretboardGeometry({
    required this.size,
    required this.stringCount,
    required this.fretCount,
    required this.leftHanded,
  });

  final Size size;
  final int stringCount;
  final int fretCount;
  final bool leftHanded;

  /// Room along the top of the neck for the fret numbers and the degree
  /// sitting above each high-E note.
  double get numberLane => 38;

  /// Room before the nut for the open-string notes.
  double get openLane => 58;

  /// The size of the canvas across the strings.
  double get neckBreadth => math.max(1, size.height - numberLane);

  /// The size of the canvas from the nut to the last fret.
  double get neckLength => math.max(1, size.width - openLane);

  /// Strings sit in from the edge of the board rather than on it.
  double get _stringMargin => neckBreadth * 0.085;

  double get stringSpacing => stringCount > 1
      ? (neckBreadth - 2 * _stringMargin) / (stringCount - 1)
      : 0;

  /// Real fret spacing shrinks geometrically, which leaves the top frets
  /// narrow. Blending a little uniform spacing in keeps the taper of a real
  /// neck while leaving room for a labelled dot and its degree at the top.
  static const double _uniformBlend = 0.28;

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

  /// Screen x for a fraction of the way along the neck from the nut.
  double lengthCoordinate(double fraction) {
    final double distance = fraction * neckLength;
    if (leftHanded) return (size.width - openLane) - distance;
    return openLane + distance;
  }

  /// Screen y for a string, 0 being the lowest-sounding one at the bottom.
  double stringCoordinate(int stringIndex) {
    final double offset = _stringMargin + stringIndex * stringSpacing;
    return numberLane + (neckBreadth - offset);
  }

  /// Where the mute `x` sits, at the outer edge of the open lane so it stays
  /// clear of the open-string note.
  Offset muteMarkerCenter(int stringIndex) {
    final double y = stringCoordinate(stringIndex);
    const double inset = 12;
    return Offset(leftHanded ? size.width - inset : inset, y);
  }

  /// The center of the dot for a note, with fret 0 placed before the nut.
  Offset noteCenter(int stringIndex, int fret) {
    final double y = stringCoordinate(stringIndex);
    if (fret == 0) {
      final double nut = lengthCoordinate(0);
      return Offset(leftHanded ? nut + openLane / 2 : nut - openLane / 2, y);
    }
    return Offset(lengthCoordinate(noteFretFraction(fret)), y);
  }

  /// Dot size for a fret, shrinking with the frets but never below what a
  /// two-character label needs.
  double dotRadius(int fret) {
    final double alongNeck =
        (fret == 0 ? openLane : fretBandWidth(fret)) * 0.44;
    final double acrossNeck = stringSpacing * 0.45;
    return math.min(alongNeck, acrossNeck).clamp(7.0, 18.0);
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
    return Rect.fromLTRB(
      math.min(start, end),
      numberLane,
      math.max(start, end),
      numberLane + neckBreadth,
    );
  }

  /// Converts a local view point into neck space for a scribble.
  ///
  /// `dx` is the distance from the nut as a fraction of the neck length, and
  /// `dy` is the distance down the view as a fraction of its height.
  Offset sketchFromLocal(Offset local) {
    final double distanceFromNut = leftHanded
        ? (size.width - openLane) - local.dx
        : local.dx - openLane;
    return Offset(distanceFromNut / neckLength, local.dy / size.height);
  }

  /// Converts a neck-space scribble point back onto the current view.
  Offset localFromSketch(Offset sketch) {
    final double distance = sketch.dx * neckLength;
    final double x = leftHanded
        ? (size.width - openLane) - distance
        : openLane + distance;
    return Offset(x, sketch.dy * size.height);
  }

  /// The string and fret nearest to [point], or null when the tap is too far
  /// from any position to be meant for one.
  (int string, int fret)? hitTest(Offset point) {
    int nearestString = 0;
    double nearestDistance = double.infinity;
    for (int index = 0; index < stringCount; index++) {
      final double distance = (stringCoordinate(index) - point.dy).abs();
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearestString = index;
      }
    }
    if (nearestDistance > stringSpacing) return null;

    final double distanceFromNut = leftHanded
        ? (size.width - openLane) - point.dx
        : point.dx - openLane;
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
