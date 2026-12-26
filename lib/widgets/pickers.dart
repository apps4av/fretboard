import 'package:flutter/material.dart';

import '../music/music.dart';
import '../state/fretboard_controller.dart';
import '../theme.dart';

Future<void> showScalePicker(
  BuildContext context,
  FretboardController controller,
) {
  return _showPickerSheet<ScaleType>(
    context: context,
    title: 'Scale',
    items: allScaleTypes,
    groupOf: (ScaleType scale) => scale.family.label,
    titleOf: (ScaleType scale) => scale.name,
    subtitleOf: (ScaleType scale) =>
        NoteSet.scale(controller.root, scale).noteSummary,
    isSelected: (ScaleType scale) =>
        identical(scale, controller.scale) &&
        controller.mode == SelectionMode.scale,
    onSelected: (ScaleType scale) => controller.scale = scale,
  );
}

Future<void> showChordPicker(
  BuildContext context,
  FretboardController controller,
) {
  return _showPickerSheet<ChordType>(
    context: context,
    title: 'Chord',
    items: allChordTypes,
    groupOf: (ChordType chord) => chord.family.label,
    titleOf: (ChordType chord) =>
        '${controller.root.name}${chord.symbol}  ·  ${chord.name}',
    subtitleOf: (ChordType chord) =>
        NoteSet.chord(controller.root, chord).noteSummary,
    isSelected: (ChordType chord) =>
        identical(chord, controller.chord) &&
        controller.mode == SelectionMode.chord,
    onSelected: (ChordType chord) => controller.chord = chord,
  );
}

Future<void> showCagedPicker(
  BuildContext context,
  FretboardController controller,
) {
  return _showPickerSheet<CagedShape?>(
    context: context,
    title: 'CAGED',
    items: <CagedShape?>[null, ...allCagedShapes],
    groupOf: (CagedShape? shape) => shape == null ? 'Neck' : 'Shapes',
    titleOf: (CagedShape? shape) => shape?.name ?? 'All shapes',
    subtitleOf: (CagedShape? shape) {
      if (shape == null) return 'Show every position on the neck';
      return cagedPositionSummary(
        shape: shape,
        root: controller.root,
        tuning: controller.tuning,
        fretCount: controller.fretboard.fretCount,
      );
    },
    isSelected: (CagedShape? shape) => shape == controller.caged,
    onSelected: (CagedShape? shape) => controller.caged = shape,
  );
}

Future<void> showTuningPicker(
  BuildContext context,
  FretboardController controller,
) {
  return _showPickerSheet<Tuning>(
    context: context,
    title: 'Tuning',
    items: allTunings,
    groupOf: (Tuning tuning) => 'Six string',
    titleOf: (Tuning tuning) => tuning.name,
    subtitleOf: (Tuning tuning) =>
        '${tuning.stringSummary}  ·  ${tuning.description ?? ''}',
    isSelected: (Tuning tuning) => identical(tuning, controller.tuning),
    onSelected: (Tuning tuning) => controller.tuning = tuning,
  );
}

/// A bottom sheet of grouped options, which is the easiest picker to reach
/// one-handed on a phone.
Future<void> _showPickerSheet<T>({
  required BuildContext context,
  required String title,
  required List<T> items,
  required String Function(T item) groupOf,
  required String Function(T item) titleOf,
  required String Function(T item) subtitleOf,
  required bool Function(T item) isSelected,
  required ValueChanged<T> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: FretboardColors.surface,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (BuildContext sheetContext) {
      final List<Widget> rows = <Widget>[];
      String? lastGroup;
      for (final T item in items) {
        final String group = groupOf(item);
        if (group != lastGroup) {
          rows.add(
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                lastGroup == null ? 6 : 18,
                20,
                6,
              ),
              child: Text(
                group.toUpperCase(),
                style: const TextStyle(
                  color: FretboardColors.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          );
          lastGroup = group;
        }
        rows.add(
          _PickerRow(
            title: titleOf(item),
            subtitle: subtitleOf(item),
            selected: isSelected(item),
            onTap: () {
              onSelected(item);
              Navigator.of(sheetContext).pop();
            },
          ),
        );
      }

      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.78,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: FretboardColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: FretboardColors.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Flexible(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 12),
                  shrinkWrap: true,
                  children: rows,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        color: selected
            ? FretboardColors.accent.withValues(alpha: 0.12)
            : Colors.transparent,
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      color: selected
                          ? FretboardColors.accent
                          : FretboardColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: FretboardColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_rounded,
                color: FretboardColors.accent,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
