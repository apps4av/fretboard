import 'note.dart';

/// An open-string tuning, listed from the lowest-sounding string to the
/// highest, so index 0 is the 6th string on a six-string guitar.
class Tuning {
  const Tuning({required this.name, required this.strings, this.description});

  final String name;

  /// Short note about what the tuning is used for, shown beside its name.
  final String? description;

  final List<Pitch> strings;

  int get stringCount => strings.length;

  /// Open-string names from lowest to highest, such as `E A D G B E`.
  String get stringSummary =>
      strings.map((Pitch pitch) => pitch.note.name).join(' ');

  /// The pitch sounded by [fret] on [stringIndex], counting the open string as
  /// fret 0.
  Pitch pitchAt(int stringIndex, int fret) {
    RangeError.checkValidIndex(stringIndex, strings, 'stringIndex');
    if (fret < 0) {
      throw RangeError.value(fret, 'fret', 'Fret numbers start at 0');
    }
    return strings[stringIndex].transpose(fret);
  }

  /// Creates a tuning from pitch names such as `['E2', 'A2', 'D3']`.
  factory Tuning.fromNames(
    String name,
    List<String> pitchNames, {
    String? description,
  }) {
    return Tuning(
      name: name,
      description: description,
      strings: pitchNames.map(Pitch.parse).toList(growable: false),
    );
  }

  @override
  String toString() => '$name ($stringSummary)';
}

final Tuning standardTuning = Tuning.fromNames('Standard', const <String>[
  'E2',
  'A2',
  'D3',
  'G3',
  'B3',
  'E4',
], description: 'The default six-string tuning');

final Tuning dropDTuning = Tuning.fromNames('Drop D', const <String>[
  'D2',
  'A2',
  'D3',
  'G3',
  'B3',
  'E4',
], description: 'Standard with the 6th string down a whole step');

final Tuning openGTuning = Tuning.fromNames('Open G', const <String>[
  'D2',
  'G2',
  'D3',
  'G3',
  'B3',
  'D4',
], description: 'Open strings sound a G major chord');

final Tuning halfStepDownTuning = Tuning.fromNames(
  'Half Step Down',
  const <String>['D#2', 'G#2', 'C#3', 'F#3', 'A#3', 'D#4'],
  description: 'Standard lowered by one semitone',
);

final Tuning fullStepDownTuning = Tuning.fromNames(
  'Full Step Down',
  const <String>['D2', 'G2', 'C3', 'F3', 'A3', 'D4'],
  description: 'Standard lowered by a whole step',
);

final Tuning dadgadTuning = Tuning.fromNames('DADGAD', const <String>[
  'D2',
  'A2',
  'D3',
  'G3',
  'A3',
  'D4',
], description: 'Modal tuning used in folk and Celtic playing');

final Tuning openDTuning = Tuning.fromNames('Open D', const <String>[
  'D2',
  'A2',
  'D3',
  'F#3',
  'A3',
  'D4',
], description: 'Open strings sound a D major chord');

final Tuning openETuning = Tuning.fromNames('Open E', const <String>[
  'E2',
  'B2',
  'E3',
  'G#3',
  'B3',
  'E4',
], description: 'Open strings sound an E major chord');

/// Every tuning offered in the picker, in the order it is shown.
final List<Tuning> allTunings = List<Tuning>.unmodifiable(<Tuning>[
  standardTuning,
  dropDTuning,
  openGTuning,
  halfStepDownTuning,
  fullStepDownTuning,
  dadgadTuning,
  openDTuning,
  openETuning,
]);
