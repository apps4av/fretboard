import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/main.dart';
import 'package:fretboard/music/music.dart';
import 'package:fretboard/state/fretboard_controller.dart';

Future<void> pumpApp(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const FretboardApp());
  await tester.pumpAndSettle();
}

void main() {
  const Size phonePortrait = Size(390, 844);
  const Size desktop = Size(1280, 800);

  group('the app opens on A minor pentatonic in standard tuning', () {
    testWidgets('on a phone, with the controls stacked below the neck',
        (WidgetTester tester) async {
      await pumpApp(tester, phonePortrait);
      expect(find.text('A Minor Pentatonic'), findsOneWidget);
      expect(find.text('STANDARD'), findsOneWidget);
      expect(find.text('A C D E G   ·   1 b3 4 5 b7'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('on a desktop window, with the controls in a side panel',
        (WidgetTester tester) async {
      await pumpApp(tester, desktop);
      expect(find.text('A Minor Pentatonic'), findsOneWidget);
      expect(find.text('STANDARD'), findsOneWidget);
      expect(find.text('Standard'), findsOneWidget);
      expect(find.text('E A D G B E'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('picking a root note renames the selection',
      (WidgetTester tester) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('C'));
    await tester.pumpAndSettle();
    expect(find.text('C Minor Pentatonic'), findsOneWidget);
    expect(find.text('C Eb F G Bb   ·   1 b3 4 5 b7'), findsOneWidget);
  });

  testWidgets('switching to chords offers chords instead of scales',
      (WidgetTester tester) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('Chord'));
    await tester.pumpAndSettle();

    expect(find.text('Am'), findsOneWidget);
    expect(find.text('Minor'), findsOneWidget);
    expect(find.text('A Minor Pentatonic'), findsNothing);
  });

  testWidgets('choosing a tuning from the sheet updates the header',
      (WidgetTester tester) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('Standard'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Drop D'));
    await tester.pumpAndSettle();

    expect(find.text('DROP D'), findsOneWidget);
    expect(find.text('D A D G B E'), findsOneWidget);
  });

  testWidgets('choosing a scale from the sheet updates the header',
      (WidgetTester tester) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('Minor Pentatonic'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dorian'));
    await tester.pumpAndSettle();

    expect(find.text('A Dorian'), findsOneWidget);
    expect(find.text('A B C D E F# G   ·   1 2 b3 4 5 6 b7'), findsOneWidget);
  });

  testWidgets('the left-handed toggle is reflected in the header',
      (WidgetTester tester) async {
    await pumpApp(tester, desktop);
    expect(find.text('LEFT-HANDED'), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.text('LEFT-HANDED'), findsOneWidget);
  });

  testWidgets('dot labels can be switched to degrees',
      (WidgetTester tester) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('Degrees'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the neck reports the position in the header',
      (WidgetTester tester) async {
    await pumpApp(tester, desktop);
    final Offset neckCenter = tester.getCenter(find.byType(CustomPaint).last);
    await tester.tapAt(neckCenter);
    await tester.pumpAndSettle();

    expect(find.textContaining('String '), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('FretboardController', () {
    test('starts on A minor pentatonic in standard tuning', () {
      final FretboardController controller = FretboardController();
      expect(controller.selectionName, 'A Minor Pentatonic');
      expect(controller.noteSet.noteSummary, 'A C D E G');
      expect(controller.tuning.name, 'Standard');
      expect(controller.fretboard.fretCount, 12);
    });

    test('changing the root keeps the scale', () {
      final FretboardController controller = FretboardController()
        ..root = const Note(Letter.c);
      expect(controller.selectionName, 'C Minor Pentatonic');
      expect(controller.noteSet.noteSummary, 'C Eb F G Bb');
    });

    test('picking a chord switches the mode', () {
      final FretboardController controller = FretboardController()
        ..chord = dominantSeventh;
      expect(controller.mode, SelectionMode.chord);
      expect(controller.selectionName, 'A7');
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

    test('tapping the same position twice clears the readout', () {
      final FretboardController controller = FretboardController();
      final FretboardNote note =
          controller.fretboard.noteAt(0, 5, controller.noteSet);
      controller.focusedNote = note;
      expect(controller.focusedNote, isNotNull);
      controller.focusedNote = note;
      expect(controller.focusedNote, isNull);
    });

    test('changing the selection clears the readout', () {
      final FretboardController controller = FretboardController();
      controller.focusedNote =
          controller.fretboard.noteAt(0, 5, controller.noteSet);
      controller.scale = majorScale;
      expect(controller.focusedNote, isNull);
    });
  });
}
