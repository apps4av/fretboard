import 'dart:ui';

/// One freehand mark on the neck.
///
/// Points are stored in neck space rather than pixels: `dx` is the distance
/// from the nut as a fraction of the neck length, and `dy` is the distance
/// down the view as a fraction of its height. That keeps a mark on the same
/// frets when the window is resized or the neck is mirrored for a left-handed
/// player.
class SketchStroke {
  SketchStroke({List<Offset>? points, this.width = 0.008})
    : points = points ?? <Offset>[];

  factory SketchStroke.fromJson(Map<String, Object?> json) {
    final List<Object?> rawPoints =
        (json['points'] as List<Object?>?) ?? const <Object?>[];
    return SketchStroke(
      width: (json['width'] as num?)?.toDouble() ?? 0.008,
      points: <Offset>[
        for (final Object? point in rawPoints)
          if (point is List && point.length >= 2)
            Offset(
              (point[0]! as num).toDouble(),
              (point[1]! as num).toDouble(),
            ),
      ],
    );
  }

  /// Stroke thickness as a fraction of the view height.
  final double width;

  final List<Offset> points;

  SketchStroke copy() =>
      SketchStroke(width: width, points: List<Offset>.of(points));

  Map<String, Object?> toJson() => <String, Object?>{
    'width': width,
    'points': <List<double>>[
      for (final Offset point in points) <double>[point.dx, point.dy],
    ],
  };

  @override
  bool operator ==(Object other) {
    if (other is! SketchStroke ||
        other.width != width ||
        other.points.length != points.length) {
      return false;
    }
    for (int i = 0; i < points.length; i++) {
      if (other.points[i] != points[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(width, Object.hashAll(points));
}

List<SketchStroke> copyStrokes(List<SketchStroke> strokes) => <SketchStroke>[
  for (final SketchStroke stroke in strokes) stroke.copy(),
];

bool sameStrokes(List<SketchStroke> a, List<SketchStroke> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
