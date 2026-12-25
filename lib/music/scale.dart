import 'degree.dart';

/// Groups used to organize the scale picker.
enum ScaleFamily {
  common('Common'),
  pentatonicAndBlues('Pentatonic & Blues'),
  modes('Modes'),
  other('Other');

  const ScaleFamily(this.label);

  final String label;
}

/// A scale pattern, defined by its degrees relative to a root.
class ScaleType {
  const ScaleType({
    required this.name,
    required this.degrees,
    required this.family,
    this.shortName,
  });

  final String name;

  /// Abbreviated name used where space is tight, such as the header.
  final String? shortName;

  final List<Degree> degrees;
  final ScaleFamily family;

  String get compactName => shortName ?? name;

  int get noteCount => degrees.length;

  @override
  String toString() => name;
}

const ScaleType majorScale = ScaleType(
  name: 'Major (Ionian)',
  shortName: 'Major',
  family: ScaleFamily.common,
  degrees: <Degree>[
    Degree(1),
    Degree(2),
    Degree(3),
    Degree(4),
    Degree(5),
    Degree(6),
    Degree(7),
  ],
);

const ScaleType naturalMinorScale = ScaleType(
  name: 'Natural Minor (Aeolian)',
  shortName: 'Minor',
  family: ScaleFamily.common,
  degrees: <Degree>[
    Degree(1),
    Degree(2),
    Degree(3, -1),
    Degree(4),
    Degree(5),
    Degree(6, -1),
    Degree(7, -1),
  ],
);

const ScaleType majorPentatonicScale = ScaleType(
  name: 'Major Pentatonic',
  family: ScaleFamily.pentatonicAndBlues,
  degrees: <Degree>[
    Degree(1),
    Degree(2),
    Degree(3),
    Degree(5),
    Degree(6),
  ],
);

const ScaleType minorPentatonicScale = ScaleType(
  name: 'Minor Pentatonic',
  family: ScaleFamily.pentatonicAndBlues,
  degrees: <Degree>[
    Degree(1),
    Degree(3, -1),
    Degree(4),
    Degree(5),
    Degree(7, -1),
  ],
);

const ScaleType minorBluesScale = ScaleType(
  name: 'Minor Blues',
  family: ScaleFamily.pentatonicAndBlues,
  degrees: <Degree>[
    Degree(1),
    Degree(3, -1),
    Degree(4),
    Degree(5, -1),
    Degree(5),
    Degree(7, -1),
  ],
);

const ScaleType majorBluesScale = ScaleType(
  name: 'Major Blues',
  family: ScaleFamily.pentatonicAndBlues,
  degrees: <Degree>[
    Degree(1),
    Degree(2),
    Degree(3, -1),
    Degree(3),
    Degree(5),
    Degree(6),
  ],
);

const ScaleType dorianScale = ScaleType(
  name: 'Dorian',
  family: ScaleFamily.modes,
  degrees: <Degree>[
    Degree(1),
    Degree(2),
    Degree(3, -1),
    Degree(4),
    Degree(5),
    Degree(6),
    Degree(7, -1),
  ],
);

const ScaleType phrygianScale = ScaleType(
  name: 'Phrygian',
  family: ScaleFamily.modes,
  degrees: <Degree>[
    Degree(1),
    Degree(2, -1),
    Degree(3, -1),
    Degree(4),
    Degree(5),
    Degree(6, -1),
    Degree(7, -1),
  ],
);

const ScaleType lydianScale = ScaleType(
  name: 'Lydian',
  family: ScaleFamily.modes,
  degrees: <Degree>[
    Degree(1),
    Degree(2),
    Degree(3),
    Degree(4, 1),
    Degree(5),
    Degree(6),
    Degree(7),
  ],
);

const ScaleType mixolydianScale = ScaleType(
  name: 'Mixolydian',
  family: ScaleFamily.modes,
  degrees: <Degree>[
    Degree(1),
    Degree(2),
    Degree(3),
    Degree(4),
    Degree(5),
    Degree(6),
    Degree(7, -1),
  ],
);

const ScaleType locrianScale = ScaleType(
  name: 'Locrian',
  family: ScaleFamily.modes,
  degrees: <Degree>[
    Degree(1),
    Degree(2, -1),
    Degree(3, -1),
    Degree(4),
    Degree(5, -1),
    Degree(6, -1),
    Degree(7, -1),
  ],
);

const ScaleType harmonicMinorScale = ScaleType(
  name: 'Harmonic Minor',
  family: ScaleFamily.other,
  degrees: <Degree>[
    Degree(1),
    Degree(2),
    Degree(3, -1),
    Degree(4),
    Degree(5),
    Degree(6, -1),
    Degree(7),
  ],
);

const ScaleType melodicMinorScale = ScaleType(
  name: 'Melodic Minor',
  family: ScaleFamily.other,
  degrees: <Degree>[
    Degree(1),
    Degree(2),
    Degree(3, -1),
    Degree(4),
    Degree(5),
    Degree(6),
    Degree(7),
  ],
);

const ScaleType wholeToneScale = ScaleType(
  name: 'Whole Tone',
  family: ScaleFamily.other,
  degrees: <Degree>[
    Degree(1),
    Degree(2),
    Degree(3),
    Degree(4, 1),
    Degree(6, -1),
    Degree(7, -1),
  ],
);

/// Every scale offered in the picker, in the order it is shown.
const List<ScaleType> allScaleTypes = <ScaleType>[
  majorScale,
  naturalMinorScale,
  majorPentatonicScale,
  minorPentatonicScale,
  minorBluesScale,
  majorBluesScale,
  dorianScale,
  phrygianScale,
  lydianScale,
  mixolydianScale,
  locrianScale,
  harmonicMinorScale,
  melodicMinorScale,
  wholeToneScale,
];
