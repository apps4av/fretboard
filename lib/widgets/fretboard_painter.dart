import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../music/music.dart';
import '../state/sketch.dart';
import '../theme.dart';
import 'fretboard_geometry.dart';

/// First fret whose note circles take the scale or chord colors.
///
/// Open strings sit before the nut, so coloring starts at fret 1. A movable
/// CAGED shape starts coloring at its barre.
int firstColoredFret({
  required List<FretWindow>? windows,
  required List<int> barreFrets,
}) {
  if (windows != null && windows.isNotEmpty && windows.first.start > 0) {
    final int barre = barreFrets.isEmpty
        ? windows.first.start
        : barreFrets.first;
    return barre < 1 ? 1 : barre;
  }
  return 1;
}

/// Whether a chord tone on [fret] sits before the selected shape's barre.
///
/// All shapes have no barre. An open shape uses the nut, so a later octave
/// barre does not hide the open position.
bool chordHiddenBeforeBarre({
  required bool chordMode,
  required bool inChord,
  required int fret,
  required List<FretWindow>? windows,
  required List<int> barreFrets,
}) {
  if (fret == 0) return false;
  if (!chordMode || !inChord) return false;
  if (windows == null || windows.isEmpty || windows.first.start <= 0) {
    return false;
  }
  final int barre = barreFrets.isEmpty ? windows.first.start : barreFrets.first;
  return fret < barre;
}

/// Draws the neck: wood, frets, strings, inlays, fret numbers and the notes of
/// the selected scale, chord, or the full set of notes.
class FretboardPainter extends CustomPainter {
  FretboardPainter({
    required this.fretboard,
    required this.noteSet,
    required this.leftHanded,
    required this.focusedNote,
    this.selectedNotes = const <FretboardNote>[],
    this.cagedWindows,
    this.cagedShape,
    this.barreFrets = const <int>[],
    this.mutedStrings = const <bool>[],
    this.strokes = const <SketchStroke>[],
    this.sketchRevision = 0,
  });

  final Fretboard fretboard;
  final NoteSet noteSet;
  final bool leftHanded;
  final FretboardNote? focusedNote;
  final List<FretboardNote> selectedNotes;
  final List<FretWindow>? cagedWindows;
  final CagedShape? cagedShape;
  final List<int> barreFrets;

  /// Strings the current fingering does not play, marked with `x`.
  final List<bool> mutedStrings;

  /// Freehand marks drawn on top of the neck.
  final List<SketchStroke> strokes;

  /// Revision of [strokes], used to decide when to repaint.
  final int sketchRevision;

  @override
  void paint(Canvas canvas, Size size) {
    final FretboardGeometry geometry = FretboardGeometry(
      size: size,
      stringCount: fretboard.stringCount,
      fretCount: fretboard.fretCount,
      leftHanded: leftHanded,
    );

    _paintNeck(canvas, geometry);
    _paintCagedWindows(canvas, geometry);
    _paintInlays(canvas, geometry);
    _paintFrets(canvas, geometry);
    _paintStrings(canvas, geometry);
    _paintBarres(canvas, geometry);
    _paintFretNumbers(canvas, geometry);
    _paintNotes(canvas, geometry);
    _paintMuteMarkers(canvas, geometry);
    _paintStrokes(canvas, geometry);
  }

