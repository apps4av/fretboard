# Fretboard

An interactive guitar fretboard visualizer built with Flutter. Pick a root note
and a scale or chord, and every place it falls on the neck lights up — or switch
to Notes to see every position labelled. Note names sit on the dots, the degree
number sits beside each note, and the roots are picked out in gold.

Phone first, for iOS and Android, and it runs in a desktop browser too.

Live web app: [https://apps4av.github.io/fretboard/](https://apps4av.github.io/fretboard/)

## What it does

- **A neck drawn to scale.** Six strings and 15 frets, laid out side on with the
  nut at the left, the low E along the bottom and the high E along the top.
  Proportional fret spacing, a bone nut, position inlays, fret numbers and
  strings that thicken towards the low E.
- **Scales, chords and notes.** 14 scales — major, natural minor, the five other
  modes, major and minor pentatonic, major and minor blues, harmonic and melodic
  minor, whole tone — 22 chord qualities from triads and sevenths through ninths
  and altered dominants, and a Notes view that labels every fret on the neck.
- **CAGED positions.** Isolate the C, A, G, E or D shape for the current root.
  The matching fret window lights up, the barre fret is marked in gold, and
  only the notes inside the box stay labelled. Every open-string note stays
  visible at the nut, including on muted strings and in front of a barre. A
  muted string is dimmed and marked with `x`, so it is clear not to play it.
- **Chord inversions.** Put the 3rd, 5th or 7th in the bass. The header uses
  slash-chord names such as `Am/C`, and the bass notes are marked in rose.
- **Note names and degrees.** Each highlighted dot shows the note name, with the
  scale or chord degree sitting beside it.
- **Eight tunings.** Standard, drop D, open G, half step down, full step down,
  DADGAD, open D and open E. The shapes follow the tuning.
- **Left-handed mode.** Mirrors the neck, putting the nut on the right.
- **Tap any position** to select or unselect that note, and to read back the
  string, fret, pitch and the degree it plays in the current selection.
- **Play.** The play button in the top right sounds every selected note from
  steel-string picking samples. When two screens are sharing, Play sounds on
  both.
- **Pencil.** Turn on the pencil in the top right and scribble freehand marks
  in green. The delete button next to it removes them. When two screens are
  sharing, the marks travel with every other change.
- **Responsive.** Portrait stacks the controls under the neck; landscape and
  desktop move them into a side panel so the neck gets the full width.
- **Share a screen.** In a browser, one person generates a 4-letter code
  and the other types it in. After that the two screens stay in sync: either
  person can change the root, scale, chord, CAGED shape, tuning or selected
  notes, and the other sees the same change. Play sounds on both screens. The
  browsers talk directly to
  each other; a public signaling service is used only to introduce them.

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

Pushes to `master` build the web app and publish it to GitHub Pages.

## Tests

```bash
flutter test
```

The tests cover the music theory, the neck geometry and the screen itself.

## How the code is laid out

```
lib/
  music/          Pure Dart music theory, no Flutter imports
    note.dart         Spelled notes (C#, Bbb) and pitches (E2, A4)
    degree.dart       Scale degrees, and how they spell against a root
    scale.dart        Scale definitions
    chord.dart        Chord definitions
    caged.dart        CAGED shapes and the fret windows they occupy
    chord_voicing.dart  Guitar fingerings for each CAGED shape
    tuning.dart       Open-string tunings
    note_set.dart     A root plus degrees: what is highlighted, including all notes
    fretboard.dart    Maps a note set onto strings and frets
    music.dart        Barrel export
  audio/
    guitar_samples.dart       Maps a string and pitch onto a picking sample
    note_player.dart          Plays the selected guitar notes from those samples
  widgets/
    fretboard_geometry.dart   Where everything sits on the neck
    fretboard_painter.dart    The CustomPainter that draws it
    fretboard_view.dart       The neck widget, including tap and pencil handling
    controls.dart             Root, scale, chord, notes, tuning and display controls
    pickers.dart              Bottom-sheet pickers
    share_panel.dart          Host or join a shared screen
  screens/
    home_screen.dart  Responsive layout and header

  share/
    share_session.dart        Keeps two browsers on the same screen
    share_transport_web.dart  Peer-to-peer WebRTC data channel
    fretboard_snapshot.dart   The choices that travel between peers
  state/
    fretboard_controller.dart  What the user has selected
    sketch.dart               Freehand marks on the neck
  theme.dart          Colors and text styles
  main.dart           Entry point
assets/
  guitar/             Steel-string picking samples, one file per string and note
test/
  music/            Unit tests for the theory, with no widgets involved
  widgets/          Geometry tests
  app_test.dart     Widget tests and controller tests
```

The music theory is deliberately free of any Flutter dependency, so it can be
tested — and reused — on its own.

### A note on spelling

Note names on the neck, in the header, and in the root picker use sharps only:
C, C#, D, D#, E, F, F#, G, G#, A, A#, B. Degree labels still use flats where
the interval is a flat degree, such as `b3`.

### A note on fret spacing

Real fret spacing shrinks geometrically — each fret sits where the remaining
string length is divided by the twelfth root of two, which puts the twelfth fret
at the halfway point. Drawn exactly, the top frets get tight for a labelled dot,
so the layout blends a little uniform spacing into the true spacing. The neck
keeps the taper of a real one while the top frets stay readable.
# fretboard
