import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../audio/note_player.dart';
import '../music/music.dart';
import '../state/fretboard_controller.dart';
import 'fretboard_snapshot.dart';
import 'share_code.dart';
import 'share_transport.dart';
import 'share_transport_factory.dart';

/// Where a share session is in its life.
enum ShareStatus { idle, hosting, joining, connected, error }

/// Keeps two browsers on the same fretboard by sending each change to the
/// other over a peer-to-peer data channel.
class ShareSession extends ChangeNotifier {
  ShareSession({
    required this.controller,
    this.notePlayer,
    ShareTransport Function()? transportFactory,
  }) : _transportFactory = transportFactory ?? createShareTransport,
       isSupported = transportFactory != null || kIsWeb {
    controller.addListener(_onLocalChange);
  }

  final FretboardController controller;

  /// Plays notes when the other screen presses Play.
  final NotePlayer? notePlayer;

  final ShareTransport Function() _transportFactory;

  /// False on phones and in widget tests unless a transport is injected.
  final bool isSupported;

  ShareTransport? _transport;
  StreamSubscription<String>? _messageSub;
  StreamSubscription<ShareTransportEvent>? _eventSub;

  ShareStatus _status = ShareStatus.idle;
  String? _code;
  String? _error;
  bool _applyingRemote = false;
  bool _synced = false;
  bool _isHost = false;

  ShareStatus get status => _status;
  String? get code => _code;
  String? get error => _error;
  bool get isConnected => _status == ShareStatus.connected;
  bool get isBusy =>
      _status == ShareStatus.hosting || _status == ShareStatus.joining;

  /// Starts hosting and returns the code the other person should type.
  Future<String> startHosting() async {
    await disconnect();
    if (!isSupported) {
      _setError('Sharing works in a browser.');
      throw UnsupportedError(_error!);
    }

    final ShareTransport transport = _attachTransport();
    final String code = generateShareCode();
    _isHost = true;
    _code = code;
    _setStatus(ShareStatus.hosting);
    try {
      await transport.host(code);
      return code;
    } catch (error) {
      _setError(_messageFor(error));
      await disconnect();
      rethrow;
    }
  }

  /// Joins the screen that is hosting [rawCode].
  Future<void> join(String rawCode) async {
    await disconnect();
    if (!isSupported) {
      _setError('Sharing works in a browser.');
      throw UnsupportedError(_error!);
    }

    final String? code = normalizeShareCode(rawCode);
    if (code == null) {
      _setError('Enter the 4-letter code.');
      throw FormatException(_error!);
    }

    final ShareTransport transport = _attachTransport();
    _isHost = false;
    _code = code;
    _setStatus(ShareStatus.joining);
    try {
      await transport.join(code);
    } catch (error) {
      _setError(_messageFor(error));
      await disconnect();
      rethrow;
    }
  }

  /// Leaves the shared session and keeps the current screen.
  Future<void> disconnect() async {
    _messageSub?.cancel();
    _eventSub?.cancel();
    _messageSub = null;
    _eventSub = null;
    final ShareTransport? transport = _transport;
    _transport = null;
    _synced = false;
    _isHost = false;
    if (transport != null) {
      await transport.close();
    }
    if (_status != ShareStatus.error) {
      _code = null;
      _setStatus(ShareStatus.idle);
    }
  }

  @override
  void dispose() {
    controller.removeListener(_onLocalChange);
    unawaited(disconnect());
    super.dispose();
  }

  ShareTransport _attachTransport() {
    final ShareTransport transport = _transportFactory();
    _transport = transport;
    _messageSub = transport.messages.listen(_onRemoteMessage);
    _eventSub = transport.events.listen(_onTransportEvent);
    return transport;
  }

  void _onTransportEvent(ShareTransportEvent event) {
    switch (event) {
      case ShareTransportEvent.connected:
        if (_isHost) _synced = true;
        _setStatus(ShareStatus.connected);
        if (_isHost) _sendState();
      case ShareTransportEvent.disconnected:
        if (_status == ShareStatus.connected ||
            _status == ShareStatus.hosting) {
          _code = null;
          _setStatus(ShareStatus.idle);
        }
      case ShareTransportEvent.failed:
        if (_status != ShareStatus.connected) {
          _setError(_error ?? 'Could not connect to that code.');
        }
    }
  }

  /// Plays the current selection here and on the other shared screen.
  Future<void> playSelected() async {
    final List<FretboardNote> notes = controller.selectedNotes;
    if (notes.isEmpty) return;
    final NotePlayer? player = notePlayer;
    if (player != null) {
      unawaited(player.play(notes));
    }
    if (!_synced || _status != ShareStatus.connected) return;
    final ShareTransport? transport = _transport;
    if (transport == null) return;
    transport.send(
      jsonEncode(<String, Object?>{
        'type': 'play',
        'notes': <Map<String, int>>[
          for (final FretboardNote note in notes)
            <String, int>{'string': note.stringIndex, 'fret': note.fret},
        ],
      }),
    );
  }

  void _onRemoteMessage(String raw) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map) return;
    final Map<String, Object?> message = decoded.cast<String, Object?>();
    if (message['type'] == 'play') {
      _playRemoteNotes(message['notes']);
      return;
    }
    if (message['type'] != 'state') return;
    final Object? state = message['state'];
    if (state is! Map) return;

    _applyingRemote = true;
    try {
      FretboardSnapshot.fromJson(
        state.cast<String, Object?>(),
      ).applyTo(controller);
      _synced = true;
    } finally {
      _applyingRemote = false;
    }
  }

  void _playRemoteNotes(Object? raw) {
    final NotePlayer? player = notePlayer;
    if (player == null || raw is! List) return;
    final List<FretboardNote> notes = <FretboardNote>[
      for (final Object? item in raw)
        if (item is Map && item['string'] is int && item['fret'] is int)
          controller.fretboard.noteAt(
            item['string']! as int,
            item['fret']! as int,
            controller.noteSet,
          ),
    ];
    if (notes.isEmpty) return;
    unawaited(player.play(notes));
  }

  void _onLocalChange() {
    if (_applyingRemote || !_synced || _status != ShareStatus.connected) {
      return;
    }
    _sendState();
  }

  void _sendState() {
    final ShareTransport? transport = _transport;
    if (transport == null) return;
    transport.send(
      jsonEncode(<String, Object?>{
        'type': 'state',
        'state': FretboardSnapshot.fromController(controller).toJson(),
      }),
    );
  }

  void _setStatus(ShareStatus status) {
    _status = status;
    if (status != ShareStatus.error) _error = null;
    notifyListeners();
  }

  void _setError(String message) {
    _status = ShareStatus.error;
    _error = message;
    notifyListeners();
  }

  String _messageFor(Object error) {
    if (error is StateError) return error.message;
    if (error is TimeoutException) {
      return error.message ?? 'Timed out connecting.';
    }
    if (error is FormatException) return error.message;
    if (error is UnsupportedError) {
      return error.message ?? 'Sharing works in a browser.';
    }
    return 'Could not start sharing.';
  }
}
