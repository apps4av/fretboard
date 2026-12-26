import 'package:flutter/material.dart';

import '../state/fretboard_controller.dart';
import 'fretboard_geometry.dart';
import 'fretboard_painter.dart';

/// The neck itself: a painted fretboard that reports taps back as positions.
class FretboardView extends StatelessWidget {
  const FretboardView({super.key, required this.controller});

  final FretboardController controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Size size = Size(constraints.maxWidth, constraints.maxHeight);
        final FretboardGeometry geometry = FretboardGeometry(
          size: size,
          stringCount: controller.fretboard.stringCount,
          fretCount: controller.fretboard.fretCount,
          leftHanded: controller.leftHanded,
        );

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (TapUpDetails details) {
            final (int, int)? hit = geometry.hitTest(details.localPosition);
            if (hit == null) return;
            controller.focusedNote = controller.fretboard.noteAt(
              hit.$1,
              hit.$2,
              controller.noteSet,
            );
          },
          child: CustomPaint(
            size: size,
            painter: FretboardPainter(
              fretboard: controller.fretboard,
              noteSet: controller.noteSet,
              leftHanded: controller.leftHanded,
              focusedNote: controller.focusedNote,
              cagedWindows: controller.cagedWindows,
              cagedShape: controller.caged,
              barreFrets: controller.cagedBarreFrets,
              mutedStrings: controller.mutedStrings,
            ),
          ),
        );
      },
    );
  }
}
