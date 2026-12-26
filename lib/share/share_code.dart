import 'dart:math';

/// Characters used in a share code. Ambiguous glyphs such as `0`, `O`, `1`
/// and `I` are left out so a code is easy to read aloud or type.
const String shareCodeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Length of the code one person reads out and the other types in.
const int shareCodeLength = 6;

final Random _random = Random.secure();

/// A fresh share code, such as `K7M2QP`.
String generateShareCode() {
  return String.fromCharCodes(<int>[
    for (int i = 0; i < shareCodeLength; i++)
      shareCodeAlphabet.codeUnitAt(_random.nextInt(shareCodeAlphabet.length)),
  ]);
}

/// Upper-cases [input] and strips spaces or dashes so `k7m-2qp` matches
/// `K7M2QP`. Returns null when the result is not a valid code.
String? normalizeShareCode(String input) {
  final String compact = input.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
  if (compact.length != shareCodeLength) return null;
  for (int i = 0; i < compact.length; i++) {
    if (!shareCodeAlphabet.contains(compact[i])) return null;
  }
  return compact;
}

/// PeerJS id for a share [code]. The prefix keeps these ids apart from other
/// apps on the public signaling server.
String peerIdForShareCode(String code) => 'fretboard$code';
