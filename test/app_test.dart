import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/audio/note_player.dart';
import 'package:fretboard/main.dart';
import 'package:fretboard/widgets/fretboard_view.dart';
import 'package:fretboard/music/music.dart';
import 'package:fretboard/state/fretboard_controller.dart';

late SilentNotePlayer silentPlayer;

Future<void> pumpApp(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  silentPlayer = SilentNotePlayer();
  await tester.pumpWidget(FretboardApp(notePlayer: silentPlayer));
  await tester.pumpAndSettle();
}

void main() {
  const Size phonePortrait = Size(390, 844);
  const Size desktop = Size(1280, 800);

  group('the app opens on A Notes in standard tuning', () {
    testWidgets('on a phone, with the controls stacked below the neck', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, phonePortrait);
      expect(find.text('A Notes'), findsOneWidget);
      expect(find.text('STANDARD'), findsOneWidget);
      expect(
        find.text(
          'A A# B C C# D D# E F F# G G#   ·   1 b2 2 b3 3 4 b5 5 b6 6 b7 7',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('on a desktop window, with the controls in a side panel', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, desktop);
      expect(find.text('A Notes'), findsOneWidget);
      expect(find.text('STANDARD'), findsOneWidget);
      expect(find.text('Standard'), findsOneWidget);
      expect(find.text('E A D G B E'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('picking a root note renames the selection', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('C'));
    await tester.pumpAndSettle();
    expect(find.text('C Notes'), findsOneWidget);
    expect(
      find.text(
        'C C# D D# E F F# G G# A A# B   ·   1 b2 2 b3 3 4 b5 5 b6 6 b7 7',
      ),
      findsOneWidget,
    );
  });

  testWidgets('switching to chords offers chords instead of scales', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('Chord'));
    await tester.pumpAndSettle();

    expect(find.text('A'), findsWidgets);
    expect(find.text('Major'), findsOneWidget);
    expect(find.text('A C# E   ·   1 3 5'), findsOneWidget);
    expect(find.text('A Notes'), findsNothing);
    expect(find.text('INVERSION'), findsOneWidget);
    expect(find.text('All shapes'), findsOneWidget);
  });

  testWidgets('a first inversion is named as a slash chord', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('Chord'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1st'));
    await tester.pumpAndSettle();

    expect(find.text('A/C#'), findsOneWidget);
    expect(find.text('C# E A   ·   1 3 5'), findsOneWidget);
  });

  testWidgets('choosing a CAGED shape names it in the header', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('All shapes'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('E shape'));
    await tester.pumpAndSettle();

    expect(find.text('E SHAPE'), findsOneWidget);
    expect(find.text('BARRE 5'), findsOneWidget);
    expect(find.text('E shape'), findsOneWidget);
    expect(find.text('frets 5–7  ·  barre fret 5'), findsOneWidget);
  });

  testWidgets('notes mode labels every pitch from the root', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);

    expect(find.text('A Notes'), findsOneWidget);
    expect(find.text('NOTES'), findsOneWidget);
    expect(
      find.text(
        'A A# B C C# D D# E F F# G G#   ·   1 b2 2 b3 3 4 b5 5 b6 6 b7 7',
      ),
      findsOneWidget,
    );
    expect(find.text('Minor Pentatonic'), findsNothing);
    expect(find.text('A Minor Pentatonic'), findsNothing);
  });

  testWidgets('notes mode fits on a phone', (WidgetTester tester) async {
    await pumpApp(tester, phonePortrait);

    expect(find.text('A Notes'), findsOneWidget);
    expect(find.text('Minor Pentatonic'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('choosing a tuning from the sheet updates the header', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('Standard'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Drop D'));
    await tester.pumpAndSettle();

    expect(find.text('DROP D'), findsOneWidget);
    expect(find.text('D A D G B E'), findsOneWidget);
  });

  testWidgets('choosing a scale from the sheet updates the header', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('Scale'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Minor Pentatonic'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dorian'));
    await tester.pumpAndSettle();

    expect(find.text('A Dorian'), findsOneWidget);
    expect(find.text('A B C D E F# G   ·   1 2 b3 4 5 6 b7'), findsOneWidget);
  });

  testWidgets('the left-handed toggle is reflected in the header', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);
    expect(find.text('LEFT-HANDED'), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.text('LEFT-HANDED'), findsOneWidget);
  });

  testWidgets('tapping the neck reports the position in the header', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);
    final Offset neckCenter = tester.getCenter(find.byType(FretboardView));
    await tester.tapAt(neckCenter);
    await tester.pumpAndSettle();

    expect(find.textContaining('String '), findsOneWidget);
    expect(silentPlayer.played, isEmpty);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Play selected notes'));
    await tester.pumpAndSettle();
    expect(silentPlayer.played, hasLength(1));
  });

  testWidgets('tapping a selected note unselects it', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);
    final Offset neckCenter = tester.getCenter(find.byType(FretboardView));
    await tester.tapAt(neckCenter);
    await tester.pumpAndSettle();
    expect(find.textContaining('String '), findsOneWidget);

    await tester.tapAt(neckCenter);
    await tester.pumpAndSettle();
    expect(find.textContaining('String '), findsNothing);
    expect(silentPlayer.played, isEmpty);
  });

  testWidgets('the pencil draws on the neck instead of selecting a note', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, desktop);
    expect(find.byTooltip('Pencil'), findsOneWidget);

    await tester.tap(find.byTooltip('Pencil'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Stop scribbling'), findsOneWidget);

    final Offset neckCenter = tester.getCenter(find.byType(FretboardView));
    await tester.timedDragFrom(
      neckCenter,
      const Offset(48, 18),
      const Duration(milliseconds: 180),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('String '), findsNothing);
    expect(find.byTooltip('Clear scribbles'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear scribbles'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clear scribbles'), findsNothing);
  });

  group('FretboardController', () {
    test('starts on A Notes in standard tuning', () {
      final FretboardController controller = FretboardController();
      expect(controller.mode, SelectionMode.notes);
      expect(controller.selectionName, 'A Notes');
      expect(controller.noteSet.noteSummary, 'A A# B C C# D D# E F F# G G#');
      expect(controller.chord, majorTriad);
      expect(controller.tuning.name, 'Standard');
      expect(controller.fretboard.fretCount, 15);
    });

    test('changing the root keeps notes mode', () {
      final FretboardController controller = FretboardController()
        ..root = const Note(Letter.c);
      expect(controller.mode, SelectionMode.notes);
      expect(controller.selectionName, 'C Notes');
      expect(controller.noteSet.noteSummary, 'C C# D D# E F F# G G# A A# B');
    });

    test('picking a chord switches the mode', () {
      final FretboardController controller = FretboardController()
        ..chord = dominantSeventh;
      expect(controller.mode, SelectionMode.chord);
      expect(controller.selectionName, 'A7');
    });

    test('changing the inversion renames the chord', () {
      final FretboardController controller = FretboardController()
        ..chord = minorTriad
        ..inversion = 1;
      expect(controller.selectionName, 'Am/C');
      expect(controller.noteSet.noteSummary, 'C E A');
    });

    test('a smaller chord clamps an inversion it cannot play', () {
      final FretboardController controller = FretboardController()
        ..chord = dominantSeventh
        ..inversion = 3
        ..chord = minorTriad;
      expect(controller.inversion, 2);
      expect(controller.selectionName, 'Am/E');
    });

    test('a CAGED shape follows the current root', () {
      final FretboardController controller = FretboardController()
        ..caged = CagedShape.e;
      expect(controller.cagedName, 'E shape');
      expect(
        controller.cagedWindows!.map(
          (FretWindow window) => '${window.start}-${window.end}',
        ),
        <String>['5-7'],
      );
    });

    test('A major mutes the low E even with every shape showing', () {
      final FretboardController controller = FretboardController()
        ..chord = majorTriad;
      expect(controller.mutedStrings, <bool>[
        true,
        false,
        false,
        false,
        false,
        false,
      ]);
    });

    test('C major A shape mutes only the low E', () {
      final FretboardController controller = FretboardController()
        ..root = const Note(Letter.c)
        ..chord = majorTriad
        ..caged = CagedShape.a;
      expect(controller.mutedStrings, <bool>[
        true,
        false,
        false,
        false,
        false,
        false,
      ]);
    });

    test('A major marks the muted low E even with every shape showing', () {
      final FretboardController controller = FretboardController()
        ..chord = majorTriad;
      expect(controller.stringMarkers, <String?>[
        'x',
        '0',
        null,
        null,
        null,
        '0',
      ]);
    });

    test('every muted string is marked with x', () {
      final FretboardController controller = FretboardController()
        ..root = const Note(Letter.d)
        ..chord = majorTriad;
      expect(controller.stringMarkers, <String?>[
        'x',
        'x',
        '0',
        null,
        null,
        null,
      ]);

      controller
        ..root = const Note(Letter.c)
        ..chord = powerChord
        ..caged = CagedShape.d
        ..inversion = 1;
      expect(controller.stringMarkers[0], 'x');
      expect(controller.stringMarkers[1], 'x');
      expect(controller.stringMarkers[5], 'x');
      expect(controller.mutesOpenString(0), isTrue);
      expect(controller.mutesOpenString(1), isTrue);
      expect(controller.mutesOpenString(5), isTrue);
    });

    test('notes mode highlights every pitch class', () {
      final FretboardController controller = FretboardController();
      expect(controller.selectionName, 'A Notes');
      expect(controller.noteSet.kindLabel, 'Notes');
      expect(controller.noteSet.noteSummary, 'A A# B C C# D D# E F F# G G#');
      expect(
        controller.fretboard.notesIn(controller.noteSet).length,
        controller.fretboard.allNotes(controller.noteSet).length,
      );
    });

    test('the note set is cached until the selection changes', () {
      final FretboardController controller = FretboardController();
      final NoteSet first = controller.noteSet;
      expect(identical(controller.noteSet, first), isTrue);

      controller.root = const Note(Letter.d);
      expect(identical(controller.noteSet, first), isFalse);
    });

    test('changing the tuning rebuilds the fretboard', () {
      final FretboardController controller = FretboardController();
      final Fretboard first = controller.fretboard;
      controller.tuning = dropDTuning;
      expect(identical(controller.fretboard, first), isFalse);
      expect(controller.fretboard.tuning.name, 'Drop D');
    });

    test('tapping the same position twice unselects it', () {
      final FretboardController controller = FretboardController();
      final FretboardNote note = controller.fretboard.noteAt(
        0,
        5,
        controller.noteSet,
      );
      controller.toggleSelectedNote(note);
      expect(controller.selectedNotes, hasLength(1));
      expect(controller.focusedNote, isNotNull);
      controller.toggleSelectedNote(note);
      expect(controller.selectedNotes, isEmpty);
      expect(controller.focusedNote, isNull);
    });

    test('several notes can be selected one by one', () {
      final FretboardController controller = FretboardController();
      controller.toggleSelectedNote(
        controller.fretboard.noteAt(0, 5, controller.noteSet),
      );
      controller.toggleSelectedNote(
        controller.fretboard.noteAt(1, 5, controller.noteSet),
      );
      expect(controller.selectedNotes, hasLength(2));
      expect(controller.isNoteSelected(0, 5), isTrue);
      expect(controller.isNoteSelected(1, 5), isTrue);
    });

    test('changing the selection clears the readout', () {
      final FretboardController controller = FretboardController();
      controller.toggleSelectedNote(
        controller.fretboard.noteAt(0, 5, controller.noteSet),
      );
      controller.scale = majorScale;
      expect(controller.focusedNote, isNull);
      expect(controller.selectedNotes, isEmpty);
    });

    test('the pencil records a stroke and can clear it', () {
      final FretboardController controller = FretboardController();
      expect(controller.pencilEnabled, isFalse);

      controller.togglePencil();
      controller.startStroke(const Offset(0.2, 0.4));
      controller.appendStroke(const Offset(0.3, 0.5));
      controller.endStroke();

      expect(controller.pencilEnabled, isTrue);
      expect(controller.strokes, hasLength(1));
      expect(controller.strokes.first.points, hasLength(2));

      controller.clearStrokes();
      expect(controller.strokes, isEmpty);
    });
  });
}
