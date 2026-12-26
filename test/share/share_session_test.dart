import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fretboard/audio/note_player.dart';
import 'package:fretboard/music/music.dart';
import 'package:fretboard/share/fretboard_snapshot.dart';
import 'package:fretboard/share/share_code.dart';
import 'package:fretboard/share/share_session.dart';
import 'package:fretboard/share/share_transport.dart';
import 'package:fretboard/state/fretboard_controller.dart';

void main() {
  group('share codes', () {
    test('are four random letters', () {
      final String code = generateShareCode();
      expect(code.length, shareCodeLength);
      expect(normalizeShareCode(code), code);
      expect(RegExp(r'^[A-Z]{4}$').hasMatch(code), isTrue);
    });

    test('ignore spaces, dashes and case', () {
      expect(normalizeShareCode('km-qp'), 'KMQP');
      expect(normalizeShareCode('KM QP'), 'KMQP');
    });

    test('reject digits or the wrong length', () {
      expect(normalizeShareCode('ABC'), isNull);
      expect(normalizeShareCode('AB12'), isNull);
      expect(normalizeShareCode('ABCDE'), isNull);
    });
  });

  group('FretboardSnapshot', () {
    test('round-trips the current screen', () {
      final FretboardController source = FretboardController()
        ..root = const Note(Letter.c)
        ..chord = minorTriad
        ..inversion = 1
        ..caged = CagedShape.e
        ..tuning = dropDTuning
        ..leftHanded = true;
      source.toggleSelectedNote(source.fretboard.noteAt(0, 5, source.noteSet));
      source.startStroke(const Offset(0.25, 0.4));
      source.appendStroke(const Offset(0.4, 0.55));
      source.endStroke();

      final FretboardSnapshot snapshot = FretboardSnapshot.fromController(
        source,
      );
      final FretboardController target = FretboardController();
      expect(snapshot.applyTo(target), isTrue);

      expect(target.root, const Note(Letter.c));
      expect(target.mode, SelectionMode.chord);
      expect(target.chord, minorTriad);
      expect(target.inversion, 1);
      expect(target.caged, CagedShape.e);
      expect(target.tuning.name, 'Drop D');
      expect(target.leftHanded, isTrue);
      expect(target.focusedNote?.stringIndex, 0);
      expect(target.focusedNote?.fret, 5);
      expect(target.selectedNotes, hasLength(1));
      expect(target.isNoteSelected(0, 5), isTrue);
      expect(target.strokes, hasLength(1));
      expect(target.strokes.first.points, hasLength(2));
      expect(FretboardSnapshot.fromJson(snapshot.toJson()), snapshot);
    });
  });

  group('ShareSession', () {
    test('copies the host screen to the guest, then both ways', () async {
      final _LoopbackHub hub = _LoopbackHub();
      final FretboardController hostController = FretboardController()
        ..scale = dorianScale;
      final FretboardController guestController = FretboardController();
      final ShareSession host = ShareSession(
        controller: hostController,
        transportFactory: hub.createTransport,
      );
      final ShareSession guest = ShareSession(
        controller: guestController,
        transportFactory: hub.createTransport,
      );

      final String code = await host.startHosting();
      await guest.join(code);
      await pumpEventQueue();

      expect(host.status, ShareStatus.connected);
      expect(guest.status, ShareStatus.connected);
      expect(guestController.selectionName, 'A Dorian');

      guestController.root = const Note(Letter.c);
      await pumpEventQueue();
      expect(hostController.selectionName, 'C Dorian');

      hostController.leftHanded = true;
      await pumpEventQueue();
      expect(guestController.leftHanded, isTrue);

      guestController.startStroke(const Offset(0.2, 0.3));
      guestController.appendStroke(const Offset(0.35, 0.45));
      guestController.endStroke();
      await pumpEventQueue();
      expect(hostController.strokes, hasLength(1));
      expect(
        hostController.strokes.first.points,
        guestController.strokes.first.points,
      );

      await host.disconnect();
      await guest.disconnect();
      host.dispose();
      guest.dispose();
      hostController.dispose();
      guestController.dispose();
    });

    test('plays the selected notes on the other screen', () async {
      final _LoopbackHub hub = _LoopbackHub();
      final FretboardController hostController = FretboardController();
      final FretboardController guestController = FretboardController();
      final SilentNotePlayer hostPlayer = SilentNotePlayer();
      final SilentNotePlayer guestPlayer = SilentNotePlayer();
      final ShareSession host = ShareSession(
        controller: hostController,
        notePlayer: hostPlayer,
        transportFactory: hub.createTransport,
      );
      final ShareSession guest = ShareSession(
        controller: guestController,
        notePlayer: guestPlayer,
        transportFactory: hub.createTransport,
      );

      hostController.toggleSelectedNote(
        hostController.fretboard.noteAt(1, 0, hostController.noteSet),
      );

      final String code = await host.startHosting();
      await guest.join(code);
      await pumpEventQueue();

      expect(guestController.isNoteSelected(1, 0), isTrue);
      expect(hostPlayer.played, isEmpty);
      expect(guestPlayer.played, isEmpty);

      guestController.toggleSelectedNote(
        guestController.fretboard.noteAt(5, 5, guestController.noteSet),
      );
      await pumpEventQueue();
      expect(hostController.isNoteSelected(5, 5), isTrue);
      expect(hostPlayer.played, isEmpty);
      expect(guestPlayer.played, isEmpty);

      await guest.playSelected();
      await pumpEventQueue();
      expect(guestPlayer.played.map((FretboardNote n) => n.pitch), <Pitch>[
        Pitch.parse('A2'),
        Pitch.parse('A4'),
      ]);
      expect(hostPlayer.played.map((FretboardNote n) => n.pitch), <Pitch>[
        Pitch.parse('A2'),
        Pitch.parse('A4'),
      ]);

      await host.disconnect();
      await guest.disconnect();
      host.dispose();
      guest.dispose();
      hostController.dispose();
      guestController.dispose();
    });
  });
}

class _LoopbackHub {
  final Map<String, _LoopbackTransport> _hosts = <String, _LoopbackTransport>{};

  ShareTransport createTransport() => _LoopbackTransport(this);
}

class _LoopbackTransport implements ShareTransport {
  _LoopbackTransport(this._hub);

  final _LoopbackHub _hub;
  final StreamController<String> _messages =
      StreamController<String>.broadcast();
  final StreamController<ShareTransportEvent> _events =
      StreamController<ShareTransportEvent>.broadcast();

  _LoopbackTransport? _peer;
  String? _code;

  @override
  bool get isSupported => true;

  @override
  Stream<String> get messages => _messages.stream;

  @override
  Stream<ShareTransportEvent> get events => _events.stream;

  @override
  Future<void> host(String code) async {
    _code = code;
    _hub._hosts[code] = this;
  }

  @override
  Future<void> join(String code) async {
    final _LoopbackTransport? host = _hub._hosts[code];
    if (host == null) {
      throw StateError('No screen is sharing that code.');
    }
    _peer = host;
    host._peer = this;
    host._events.add(ShareTransportEvent.connected);
    _events.add(ShareTransportEvent.connected);
  }

  @override
  void send(String message) {
    _peer?._messages.add(message);
  }

  @override
  Future<void> close() async {
    final String? code = _code;
    if (code != null) _hub._hosts.remove(code);
    final _LoopbackTransport? peer = _peer;
    _peer = null;
    if (peer != null) {
      peer._peer = null;
      peer._events.add(ShareTransportEvent.disconnected);
    }
    await _messages.close();
    await _events.close();
  }
}
