# Fretboard

An interactive guitar fretboard visualizer built with Flutter. Pick a root note
and a scale or chord, and every place it falls on the neck lights up — with note
names or scale degrees on the dots, and the roots picked out in gold.

Phone first, for iOS and Android, and it runs in a desktop browser too.

## What it does

- **A neck drawn to scale.** Six strings and 12 frets — one full octave, after
  which every shape repeats — laid out side on with the nut at the left, the low
  E along the bottom and the high E along the top. Proportional fret spacing, a
  bone nut, position inlays, fret numbers and strings that thicken towards the
  low E.
- **Scales and chords.** 14 scales — major, natural minor, the five other modes,
  major and minor pentatonic, major and minor blues, harmonic and melodic minor,
  whole tone — and 22 chord qualities from triads and sevenths through ninths
  and altered dominants.
- **Note names or degrees.** Put note names on the dots, switch to scale degrees
  to see where the b3 and the b7 sit, or clear the labels entirely.
- **Eight tunings.** Standard, drop D, open G, half step down, full step down,
  DADGAD, open D and open E. The shapes follow the tuning.
- **Left-handed mode.** Mirrors the neck, putting the nut on the right.
- **Tap any position** to read back the string, fret, pitch and the degree it
  plays in the current selection.
- **Responsive.** Portrait stacks the controls under the neck; landscape and
  desktop move them into a side panel so the neck gets the full width.

## Running it

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install)
(3.35 or newer, Dart 3.9+). Check your setup with `flutter doctor`.

```bash
flutter pub get
```

In a browser:

```bash
flutter run -d chrome
```

On a connected phone or simulator:

```bash
flutter devices        # see what is attached
flutter run            # or: flutter run -d <device-id>
```

Release builds:

```bash
flutter build apk          # Android
flutter build ios          # iOS, needs Xcode on macOS
flutter build web          # web, output in build/web
```

To serve a web build locally:

```bash
flutter build web
python3 -m http.server 8080 --directory build/web
```

## Tests

```bash
flutter test
```

119 tests cover the music theory, the neck geometry and the screen itself.

## How the code is laid out

```
lib/
  music/          Pure Dart music theory, no Flutter imports
    note.dart         Spelled notes (C#, Bbb) and pitches (E2, A4)
    degree.dart       Scale degrees, and how they spell against a root
    scale.dart        Scale definitions
    chord.dart        Chord definitions
    tuning.dart       Open-string tunings
    note_set.dart     A root plus degrees: what is highlighted
    fretboard.dart    Maps a note set onto strings and frets
    music.dart        Barrel export
  widgets/
    fretboard_geometry.dart   Where everything sits on the neck
    fretboard_painter.dart    The CustomPainter that draws it
    fretboard_view.dart       The neck widget, including tap handling
    controls.dart             Root, scale, tuning and display controls
    pickers.dart              Bottom-sheet pickers
  screens/
    home_screen.dart  Responsive layout and header

  state/
    fretboard_controller.dart  What the user has selected
  theme.dart          Colors and text styles
  main.dart           Entry point
test/
  music/            Unit tests for the theory, with no widgets involved
  widgets/          Geometry tests
  app_test.dart     Widget tests and controller tests
```

The music theory is deliberately free of any Flutter dependency, so it can be
tested — and reused — on its own.

### A note on spelling

Notes carry a letter and an accidental rather than a single number, so the app
can name them the way a player would. The b3 of A is C, not B#; F# major spells
its seventh E#, not F; and a C diminished 7th spells its seventh Bbb. Degrees
know how many letters they sit above the root, and the accidental follows.

### A note on fret spacing

Real fret spacing shrinks geometrically — each fret sits where the remaining
string length is divided by the twelfth root of two, which puts the twelfth fret
at the halfway point. Drawn exactly, the top frets get tight for a labelled dot,
so the layout blends a little uniform spacing into the true spacing. The neck
keeps the taper of a real one while fret 12 stays readable.
# fretboard
