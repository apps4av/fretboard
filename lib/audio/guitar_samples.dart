import 'dart:math' as math;

import '../music/music.dart';

/// One guitar picking sample, plus the playback rate needed to sound [pitch].
class GuitarSample {
  const GuitarSample({
    required this.assetPath,
    required this.playbackRate,
    required this.sampledMidi,
  });

  /// Path under `assets/`, such as `guitar/INSGuitarSteel_StringA_Vel02_A2_01.m4a`.
  final String assetPath;

  /// 1.0 when the file is already at the requested pitch.
  final double playbackRate;

  /// MIDI note actually recorded in the file.
  final int sampledMidi;
}

/// Steel-string names matching the sample filenames, low E first.
const List<String> guitarSampleStrings = <String>[
  'LowE',
  'A',
  'D',
  'G',
  'B',
  'HighE',
];

/// MIDI notes recorded on each string. The low E set skips B2.
const List<List<int>> guitarSampleMidis = <List<int>>[
  <int>[
    40,
    41,
    42,
    43,
    44,
    45,
    46,
    48,
    49,
    50,
    51,
    52,
    53,
    54,
    55,
    56,
    57,
    58,
    59,
    60,
  ],
  <int>[
    45,
    46,
    47,
    48,
    49,
    50,
    51,
    52,
    53,
    54,
    55,
    56,
    57,
    58,
    59,
    60,
    61,
    62,
    63,
    64,
    65,
  ],
  <int>[
    50,
    51,
    52,
    53,
    54,
    55,
    56,
    57,
    58,
    59,
    60,
    61,
    62,
    63,
    64,
    65,
    66,
    67,
    68,
    69,
    70,
  ],
  <int>[
    55,
    56,
    57,
    58,
    59,
    60,
    61,
    62,
    63,
    64,
    65,
    66,
    67,
    68,
    69,
    70,
    71,
    72,
    73,
    74,
    75,
  ],
  <int>[
    59,
    60,
    61,
    62,
    63,
    64,
    65,
    66,
    67,
    68,
    69,
    70,
    71,
    72,
    73,
    74,
    75,
    76,
    77,
    78,
    79,
  ],
  <int>[
    64,
    65,
    66,
    67,
    68,
    69,
    70,
    71,
    72,
    73,
    74,
    75,
    76,
    77,
    78,
    79,
    80,
    81,
    82,
    83,
    84,
  ],
];

/// Filename token for a MIDI note, with sharps written as `s` (`As2`, `Cs3`).
String guitarSampleNoteToken(int midi) {
  final Pitch pitch = Pitch.fromMidi(midi);
  final String accidental = pitch.note.accidental == 1 ? 's' : '';
  return '${pitch.note.letter.name}$accidental${pitch.octave}';
}

/// Asset path for a recorded note on [stringIndex].
String guitarSampleAssetPath(int stringIndex, int midi) {
  return 'guitar/INSGuitarSteel_String${guitarSampleStrings[stringIndex]}'
      '_Vel02_${guitarSampleNoteToken(midi)}_01.m4a';
}

/// Picks the picking sample for [stringIndex] at [pitch].
///
/// Prefers the recording of that string. If that exact pitch was not recorded,
/// the nearest sample on the same string is shifted.
GuitarSample guitarSampleFor(int stringIndex, Pitch pitch) {
  final int string = stringIndex.clamp(0, guitarSampleStrings.length - 1);
  final List<int> recorded = guitarSampleMidis[string];
  final int midi = pitch.midi;
  int sampled = recorded.first;
  int bestDistance = (midi - sampled).abs();
  for (final int candidate in recorded) {
    final int distance = (midi - candidate).abs();
    if (distance < bestDistance) {
      sampled = candidate;
      bestDistance = distance;
    }
  }
  final double rate = sampled == midi
      ? 1.0
      : math.pow(2, (midi - sampled) / 12).toDouble();
  return GuitarSample(
    assetPath: guitarSampleAssetPath(string, sampled),
    playbackRate: rate,
    sampledMidi: sampled,
  );
}
