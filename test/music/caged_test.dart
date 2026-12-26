import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/music/music.dart';

List<String> windowsOf(CagedShape shape, Note root) => shape
    .windowsFor(root: root, tuning: standardTuning, fretCount: 12)
    .map((FretWindow window) => '${window.start}-${window.end}')
    .toList();

List<String?> _markers(String rootName, ChordType chord) {
  final Note root = Note.parse(rootName);
  final CagedShape shape = homeCagedShape(
    root: root,
    tuning: standardTuning,
    fretCount: 15,
  )!;
  final ChordVoicing voicing = chordVoicingFor(
    root: root,
    chord: chord,
    shape: shape,
    tuning: standardTuning,
    fretCount: 15,
  );
  return <String?>[
    for (int string = 0; string < 6; string++) voicing.markerFor(string),
  ];
}

void main() {
  const Note c = Note(Letter.c);
  const Note a = Note(Letter.a);

  group('CAGED windows in standard tuning', () {
    test('C major sits in the five shapes from the nut up', () {
      expect(windowsOf(CagedShape.c, c), <String>['0-3', '12-15']);
      expect(windowsOf(CagedShape.a, c), <String>['3-5']);
      expect(windowsOf(CagedShape.g, c), <String>['5-8']);
      expect(windowsOf(CagedShape.e, c), <String>['8-10']);
      expect(windowsOf(CagedShape.d, c), <String>['10-13']);
    });

    test('A major starts on the open A shape', () {
      expect(windowsOf(CagedShape.a, a), <String>['0-2', '12-14']);
      expect(windowsOf(CagedShape.g, a), <String>['2-5']);
      expect(windowsOf(CagedShape.e, a), <String>['5-7']);
      expect(windowsOf(CagedShape.d, a), <String>['7-10']);
      expect(windowsOf(CagedShape.c, a), <String>['9-12']);
    });

    test('a window covers its own frets and no others', () {
      const FretWindow window = FretWindow(5, 8);
      expect(window.contains(5), isTrue);
      expect(window.contains(8), isTrue);
      expect(window.contains(4), isFalse);
      expect(window.contains(9), isFalse);
    });

    test('no selected shape leaves every fret in play', () {
      expect(fretInWindows(0, null), isTrue);
      expect(fretInWindows(7, null), isTrue);
      expect(fretInWindows(4, const <FretWindow>[FretWindow(5, 8)]), isFalse);
    });

    test('A major marks the low E muted and the open A and high E played', () {
      expect(_markers('A', majorTriad), <String?>[
        'x',
        '0',
        null,
        null,
        null,
        '0',
      ]);
    });

    test('every root marks muted and open strings from its home voicing', () {
      const Map<String, List<String?>> major = <String, List<String?>>{
        'C': <String?>['x', null, null, '0', null, '0'],
        'C#': <String?>['x', null, null, null, null, null],
        'D': <String?>['x', 'x', '0', null, null, null],
        'D#': <String?>['x', 'x', null, null, null, null],
        'E': <String?>['0', null, null, null, '0', '0'],
        'F': <String?>[null, null, null, null, null, null],
        'F#': <String?>[null, null, null, null, null, null],
        'G': <String?>[null, null, '0', '0', '0', null],
        'G#': <String?>[null, null, null, null, null, null],
        'A': <String?>['x', '0', null, null, null, '0'],
        'A#': <String?>['x', null, null, null, null, null],
        'B': <String?>['x', null, null, null, null, null],
      };
      const Map<String, List<String?>> minor = <String, List<String?>>{
        'A': <String?>['x', '0', null, null, null, '0'],
        'D': <String?>['x', 'x', '0', null, null, null],
        'E': <String?>['0', null, null, '0', '0', '0'],
        'C': <String?>['x', null, null, '0', null, null],
        'G': <String?>[null, null, '0', '0', null, null],
      };
      const Map<String, List<String?>> seventh = <String, List<String?>>{
        'A': <String?>['x', '0', null, '0', null, '0'],
        'C': <String?>['x', null, null, null, null, '0'],
        'D': <String?>['x', 'x', '0', null, null, null],
        'E': <String?>['0', null, '0', null, '0', '0'],
        'G': <String?>[null, null, '0', '0', '0', null],
      };

      for (final MapEntry<String, List<String?>> row in major.entries) {
        expect(_markers(row.key, majorTriad), row.value, reason: row.key);
      }
      for (final MapEntry<String, List<String?>> row in minor.entries) {
        expect(_markers(row.key, minorTriad), row.value, reason: '${row.key}m');
      }
      for (final MapEntry<String, List<String?>> row in seventh.entries) {
        expect(
          _markers(row.key, dominantSeventh),
          row.value,
          reason: '${row.key}7',
        );
      }

      expect(_markers('A', powerChord), <String?>[
        'x',
        '0',
        null,
        null,
        'x',
        'x',
      ]);
      expect(_markers('D', powerChord), <String?>[
        'x',
        'x',
        '0',
        null,
        null,
        'x',
      ]);
      expect(_markers('E', powerChord), <String?>[
        '0',
        null,
        null,
        'x',
        'x',
        'x',
      ]);
    });

    test('C and A mute the low E, D mutes the low E and A', () {
      expect(CagedShape.c.mutesString(0), isTrue);
      expect(CagedShape.a.mutesString(0), isTrue);
      expect(CagedShape.d.mutesString(0), isTrue);
      expect(CagedShape.d.mutesString(1), isTrue);
      expect(CagedShape.e.mutesString(0), isFalse);
      expect(CagedShape.g.mutesString(0), isFalse);
      expect(CagedShape.d.mutesString(2), isFalse);
    });
  });

  group('CAGED barres', () {
    List<int> barresOf(CagedShape shape, Note root) =>
        shape.barreFretsFor(root: root, tuning: standardTuning, fretCount: 12);

    test('A major barres the movable shapes and leaves the open A shape', () {
      expect(barresOf(CagedShape.a, a), <int>[12]);
      expect(barresOf(CagedShape.g, a), <int>[2]);
      expect(barresOf(CagedShape.e, a), <int>[5]);
      expect(barresOf(CagedShape.d, a), <int>[7]);
      expect(barresOf(CagedShape.c, a), <int>[9]);
    });

    test('C major barres every shape except the open C', () {
      expect(barresOf(CagedShape.c, c), <int>[12]);
      expect(barresOf(CagedShape.a, c), <int>[3]);
      expect(barresOf(CagedShape.g, c), <int>[5]);
      expect(barresOf(CagedShape.e, c), <int>[8]);
      expect(barresOf(CagedShape.d, c), <int>[10]);
    });

    test('every root barres at the fret its open shape moves to', () {
      const Map<String, Map<String, int>> chart = <String, Map<String, int>>{
        'C': <String, int>{'C': 0, 'A': 3, 'G': 5, 'E': 8, 'D': 10},
        'C#': <String, int>{'C': 1, 'A': 4, 'G': 6, 'E': 9, 'D': 11},
        'D': <String, int>{'C': 2, 'A': 5, 'G': 7, 'E': 10, 'D': 0},
        'D#': <String, int>{'C': 3, 'A': 6, 'G': 8, 'E': 11, 'D': 1},
        'E': <String, int>{'C': 4, 'A': 7, 'G': 9, 'E': 0, 'D': 2},
        'F': <String, int>{'C': 5, 'A': 8, 'G': 10, 'E': 1, 'D': 3},
        'F#': <String, int>{'C': 6, 'A': 9, 'G': 11, 'E': 2, 'D': 4},
        'G': <String, int>{'C': 7, 'A': 10, 'G': 0, 'E': 3, 'D': 5},
        'G#': <String, int>{'C': 8, 'A': 11, 'G': 1, 'E': 4, 'D': 6},
        'A': <String, int>{'C': 9, 'A': 0, 'G': 2, 'E': 5, 'D': 7},
        'A#': <String, int>{'C': 10, 'A': 1, 'G': 3, 'E': 6, 'D': 8},
        'B': <String, int>{'C': 11, 'A': 2, 'G': 4, 'E': 7, 'D': 9},
      };

      List<int> expectedBarres(int openFret, int fretCount) {
        final List<int> frets = <int>[];
        int fret = openFret == 0 ? 12 : openFret;
        while (fret <= fretCount) {
          frets.add(fret);
          fret += 12;
        }
        return frets;
      }

      for (final MapEntry<String, Map<String, int>> row in chart.entries) {
        final Note root = Note.parse(row.key);
        for (final CagedShape shape in allCagedShapes) {
          final int openFret = row.value[shape.letter]!;
          for (final int fretCount in <int>[12, 15]) {
            expect(
              shape.barreFretsFor(
                root: root,
                tuning: standardTuning,
                fretCount: fretCount,
              ),
              expectedBarres(openFret, fretCount),
              reason: '${row.key} ${shape.name} on a $fretCount-fret neck',
            );
          }
        }
      }
    });

    test('drop D moves only the shapes rooted on the sixth string', () {
      const Note cNote = Note(Letter.c);
      expect(
        CagedShape.e.barreFretsFor(
          root: cNote,
          tuning: dropDTuning,
          fretCount: 15,
        ),
        <int>[10],
      );
      expect(
        CagedShape.g.barreFretsFor(
          root: cNote,
          tuning: dropDTuning,
          fretCount: 15,
        ),
        <int>[7],
      );
      expect(
        CagedShape.a.barreFretsFor(
          root: cNote,
          tuning: dropDTuning,
          fretCount: 15,
        ),
        <int>[3, 15],
      );
      expect(
        CagedShape.d.barreFretsFor(
          root: cNote,
          tuning: dropDTuning,
          fretCount: 15,
        ),
        <int>[10],
      );
    });
  });
}
