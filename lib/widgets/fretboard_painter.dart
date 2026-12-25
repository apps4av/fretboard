import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../music/music.dart';
import '../theme.dart';
import 'fretboard_geometry.dart';

/// Draws the neck: wood, frets, strings, inlays, fret numbers and the notes of
/// the selected scale or chord.
class FretboardPainter extends CustomPainter {
  FretboardPainter({
    required this.fretboard,
    required this.noteSet,
    required this.labelStyle,
    required this.orientation,
    required this.leftHanded,
    required this.focusedNote,
  });

  final Fretboard fretboard;
  final NoteSet noteSet;
  final NoteLabel labelStyle;
  final FretboardOrientation orientation;
  final bool leftHanded;
  final FretboardNote? focusedNote;

  @override
  void paint(Canvas canvas, Size size) {
    final FretboardGeometry geometry = FretboardGeometry(
      size: size,
      stringCount: fretboard.stringCount,
      fretCount: fretboard.fretCount,
      orientation: orientation,
      leftHanded: leftHanded,
    );

    _paintNeck(canvas, geometry);
    _paintInlays(canvas, geometry);
    _paintFrets(canvas, geometry);
    _paintStrings(canvas, geometry);
    _paintFretNumbers(canvas, geometry);
    _paintNotes(canvas, geometry);
  }