  void _paintStrokes(Canvas canvas, FretboardGeometry geometry) {
    for (final SketchStroke stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final Paint paint = Paint()
        ..color = FretboardColors.sketch
        ..strokeWidth = (stroke.width * geometry.size.height).clamp(2.0, 6.0)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          geometry.localFromSketch(stroke.points.first),
          paint.strokeWidth / 2,
          Paint()..color = FretboardColors.sketch,
        );
        continue;
      }
      final Offset start = geometry.localFromSketch(stroke.points.first);
      final Path path = Path()..moveTo(start.dx, start.dy);
      for (int i = 1; i < stroke.points.length; i++) {
        final Offset point = geometry.localFromSketch(stroke.points[i]);
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  bool _stringMuted(int string) =>
      string >= 0 && string < mutedStrings.length && mutedStrings[string];

  /// Gold bar on the fret where the index finger barres the selected shape.
  void _paintBarres(Canvas canvas, FretboardGeometry geometry) {
    final CagedShape? shape = cagedShape;
    if (shape == null || barreFrets.isEmpty) return;

    final int from = shape.barreFromString.clamp(0, fretboard.stringCount - 1);
    final int to = shape.barreToString.clamp(0, fretboard.stringCount - 1);
    final double y1 = geometry.stringCoordinate(from);
    final double y2 = geometry.stringCoordinate(to);
    final double top = math.min(y1, y2);
    final double bottom = math.max(y1, y2);

    for (final int fret in barreFrets) {
      if (fret < 1 || fret > fretboard.fretCount) continue;
      final double x = geometry.lengthCoordinate(
        geometry.noteFretFraction(fret),
      );
      canvas.drawLine(
        Offset(x, top),
        Offset(x, bottom),
        Paint()
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..color = FretboardColors.root.withValues(alpha: 0.92),
      );
    }
  }

  /// Soft band over the frets of the selected CAGED shape, drawn under the
  /// strings so the position reads as a region rather than a second set of
  /// dots.
  void _paintCagedWindows(Canvas canvas, FretboardGeometry geometry) {
    final List<FretWindow>? windows = cagedWindows;
    if (windows == null || windows.isEmpty) return;

    final Rect neck = geometry.neckRect;
    final Paint fill = Paint()
      ..color = FretboardColors.accent.withValues(alpha: 0.16);
    final Paint edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = FretboardColors.accent.withValues(alpha: 0.55);

    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(neck, const Radius.circular(6)));
    for (final FretWindow window in windows) {
      final int start = window.start.clamp(0, fretboard.fretCount);
      final int end = window.end.clamp(0, fretboard.fretCount);
      if (start > fretboard.fretCount) continue;
      final double x1 = geometry.lengthCoordinate(
        start == 0 ? 0 : geometry.fretFraction(start - 1),
      );
      final double x2 = geometry.lengthCoordinate(geometry.fretFraction(end));
      final Rect band = Rect.fromLTRB(
        math.min(x1, x2),
        neck.top,
        math.max(x1, x2),
        neck.bottom,
      );
      canvas.drawRect(band, fill);
      canvas.drawRect(band, edge);
    }
    canvas.restore();
  }

