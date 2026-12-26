import 'dart:async';

import 'share_transport.dart';

/// Used on platforms that cannot open a browser WebRTC session.
ShareTransport createShareTransport() => UnsupportedShareTransport();

class UnsupportedShareTransport implements ShareTransport {
  final StreamController<String> _messages =
      StreamController<String>.broadcast();
  final StreamController<ShareTransportEvent> _events =
      StreamController<ShareTransportEvent>.broadcast();

  @override
  bool get isSupported => false;

  @override
  Stream<String> get messages => _messages.stream;

  @override
  Stream<ShareTransportEvent> get events => _events.stream;

  @override
  Future<void> host(String code) async {
    throw UnsupportedError('Sharing works in a browser.');
  }

  @override
  Future<void> join(String code) async {
    throw UnsupportedError('Sharing works in a browser.');
  }

  @override
  void send(String message) {}

  @override
  Future<void> close() async {
    await _messages.close();
    await _events.close();
  }
}
