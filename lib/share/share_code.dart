import 'dart:math';

/// Letters used in a share code.
const String shareCodeAlphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

/// Length of the code one person reads out and the other types in.
const int shareCodeLength = 4;

final Random _random = Random.secure();

/// A fresh share code, such as `KMQP`.
String generateShareCode() {
  return String.fromCharCodes(<int>[
    for (int i = 0; i < shareCodeLength; i++)
      shareCodeAlphabet.codeUnitAt(_random.nextInt(shareCodeAlphabet.length)),
  ]);
}

/// Upper-cases [input] and strips spaces or dashes so `km-qp` matches
/// `KMQP`. Returns null when the result is not a valid code.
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
