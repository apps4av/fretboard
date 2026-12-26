import 'degree.dart';

/// Groups used to organize the chord picker.
enum ChordFamily {
  triads('Triads'),
  sevenths('Sevenths'),
  extended('Extended & Added'),
  other('Other');

  const ChordFamily(this.label);

  final String label;
}

/// A chord quality, defined by its chord tones relative to a root.
class ChordType {
  const ChordType({
    required this.name,
    required this.symbol,
    required this.degrees,
    required this.family,
  });

  final String name;

  /// Suffix appended to the root to name the chord, such as `m7` in `Am7`.
  final String symbol;

  final List<Degree> degrees;
  final ChordFamily family;

  int get noteCount => degrees.length;

  /// Highest inversion this chord can take. Triads stop at the 2nd, seventh
  /// chords and ninths at the 3rd, and a power chord at the 1st.
  int get maxInversion {
    final int tones = degrees.length < 4 ? degrees.length : 4;
    return tones - 1;
  }

  /// The chord tone that sits in the bass for [inversion], counting 0 as root
  /// position.
  Degree bassDegree(int inversion) {
    RangeError.checkValueInInterval(inversion, 0, maxInversion, 'inversion');
    return degrees[inversion];
  }

  @override
  String toString() => name;
}

const ChordType majorTriad = ChordType(
  name: 'Major',
  symbol: '',
  family: ChordFamily.triads,
  degrees: <Degree>[Degree(1), Degree(3), Degree(5)],
);

const ChordType minorTriad = ChordType(
  name: 'Minor',
  symbol: 'm',
  family: ChordFamily.triads,
  degrees: <Degree>[Degree(1), Degree(3, -1), Degree(5)],
);

const ChordType diminishedTriad = ChordType(
  name: 'Diminished',
  symbol: 'dim',
  family: ChordFamily.triads,
  degrees: <Degree>[Degree(1), Degree(3, -1), Degree(5, -1)],
);

const ChordType augmentedTriad = ChordType(
  name: 'Augmented',
  symbol: 'aug',
  family: ChordFamily.triads,
  degrees: <Degree>[Degree(1), Degree(3), Degree(5, 1)],
);

const ChordType suspendedSecond = ChordType(
  name: 'Suspended 2nd',
  symbol: 'sus2',
  family: ChordFamily.triads,
  degrees: <Degree>[Degree(1), Degree(2), Degree(5)],
);

const ChordType suspendedFourth = ChordType(
  name: 'Suspended 4th',
  symbol: 'sus4',
  family: ChordFamily.triads,
  degrees: <Degree>[Degree(1), Degree(4), Degree(5)],
);

const ChordType powerChord = ChordType(
  name: 'Power Chord',
  symbol: '5',
  family: ChordFamily.triads,
  degrees: <Degree>[Degree(1), Degree(5)],
);

const ChordType dominantSeventh = ChordType(
  name: 'Dominant 7th',
  symbol: '7',
  family: ChordFamily.sevenths,
  degrees: <Degree>[Degree(1), Degree(3), Degree(5), Degree(7, -1)],
);

const ChordType majorSeventh = ChordType(
  name: 'Major 7th',
  symbol: 'maj7',
  family: ChordFamily.sevenths,
  degrees: <Degree>[Degree(1), Degree(3), Degree(5), Degree(7)],
);

const ChordType minorSeventh = ChordType(
  name: 'Minor 7th',
  symbol: 'm7',
  family: ChordFamily.sevenths,
  degrees: <Degree>[Degree(1), Degree(3, -1), Degree(5), Degree(7, -1)],
);

const ChordType minorMajorSeventh = ChordType(
  name: 'Minor Major 7th',
  symbol: 'mMaj7',
  family: ChordFamily.sevenths,
  degrees: <Degree>[Degree(1), Degree(3, -1), Degree(5), Degree(7)],
);

const ChordType halfDiminishedSeventh = ChordType(
  name: 'Half Diminished 7th',
  symbol: 'm7b5',
  family: ChordFamily.sevenths,
  degrees: <Degree>[Degree(1), Degree(3, -1), Degree(5, -1), Degree(7, -1)],
);

const ChordType diminishedSeventh = ChordType(
  name: 'Diminished 7th',
  symbol: 'dim7',
  family: ChordFamily.sevenths,
  degrees: <Degree>[Degree(1), Degree(3, -1), Degree(5, -1), Degree(7, -2)],
);

const ChordType majorSixth = ChordType(
  name: 'Major 6th',
  symbol: '6',
  family: ChordFamily.extended,
  degrees: <Degree>[Degree(1), Degree(3), Degree(5), Degree(6)],
);

const ChordType minorSixth = ChordType(
  name: 'Minor 6th',
  symbol: 'm6',
  family: ChordFamily.extended,
  degrees: <Degree>[Degree(1), Degree(3, -1), Degree(5), Degree(6)],
);

const ChordType addNinth = ChordType(
  name: 'Added 9th',
  symbol: 'add9',
  family: ChordFamily.extended,
  degrees: <Degree>[Degree(1), Degree(3), Degree(5), Degree(9)],
);

const ChordType dominantNinth = ChordType(
  name: 'Dominant 9th',
  symbol: '9',
  family: ChordFamily.extended,
  degrees: <Degree>[Degree(1), Degree(3), Degree(5), Degree(7, -1), Degree(9)],
);

const ChordType majorNinth = ChordType(
  name: 'Major 9th',
  symbol: 'maj9',
  family: ChordFamily.extended,
  degrees: <Degree>[Degree(1), Degree(3), Degree(5), Degree(7), Degree(9)],
);

const ChordType minorNinth = ChordType(
  name: 'Minor 9th',
  symbol: 'm9',
  family: ChordFamily.extended,
  degrees: <Degree>[
    Degree(1),
    Degree(3, -1),
    Degree(5),
    Degree(7, -1),
    Degree(9),
  ],
);

const ChordType dominantSeventhSharpNine = ChordType(
  name: 'Dominant 7#9',
  symbol: '7#9',
  family: ChordFamily.other,
  degrees: <Degree>[
    Degree(1),
    Degree(3),
    Degree(5),
    Degree(7, -1),
    Degree(9, 1),
  ],
);

const ChordType dominantSeventhFlatNine = ChordType(
  name: 'Dominant 7b9',
  symbol: '7b9',
  family: ChordFamily.other,
  degrees: <Degree>[
    Degree(1),
    Degree(3),
    Degree(5),
    Degree(7, -1),
    Degree(9, -1),
  ],
);

const ChordType dominantSeventhSuspendedFourth = ChordType(
  name: 'Dominant 7sus4',
  symbol: '7sus4',
  family: ChordFamily.other,
  degrees: <Degree>[Degree(1), Degree(4), Degree(5), Degree(7, -1)],
);

/// Every chord offered in the picker, in the order it is shown.
const List<ChordType> allChordTypes = <ChordType>[
  majorTriad,
  minorTriad,
  diminishedTriad,
  augmentedTriad,
  suspendedSecond,
  suspendedFourth,
  powerChord,
  dominantSeventh,
  majorSeventh,
  minorSeventh,
  minorMajorSeventh,
  halfDiminishedSeventh,
  diminishedSeventh,
  majorSixth,
  minorSixth,
  addNinth,
  dominantNinth,
  majorNinth,
  minorNinth,
  dominantSeventhSharpNine,
  dominantSeventhFlatNine,
  dominantSeventhSuspendedFourth,
];
