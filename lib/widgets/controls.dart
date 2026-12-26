import 'package:flutter/material.dart';

import '../music/music.dart';
import '../share/share_session.dart';
import '../state/fretboard_controller.dart';
import '../theme.dart';
import 'pickers.dart';
import 'share_panel.dart';

/// The stack of controls: what to show, in what key, in what tuning, and how
/// to draw it. Scrolls, so it fits a phone in portrait and a side panel in
/// landscape alike.
class ControlPanel extends StatelessWidget {
  const ControlPanel({
    super.key,
    required this.controller,
    required this.session,
  });

  final FretboardController controller;
  final ShareSession session;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      children: <Widget>[
        SegmentedToggle<SelectionMode>(
          values: SelectionMode.values,
          selected: controller.mode,
          labelOf: (SelectionMode mode) => mode.label,
          onChanged: (SelectionMode mode) => controller.mode = mode,
        ),
        const SizedBox(height: 14),
        const SectionLabel('Root note'),
        const SizedBox(height: 8),
        _RootNotePicker(controller: controller),
        if (controller.mode != SelectionMode.notes) ...<Widget>[
          const SizedBox(height: 16),
          SectionLabel(
            controller.mode == SelectionMode.scale ? 'Scale' : 'Chord',
          ),
          const SizedBox(height: 8),
          PickerTile(
            title: controller.selectionTypeName,
            subtitle: controller.noteSet.degreeSummary,
            onTap: () => controller.mode == SelectionMode.scale
                ? showScalePicker(context, controller)
                : showChordPicker(context, controller),
          ),
        ],
        if (controller.mode == SelectionMode.chord) ...<Widget>[
          const SizedBox(height: 16),
          const SectionLabel('Inversion'),
          const SizedBox(height: 8),
          SegmentedToggle<int>(
            values: <int>[
              for (
                int index = 0;
                index <= controller.chord.maxInversion;
                index++
              )
                index,
            ],
            selected: controller.inversion,
            labelOf: inversionLabel,
            onChanged: (int value) => controller.inversion = value,
          ),
        ],
        const SizedBox(height: 16),
        const SectionLabel('CAGED'),
        const SizedBox(height: 8),
        PickerTile(
          title: controller.cagedName,
          subtitle: _cagedSubtitle(controller),
          onTap: () => showCagedPicker(context, controller),
        ),
        const SizedBox(height: 16),
        const SectionLabel('Tuning'),
        const SizedBox(height: 8),
        PickerTile(
          title: controller.tuning.name,
          subtitle: controller.tuning.stringSummary,
          onTap: () => showTuningPicker(context, controller),
        ),
        const SizedBox(height: 16),
        _LeftHandedSwitch(controller: controller),
        const SizedBox(height: 16),
        SharePanel(session: session),
      ],
    );
  }
}

String _cagedSubtitle(FretboardController controller) {
  final CagedShape? shape = controller.caged;
  if (shape == null) return 'Five shapes across the neck';
  return cagedPositionSummary(
    shape: shape,
    root: controller.root,
    tuning: controller.tuning,
    fretCount: controller.fretboard.fretCount,
  );
}

class _RootNotePicker extends StatelessWidget {
  const _RootNotePicker({required this.controller});

  final FretboardController controller;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (final Note note in rootNoteChoices)
          _NoteChip(
            note: note,
            selected: note == controller.root,
            onTap: () => controller.root = note,
          ),
      ],
    );
  }
}

class _NoteChip extends StatelessWidget {
  const _NoteChip({
    required this.note,
    required this.selected,
    required this.onTap,
  });

  final Note note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? FretboardColors.root : FretboardColors.surfaceRaised,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          width: 42,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected ? FretboardColors.root : FretboardColors.border,
            ),
          ),
          child: Text(
            note.name,
            style: TextStyle(
              color: selected
                  ? FretboardColors.rootDark
                  : FretboardColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

class _LeftHandedSwitch extends StatelessWidget {
  const _LeftHandedSwitch({required this.controller});

  final FretboardController controller;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FretboardColors.surfaceRaised,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () => controller.leftHanded = !controller.leftHanded,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: FretboardColors.border),
          ),
          child: Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Left-handed',
                  style: TextStyle(
                    color: FretboardColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              Switch(
                value: controller.leftHanded,
                onChanged: (bool value) => controller.leftHanded = value,
                activeThumbColor: FretboardColors.accentDark,
                activeTrackColor: FretboardColors.accent,
                inactiveThumbColor: FretboardColors.textMuted,
                inactiveTrackColor: FretboardColors.surface,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small all-caps heading above a group of controls.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: FretboardColors.textMuted,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
      ),
    );
  }
}

/// A row of mutually exclusive options, sized to the available width.
class SegmentedToggle<T> extends StatelessWidget {
  const SegmentedToggle({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: FretboardColors.surface,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: FretboardColors.border),
      ),
      child: Row(
        children: <Widget>[
          for (final T value in values)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == selected
                        ? FretboardColors.accent
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    labelOf(value),
                    style: TextStyle(
                      color: value == selected
                          ? FretboardColors.accentDark
                          : FretboardColors.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A tappable row showing the current choice, which opens a picker sheet.
class PickerTile extends StatelessWidget {
  const PickerTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FretboardColors.surfaceRaised,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: FretboardColors.border),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        color: FretboardColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: FretboardColors.textMuted,
                        fontSize: 11.5,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.expand_more_rounded,
                color: FretboardColors.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