  void _paintNeck(Canvas canvas, FretboardGeometry geometry) {
    final Rect neck = geometry.neckRect;
    final RRect rounded = RRect.fromRectAndRadius(neck, const Radius.circular(6));

    // Shade across the strings so the board reads as a curved surface.
    final Paint wood = Paint()
      ..shader = LinearGradient(
        begin: geometry.isVertical ? Alignment.centerLeft : Alignment.topCenter,
        end: geometry.isVertical ? Alignment.centerRight : Alignment.bottomCenter,
        colors: const <Color>[
          FretboardColors.neckDark,
          FretboardColors.neckLight,
          FretboardColors.neckMid,
          FretboardColors.neckDark,
        ],
        stops: const <double>[0.0, 0.3, 0.72, 1.0],
      ).createShader(neck);
    canvas.drawRRect(rounded, wood);

    canvas.save();
    canvas.clipRRect(rounded);
    _paintGrain(canvas, geometry, neck);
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
  void _paintGrain(Canvas canvas, FretboardGeometry geometry, Rect neck) {
    final math.Random random = math.Random(7);
    final Paint paint = Paint()..strokeWidth = 1;
    for (int line = 0; line < 60; line++) {
      final double position = random.nextDouble();
      final double alpha = 0.03 + random.nextDouble() * 0.05;
      paint.color = (random.nextBool() ? Colors.black : Colors.white)
          .withValues(alpha: alpha);
      if (geometry.isVertical) {
        final double x = neck.left + neck.width * position;
        canvas.drawLine(Offset(x, neck.top), Offset(x, neck.bottom), paint);
      } else {
        final double y = neck.top + neck.height * position;
        canvas.drawLine(Offset(neck.left, y), Offset(neck.right, y), paint);
      }
    }
  }

  void _paintInlays(Canvas canvas, FretboardGeometry geometry) {
    final Paint paint = Paint()
      ..color = FretboardColors.inlay.withValues(alpha: 0.5);
    final double inlayRadius =
        math.min(geometry.stringSpacing * 0.17, 7.0).clamp(2.5, 7.0);

    for (int fret = 1; fret <= fretboard.fretCount; fret++) {
      final bool isDouble = doubleInlayFrets.contains(fret);
      if (!isDouble && !singleInlayFrets.contains(fret)) continue;

      final double lengthCoord =
          geometry.lengthCoordinate(geometry.noteFretFraction(fret));
      final double center = geometry.stringCoordinate(0) +
          (geometry.stringCoordinate(fretboard.stringCount - 1) -
                  geometry.stringCoordinate(0)) /
              2;

      if (isDouble) {
        final double gap = geometry.stringSpacing * 1.3;
        for (final double offset in <double>[-gap, gap]) {
          canvas.drawCircle(
            geometry.pointAt(
              lengthCoord: lengthCoord,
              breadthCoord: center + offset,
            ),
            inlayRadius,
            paint,
          );
        }
      } else {
        canvas.drawCircle(
          geometry.pointAt(lengthCoord: lengthCoord, breadthCoord: center),
          inlayRadius,
          paint,
        );
      }
    }
  }

  void _paintFrets(Canvas canvas, FretboardGeometry geometry) {
    final Rect neck = geometry.neckRect;

    for (int fret = 1; fret <= fretboard.fretCount; fret++) {
      final double coord = geometry.lengthCoordinate(geometry.fretFraction(fret));
      final Offset start = geometry.pointAt(
        lengthCoord: coord,
        breadthCoord: geometry.isVertical ? neck.left : neck.top,
      );
      final Offset end = geometry.pointAt(
        lengthCoord: coord,
        breadthCoord: geometry.isVertical ? neck.right : neck.bottom,
      );

      // A dark line just behind the wire gives the fret a little relief.
      canvas.drawLine(
        start.translate(
          geometry.isVertical ? 0 : -1.2,
          geometry.isVertical ? -1.2 : 0,
        ),
        end.translate(
          geometry.isVertical ? 0 : -1.2,
          geometry.isVertical ? -1.2 : 0,
        ),
        Paint()
          ..strokeWidth = 1.6
          ..color = Colors.black.withValues(alpha: 0.35),
      );
      canvas.drawLine(
        start,
        end,
        Paint()
          ..strokeWidth = 1.8
          ..color = FretboardColors.fretWire.withValues(alpha: 0.85),
      );
    }

    // The nut is a thicker bone-colored bar at fret 0.
    final double nutCoord = geometry.lengthCoordinate(0);
    final Offset nutStart = geometry.pointAt(
      lengthCoord: nutCoord,
      breadthCoord: geometry.isVertical ? neck.left : neck.top,
    );
    final Offset nutEnd = geometry.pointAt(
      lengthCoord: nutCoord,
      breadthCoord: geometry.isVertical ? neck.right : neck.bottom,
    );
    canvas.drawLine(
      nutStart,
      nutEnd,
      Paint()
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.square
        ..color = FretboardColors.nut,
    );
  }

  void _paintStrings(Canvas canvas, FretboardGeometry geometry) {
    final Rect neck = geometry.neckRect;
    for (int index = 0; index < fretboard.stringCount; index++) {
      final double breadthCoord = geometry.stringCoordinate(index);
      final double thickness = geometry.stringThickness(index);
      final Offset start = geometry.pointAt(
        lengthCoord: geometry.isVertical ? neck.top : neck.left,
        breadthCoord: breadthCoord,
      );
      final Offset end = geometry.pointAt(
        lengthCoord: geometry.isVertical ? neck.bottom : neck.right,
        breadthCoord: breadthCoord,
      );

      canvas.drawLine(
        start.translate(1.2, 1.2),
        end.translate(1.2, 1.2),
        Paint()
          ..strokeWidth = thickness
          ..color = Colors.black.withValues(alpha: 0.35),
      );
      canvas.drawLine(
        start,
        end,
        Paint()
          ..strokeWidth = thickness
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              FretboardColors.stringColor.withValues(alpha: 0.78),
              FretboardColors.stringColor.withValues(alpha: 0.5),
            ],
          ).createShader(neck),
      );
    }
  }

  void _paintFretNumbers(Canvas canvas, FretboardGeometry geometry) {
    final double fontSize =
        (geometry.numberLane * 0.42).clamp(8.0, 12.0).toDouble();

    for (int fret = 1; fret <= fretboard.fretCount; fret++) {
      final bool marked = singleInlayFrets.contains(fret) ||
          doubleInlayFrets.contains(fret);
      final double lengthCoord =
          geometry.lengthCoordinate(geometry.noteFretFraction(fret));

      final TextPainter painter = _textPainter(
        '$fret',
        TextStyle(
          color: marked
              ? FretboardColors.textSecondary
              : FretboardColors.textMuted,
          fontSize: fontSize,
          fontWeight: marked ? FontWeight.w700 : FontWeight.w500,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      );

      // Numbers sit in the lane beside the neck, centered on their fret.
      final Offset center = geometry.isVertical
          ? Offset(geometry.numberLane / 2, lengthCoord)
          : Offset(lengthCoord, geometry.numberLane / 2);
      painter.paint(
        canvas,
        center - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  void _paintNotes(Canvas canvas, FretboardGeometry geometry) {
    for (int string = 0; string < fretboard.stringCount; string++) {
      for (int fret = 0; fret <= fretboard.fretCount; fret++) {
        final FretboardNote note = fretboard.noteAt(string, fret, noteSet);
        final bool focused = focusedNote != null &&
            focusedNote!.stringIndex == string &&
            focusedNote!.fret == fret;
        // Open strings are always named, so the neck reads as a tuning even
        // where the open note is outside the selection.
        if (!note.isInSet && !focused && fret != 0) continue;
        _paintNote(canvas, geometry, note, focused: focused);
      }
    }
  }

  void _paintNote(
    Canvas canvas,
    FretboardGeometry geometry,
    FretboardNote note, {
    required bool focused,
  }) {
    final Offset center = geometry.noteCenter(note.stringIndex, note.fret);
    final double radius = geometry.dotRadius(note.fret);

    final Color fill = switch ((note.isInSet, note.isRoot)) {
      (false, _) => FretboardColors.surfaceRaised,
      (true, true) => FretboardColors.root,
      (true, false) => FretboardColors.accent,
    };
    final Color textColor = switch ((note.isInSet, note.isRoot)) {
      (false, _) => FretboardColors.textSecondary,
      (true, true) => FretboardColors.rootDark,
      (true, false) => FretboardColors.accentDark,
    };

    // Roots carry a glow so they stand out from the other scale tones even
    // when the dots are small.
    if (note.isRoot) {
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
        ..strokeWidth = note.isRoot ? 1.6 : 1.0
        ..color = Colors.white.withValues(alpha: note.isRoot ? 0.6 : 0.22),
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

    final String text = note.isInSet
        ? note.label(labelStyle)
        : note.pitch.note.name;
    if (text.isEmpty) return;
    _paintLabel(canvas, center, radius, text, textColor);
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
    TextPainter painter = _textPainter(
      text,
      TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        height: 1,
      ),
    );

    final double available = radius * 1.72;
    if (painter.width > available) {
      fontSize *= available / painter.width;
      painter = _textPainter(
        text,
        TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      );
    }

    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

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
      old.labelStyle != labelStyle ||
      old.orientation != orientation ||
      old.leftHanded != leftHanded ||
      old.focusedNote?.stringIndex != focusedNote?.stringIndex ||
      old.focusedNote?.fret != focusedNote?.fret;
}