  void _paintNeck(Canvas canvas, FretboardGeometry geometry) {
    final Rect neck = geometry.neckRect;
    final RRect rounded = RRect.fromRectAndRadius(
      neck,
      const Radius.circular(6),
    );

    // Shade across the strings so the board reads as a curved surface.
    final Paint wood = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          FretboardColors.neckDark,
          FretboardColors.neckLight,
          FretboardColors.neckMid,
          FretboardColors.neckDark,
        ],
        stops: <double>[0.0, 0.3, 0.72, 1.0],
      ).createShader(neck);
    canvas.drawRRect(rounded, wood);

    canvas.save();
    canvas.clipRRect(rounded);
    _paintGrain(canvas, neck);
    canvas.restore();

    canvas.drawRRect(
      rounded,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: 0.45),
    );
  }

  /// Faint streaks along the neck, to keep the wood from looking like flat
  /// paint. The offsets are fixed so the grain does not crawl between frames.
  void _paintGrain(Canvas canvas, Rect neck) {
    final math.Random random = math.Random(7);
    final Paint paint = Paint()..strokeWidth = 1;
    for (int line = 0; line < 60; line++) {
      final double y = neck.top + neck.height * random.nextDouble();
      paint.color = (random.nextBool() ? Colors.black : Colors.white)
          .withValues(alpha: 0.03 + random.nextDouble() * 0.05);
      canvas.drawLine(Offset(neck.left, y), Offset(neck.right, y), paint);
    }
  }

  void _paintInlays(Canvas canvas, FretboardGeometry geometry) {
    final Paint paint = Paint()
      ..color = FretboardColors.inlay.withValues(alpha: 0.5);
    final double inlayRadius = math
        .min(geometry.stringSpacing * 0.17, 7.0)
        .clamp(2.5, 7.0);
    final double center =
        (geometry.stringCoordinate(0) +
            geometry.stringCoordinate(fretboard.stringCount - 1)) /
        2;

    for (int fret = 1; fret <= fretboard.fretCount; fret++) {
      final bool isDouble = doubleInlayFrets.contains(fret);
      if (!isDouble && !singleInlayFrets.contains(fret)) continue;

      final double x = geometry.lengthCoordinate(
        geometry.noteFretFraction(fret),
      );

      if (isDouble) {
        final double gap = geometry.stringSpacing * 1.3;
        for (final double offset in <double>[-gap, gap]) {
          canvas.drawCircle(Offset(x, center + offset), inlayRadius, paint);
        }
      } else {
        canvas.drawCircle(Offset(x, center), inlayRadius, paint);
      }
    }
  }

  void _paintFrets(Canvas canvas, FretboardGeometry geometry) {
    final Rect neck = geometry.neckRect;

    for (int fret = 1; fret <= fretboard.fretCount; fret++) {
      final double x = geometry.lengthCoordinate(geometry.fretFraction(fret));

      // A dark line just behind the wire gives the fret a little relief.
      canvas.drawLine(
        Offset(x - 1.2, neck.top),
        Offset(x - 1.2, neck.bottom),
        Paint()
          ..strokeWidth = 1.6
          ..color = Colors.black.withValues(alpha: 0.35),
      );
      canvas.drawLine(
        Offset(x, neck.top),
        Offset(x, neck.bottom),
        Paint()
          ..strokeWidth = 1.8
          ..color = FretboardColors.fretWire.withValues(alpha: 0.85),
      );
    }

    // The nut is a thicker bone-colored bar at fret 0.
    final double nutX = geometry.lengthCoordinate(0);
    canvas.drawLine(
      Offset(nutX, neck.top),
      Offset(nutX, neck.bottom),
      Paint()
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.square
        ..color = FretboardColors.nut,
    );
  }

  void _paintStrings(Canvas canvas, FretboardGeometry geometry) {
    final Rect neck = geometry.neckRect;
    for (int index = 0; index < fretboard.stringCount; index++) {
      final double y = geometry.stringCoordinate(index);
      final double thickness = geometry.stringThickness(index);

      canvas.drawLine(
        Offset(neck.left, y + 1.2),
        Offset(neck.right, y + 1.2),
        Paint()
          ..strokeWidth = thickness
          ..color = Colors.black.withValues(alpha: 0.35),
      );
      final bool muted = _stringMuted(index);
      canvas.drawLine(
        Offset(neck.left, y),
        Offset(neck.right, y),
        Paint()
          ..strokeWidth = thickness
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              FretboardColors.stringColor.withValues(
                alpha: muted ? 0.28 : 0.78,
              ),
              FretboardColors.stringColor.withValues(alpha: muted ? 0.16 : 0.5),
            ],
          ).createShader(neck),
      );
    }
  }

  void _paintFretNumbers(Canvas canvas, FretboardGeometry geometry) {
    final double fontSize = (geometry.numberLane * 0.55)
        .clamp(9.0, 13.0)
        .toDouble();

    for (int fret = 1; fret <= fretboard.fretCount; fret++) {
      final bool marked =
          singleInlayFrets.contains(fret) || doubleInlayFrets.contains(fret);
      final bool barre = barreFrets.contains(fret);
      final double x = geometry.lengthCoordinate(
        geometry.noteFretFraction(fret),
      );

      final TextPainter painter = _textPainter(
        '$fret',
        TextStyle(
          color: barre
              ? FretboardColors.root
              : marked
              ? FretboardColors.textSecondary
              : FretboardColors.textMuted,
          fontSize: fontSize,
          fontWeight: barre || marked ? FontWeight.w700 : FontWeight.w500,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      );

      // Numbers sit at the top of the lane, leaving the rest for the degree
      // above each high-E note.
      painter.paint(
        canvas,
        Offset(x, 12) - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  void _paintNotes(Canvas canvas, FretboardGeometry geometry) {
    for (int string = 0; string < fretboard.stringCount; string++) {
      for (int fret = 0; fret <= fretboard.fretCount; fret++) {
        final FretboardNote note = fretboard.noteAt(string, fret, noteSet);
        final bool focused =
            focusedNote != null &&
            focusedNote!.stringIndex == string &&
            focusedNote!.fret == fret;
        final bool selected = _isSelected(string, fret);
        final bool inWindow = fretInWindows(fret, cagedWindows);
        final bool muted = cagedShape?.mutesString(string) ?? false;
        final bool colorCircle =
            fret >=
            firstColoredFret(windows: cagedWindows, barreFrets: barreFrets);
        final bool hiddenBeforeBarre = chordHiddenBeforeBarre(
          chordMode: noteSet.kindLabel == 'Chord',
          inChord: note.isInSet,
          fret: fret,
          windows: cagedWindows,
          barreFrets: barreFrets,
        );
        final bool shownAsSet =
            note.isInSet &&
            inWindow &&
            !muted &&
            colorCircle &&
            !hiddenBeforeBarre;
        // Open strings stay named on every string, so the neck still reads as
        // a tuning even when the shape mutes that string or a barre sits
        // higher up. Fretted notes on a muted CAGED string stay hidden.
        if (fret == 0 || focused || selected) {
          _paintNote(
            canvas,
            geometry,
            note,
            focused: focused || selected,
            shownAsSet: shownAsSet,
          );
          continue;
        }
        if (hiddenBeforeBarre) continue;
        if (!shownAsSet) continue;
        if (muted) continue;
        _paintNote(
          canvas,
          geometry,
          note,
          focused: focused || selected,
          shownAsSet: shownAsSet,
        );
      }
    }
  }

  bool _isSelected(int string, int fret) {
    for (final FretboardNote note in selectedNotes) {
      if (note.stringIndex == string && note.fret == fret) return true;
    }
    return false;
  }

  void _paintNote(
    Canvas canvas,
    FretboardGeometry geometry,
    FretboardNote note, {
    required bool focused,
    required bool shownAsSet,
  }) {
    final Offset center = geometry.noteCenter(note.stringIndex, note.fret);
    final double radius = geometry.dotRadius(note.fret);

    final Color fill = switch ((shownAsSet, note.isRoot, note.isBass)) {
      (false, _, _) => FretboardColors.surfaceRaised,
      (true, true, _) => FretboardColors.root,
      (true, false, true) => FretboardColors.bass,
      (true, false, false) => FretboardColors.accent,
    };
    final Color textColor = switch ((shownAsSet, note.isRoot, note.isBass)) {
      (false, _, _) => FretboardColors.textSecondary,
      (true, true, _) => FretboardColors.rootDark,
      (true, false, true) => FretboardColors.bassDark,
      (true, false, false) => FretboardColors.accentDark,
    };

    // Roots carry a glow so they stand out from the other scale tones even
    // when the dots are small.
    if (shownAsSet && note.isRoot) {
      canvas.drawCircle(
        center,
        radius * 1.55,
        Paint()
          ..color = FretboardColors.root.withValues(alpha: 0.28)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.7),
      );
    }

    canvas.drawCircle(
      center.translate(0, 1.5),
      radius,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawCircle(center, radius, Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = shownAsSet && (note.isRoot || note.isBass) ? 1.6 : 1.0
        ..color = Colors.white.withValues(
          alpha: shownAsSet && (note.isRoot || note.isBass) ? 0.6 : 0.22,
        ),
    );

    if (focused) {
      canvas.drawCircle(
        center,
        radius + 4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 0.9),
      );
    }

    final String text = shownAsSet
        ? note.spelledNote.name
        : note.pitch.note.simplified().name;
    if (text.isNotEmpty) {
      _paintLabel(canvas, center, radius, text, textColor);
    }

    final String? degree = shownAsSet ? note.degree?.label : null;
    if (degree == null || degree.isEmpty) return;
    _paintDegreeBesideNote(canvas, center, radius, degree);
  }

  /// `x` marks a string the current fingering does not play.
  void _paintMuteMarkers(Canvas canvas, FretboardGeometry geometry) {
    for (int string = 0; string < fretboard.stringCount; string++) {
      if (!_stringMuted(string)) continue;
      final Offset center = geometry.muteMarkerCenter(string);
      final TextPainter painter = _textPainter(
        'x',
        const TextStyle(
          color: FretboardColors.bass,
          fontSize: 16,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      );
      painter.paint(
        canvas,
        center - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  /// Degree number sits just above the note, so it stays readable even when
  /// every fret on the string is labelled.
  void _paintDegreeBesideNote(
    Canvas canvas,
    Offset center,
    double radius,
    String degree,
  ) {
    final double fontSize = (radius * 0.62).clamp(7.0, 11.0);
    final TextPainter painter = _textPainter(
      degree,
      TextStyle(
        color: FretboardColors.textPrimary,
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        height: 1,
        shadows: const <Shadow>[
          Shadow(color: Color(0xCC1A120C), blurRadius: 3),
        ],
      ),
    );
    final double above = center.dy - radius - painter.height - 1;
    final double below = center.dy + radius + 1;
    // Keep the degree clear of the fret-number strip at the top of the neck.
    final bool fitsAbove = above >= 20;
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, fitsAbove ? above : below),
    );
  }

  /// Draws a dot label, shrinking it when a name like `Bbb` is wider than the
  /// dot it has to sit in.
  void _paintLabel(
    Canvas canvas,
    Offset center,
    double radius,
    String text,
    Color color,
  ) {
    double fontSize = radius * 0.98;
    TextPainter painter = _textPainter(text, _labelStyle(fontSize, color));

    final double available = radius * 1.72;
    if (painter.width > available) {
      fontSize *= available / painter.width;
      painter = _textPainter(text, _labelStyle(fontSize, color));
    }

    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  TextStyle _labelStyle(double fontSize, Color color) => TextStyle(
    color: color,
    fontSize: fontSize,
    fontWeight: FontWeight.w800,
    height: 1,
  );

  TextPainter _textPainter(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textAlign: TextAlign.center,
  )..layout();

  @override
  bool shouldRepaint(FretboardPainter old) =>
      old.fretboard.tuning != fretboard.tuning ||
      old.fretboard.fretCount != fretboard.fretCount ||
      !identical(old.noteSet, noteSet) ||
      old.leftHanded != leftHanded ||
      old.focusedNote?.stringIndex != focusedNote?.stringIndex ||
      old.focusedNote?.fret != focusedNote?.fret ||
      !_sameSelected(old.selectedNotes, selectedNotes) ||
      old.cagedShape != cagedShape ||
      !_sameWindows(old.cagedWindows, cagedWindows) ||
      !_sameFrets(old.barreFrets, barreFrets) ||
      !_sameMutes(old.mutedStrings, mutedStrings) ||
      old.sketchRevision != sketchRevision;
}

bool _sameWindows(List<FretWindow>? a, List<FretWindow>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null || a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameMutes(List<bool> a, List<bool> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameFrets(List<int> a, List<int> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameSelected(List<FretboardNote> a, List<FretboardNote> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i].stringIndex != b[i].stringIndex || a[i].fret != b[i].fret) {
      return false;
    }
  }
  return true;
}
