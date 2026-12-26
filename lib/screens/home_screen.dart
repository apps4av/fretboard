import 'package:flutter/material.dart';

import '../audio/note_player.dart';
import '../music/music.dart';
import '../share/share_session.dart';
import '../state/fretboard_controller.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import '../widgets/fretboard_view.dart';

/// The single screen of the app: a header, the neck, and the controls.
///
/// The neck always lies side on, with the low E along the bottom. Portrait
/// stacks the controls underneath it; anything wider moves them into a side
/// panel so the neck gets the full width.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.session,
    required this.notePlayer,
  });

  final FretboardController controller;
  final ShareSession session;
  final NotePlayer notePlayer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: controller,
          builder: (BuildContext context, _) {
            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool portrait =
                    constraints.maxHeight > constraints.maxWidth;
                return portrait
                    ? _buildPortrait(constraints)
                    : _buildLandscape(constraints);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildPortrait(BoxConstraints constraints) {
    final double panelHeight = (constraints.maxHeight * 0.33)
        .clamp(215.0, 300.0)
        .toDouble();

    return Column(
      children: <Widget>[
        _Header(controller: controller, session: session, compact: true),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: FretboardView(
              controller: controller,
              notePlayer: notePlayer,
            ),
          ),
        ),
        Container(
          height: panelHeight,
          decoration: const BoxDecoration(
            color: FretboardColors.surface,
            border: Border(top: BorderSide(color: FretboardColors.border)),
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: ControlPanel(controller: controller, session: session),
        ),
      ],
    );
  }

  Widget _buildLandscape(BoxConstraints constraints) {
    final double panelWidth = (constraints.maxWidth * 0.28)
        .clamp(250.0, 330.0)
        .toDouble();

    return Row(
      children: <Widget>[
        Container(
          width: panelWidth,
          decoration: const BoxDecoration(
            color: FretboardColors.surface,
            border: Border(right: BorderSide(color: FretboardColors.border)),
          ),
          child: ControlPanel(controller: controller, session: session),
        ),
        Expanded(
          child: Column(
            children: <Widget>[
              _Header(controller: controller, session: session, compact: false),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: FretboardView(
                    controller: controller,
                    notePlayer: notePlayer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.controller,
    required this.session,
    required this.compact,
  });

  final FretboardController controller;
  final ShareSession session;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final NoteSet noteSet = controller.noteSet;
    final FretboardNote? focused = controller.focusedNote;

    return AnimatedBuilder(
      animation: session,
      builder: (BuildContext context, _) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, compact ? 12 : 14, 16, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          noteSet.kindLabel.toUpperCase(),
                          style: const TextStyle(
                            color: FretboardColors.accent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          controller.tuning.name.toUpperCase(),
                          style: const TextStyle(
                            color: FretboardColors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                          ),
                        ),
                        if (controller.caged != null) ...<Widget>[
                          const SizedBox(width: 8),
                          Text(
                            controller.caged!.name.toUpperCase(),
                            style: const TextStyle(
                              color: FretboardColors.textMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            controller.cagedBarreFrets.isEmpty
                                ? 'OPEN SHAPE'
                                : 'BARRE ${controller.cagedBarreFrets.join(', ')}',
                            style: const TextStyle(
                              color: FretboardColors.root,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ],
                        if (controller.leftHanded) ...<Widget>[
                          const SizedBox(width: 8),
                          const Text(
                            'LEFT-HANDED',
                            style: TextStyle(
                              color: FretboardColors.textMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ],
                        if (session.isConnected) ...<Widget>[
                          const SizedBox(width: 8),
                          const Text(
                            'SHARING',
                            style: TextStyle(
                              color: FretboardColors.accent,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      noteSet.name,
                      style: TextStyle(
                        color: FretboardColors.textPrimary,
                        fontSize: compact ? 23 : 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _detail(noteSet, focused),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: focused != null
                            ? FretboardColors.accent
                            : FretboardColors.textSecondary,
                        fontSize: 12.5,
                        letterSpacing: 0.3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SketchTools(controller: controller),
            ],
          ),
        );
      },
    );
  }

  String _detail(NoteSet noteSet, FretboardNote? focused) {
    if (focused != null) return _focusDescription(focused);
    return '${noteSet.noteSummary}   ·   ${noteSet.degreeSummary}';
  }

  /// Describes a tapped position, such as `String 6, fret 5 · A · root`.
  String _focusDescription(FretboardNote note) {
    final int stringNumber =
        controller.fretboard.stringCount - note.stringIndex;
    final String position = note.isOpenString
        ? 'String $stringNumber open'
        : 'String $stringNumber, fret ${note.fret}';
    final String role = note.isRoot
        ? 'root'
        : note.isBass
        ? 'bass'
        : note.isInSet
        ? 'degree ${note.degree!.label}'
        : 'outside the ${controller.noteSet.kindLabel.toLowerCase()}';
    return '$position   ·   ${note.spelledNote.name}${note.pitch.octave}   ·   $role';
  }
}
