import 'package:flutter/material.dart';

import '../music/music.dart';
import '../state/fretboard_controller.dart';
import '../theme.dart';
import 'fretboard_geometry.dart';
import 'fretboard_painter.dart';

/// The neck itself: a painted fretboard that reports taps back as positions,
/// or records freehand marks when the pencil is on.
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
        final bool pencil = controller.pencilEnabled;

        return Stack(
          children: <Widget>[
            Positioned.fill(
              child: MouseRegion(
                cursor: pencil
                    ? SystemMouseCursors.precise
                    : SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: pencil
                      ? null
                      : (TapUpDetails details) {
                          final (int, int)? hit = geometry.hitTest(
                            details.localPosition,
                          );
                          if (hit == null) return;
                          final FretboardNote note = controller.fretboard
                              .noteAt(hit.$1, hit.$2, controller.noteSet);
                          controller.toggleSelectedNote(note);
                        },
                  onPanStart: pencil
                      ? (DragStartDetails details) {
                          controller.startStroke(
                            geometry.sketchFromLocal(details.localPosition),
                          );
                        }
                      : null,
                  onPanUpdate: pencil
                      ? (DragUpdateDetails details) {
                          controller.appendStroke(
                            geometry.sketchFromLocal(details.localPosition),
                          );
                        }
                      : null,
                  onPanEnd: pencil
                      ? (DragEndDetails _) => controller.endStroke()
                      : null,
                  onPanCancel: pencil ? controller.endStroke : null,
                  child: CustomPaint(
                    size: size,
                    painter: FretboardPainter(
                      fretboard: controller.fretboard,
                      noteSet: controller.noteSet,
                      leftHanded: controller.leftHanded,
                      focusedNote: controller.focusedNote,
                      selectedNotes: controller.selectedNotes,
                      cagedWindows: controller.cagedWindows,
                      cagedShape: controller.caged,
                      barreFrets: controller.cagedBarreFrets,
                      mutedStrings: controller.mutedStrings,
                      strokes: controller.strokes,
                      sketchRevision: controller.sketchRevision,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Plays the notes currently selected on the neck.
class PlayButton extends StatelessWidget {
  const PlayButton({super.key, required this.controller, required this.onPlay});

  final FretboardController controller;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final bool enabled = controller.selectedNotes.isNotEmpty;
    return _SketchButton(
      tooltip: 'Play selected notes',
      icon: Icons.play_arrow_rounded,
      background: enabled ? FretboardColors.accent : Colors.black,
      onTap: enabled ? onPlay : null,
    );
  }
}

/// Pencil and clear buttons for freehand marks on the neck.
class SketchTools extends StatelessWidget {
  const SketchTools({super.key, required this.controller});

  final FretboardController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (controller.strokes.isNotEmpty) ...<Widget>[
          _SketchButton(
            tooltip: 'Clear scribbles',
            icon: Icons.delete_outline_rounded,
            background: Colors.black,
            onTap: controller.clearStrokes,
          ),
          const SizedBox(width: 6),
        ],
        _SketchButton(
          tooltip: controller.pencilEnabled ? 'Stop scribbling' : 'Pencil',
          icon: Icons.edit_rounded,
          background: controller.pencilEnabled
              ? FretboardColors.sketch
              : Colors.black,
          onTap: controller.togglePencil,
        ),
      ],
    );
  }
}

class _SketchButton extends StatelessWidget {
  const _SketchButton({
    required this.tooltip,
    required this.icon,
    required this.background,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color background;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: FretboardColors.border),
            ),
            child: Icon(
              icon,
              size: 18,
              color: onTap == null
                  ? Colors.white.withValues(alpha: 0.35)
                  : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
