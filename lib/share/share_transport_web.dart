import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';

import 'package:web/web.dart' as web;

import 'share_code.dart';
import 'share_transport.dart';

/// Opens a browser WebRTC session for sharing.
ShareTransport createShareTransport() => WebRtcShareTransport();

const String _peerHost = '0.peerjs.com';
const String _peerKey = 'peerjs';
const String _peerVersion = '1.5.4';
const Duration _signalTimeout = Duration(seconds: 20);
const Duration _connectTimeout = Duration(seconds: 25);

/// Peer-to-peer sharing over a WebRTC data channel.
///
/// A public PeerJS server is used only to introduce the two browsers. After
/// that, screen updates travel directly between them.
class WebRtcShareTransport implements ShareTransport {
  final StreamController<String> _messages =
      StreamController<String>.broadcast();
  final StreamController<ShareTransportEvent> _events =
      StreamController<ShareTransportEvent>.broadcast();

  web.WebSocket? _socket;
  web.RTCPeerConnection? _pc;
  web.RTCDataChannel? _channel;
  Timer? _heartbeat;
  Completer<void>? _opened;
  String? _localPeerId;
  String? _remotePeerId;
  String? _connectionId;
  bool _hosting = false;
  bool _closed = false;
  bool _remoteReady = false;
  final List<web.RTCIceCandidateInit> _pendingCandidates =
      <web.RTCIceCandidateInit>[];

  @override
  bool get isSupported => true;

  @override
  Stream<String> get messages => _messages.stream;

  @override
  Stream<ShareTransportEvent> get events => _events.stream;

  @override
  Future<void> host(String code) async {
    _hosting = true;
    _localPeerId = peerIdForShareCode(code);
    await _openSignaling(_localPeerId!);
  }

  @override
  Future<void> join(String code) async {
    _hosting = false;
    _remotePeerId = peerIdForShareCode(code);
    _localPeerId = 'fretboard${_randomToken(10)}';
    await _openSignaling(_localPeerId!);
    await _startOffer();
    await _waitUntilConnected();
  }

  @override
  void send(String message) {
    final web.RTCDataChannel? channel = _channel;
    if (channel == null || channel.readyState != 'open') return;
    channel.send(message.toJS);
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _heartbeat?.cancel();
    _channel?.close();
    _pc?.close();
    _socket?.close();
    _channel = null;
    _pc = null;
    _socket = null;
    if (!(_opened?.isCompleted ?? true)) {
      _opened!.completeError(StateError('Share session closed'));
    }
    await _messages.close();
    await _events.close();
  }

  Future<void> _openSignaling(String peerId) async {
    _opened = Completer<void>();
    final String token = _randomToken(16);
    final String url =
        'wss://$_peerHost/peerjs?key=$_peerKey&id=$peerId&token=$token&version=$_peerVersion';
    final web.WebSocket socket = web.WebSocket(url);
    _socket = socket;

    socket.onopen = ((web.Event _) {}).toJS;
    socket.onmessage = ((web.MessageEvent event) {
      _onSignal(event.data);
    }).toJS;
    socket.onerror = ((web.Event _) {
      _fail('Could not reach the sharing service.');
    }).toJS;
    socket.onclose = ((web.Event _) {
      if (_closed) return;
      if (!(_opened?.isCompleted ?? true)) {
        _fail('Could not reach the sharing service.');
      }
    }).toJS;

    await _opened!.future.timeout(
      _signalTimeout,
      onTimeout: () => throw TimeoutException(
        'Timed out connecting to the sharing service.',
      ),
    );

    _heartbeat = Timer.periodic(const Duration(seconds: 5), (_) {
      _sendSignal(<String, Object?>{'type': 'HEARTBEAT'});
    });
  }

  void _onSignal(JSAny? data) {
    if (data == null || _closed) return;
    final Object? decoded = jsonDecode((data as JSString).toDart);
    if (decoded is! Map) return;
    final Map<String, Object?> message = decoded.cast<String, Object?>();
    final String? type = message['type'] as String?;
    switch (type) {
      case 'OPEN':
        if (!(_opened?.isCompleted ?? true)) _opened!.complete();
      case 'ID-TAKEN':
        _fail('That share code is already in use. Generate a new one.');
      case 'EXPIRE':
        _fail('No screen is sharing that code.');
      case 'ERROR':
        _fail('The sharing service rejected the connection.');
      case 'LEAVE':
        _events.add(ShareTransportEvent.disconnected);
      case 'OFFER':
        unawaited(_handleOffer(message));
      case 'ANSWER':
        unawaited(_handleAnswer(message));
      case 'CANDIDATE':
        unawaited(_handleCandidate(message));
    }
  }

  Future<void> _startOffer() async {
    final web.RTCPeerConnection pc = _createPeerConnection();
    _connectionId = 'dc_${_randomToken(12)}';
    final web.RTCDataChannel channel = pc.createDataChannel(
      _connectionId!,
      web.RTCDataChannelInit(ordered: true),
    );
    _bindChannel(channel);

    final web.RTCSessionDescriptionInit offer = (await pc
        .createOffer()
        .toDart)!;
    await pc
        .setLocalDescription(
          web.RTCLocalSessionDescriptionInit(sdp: offer.sdp, type: offer.type),
        )
        .toDart;

    _sendSignal(<String, Object?>{
      'type': 'OFFER',
      'dst': _remotePeerId,
      'payload': <String, Object?>{
        'sdp': <String, Object?>{'type': offer.type, 'sdp': offer.sdp},
        'type': 'data',
        'connectionId': _connectionId,
        'label': _connectionId,
        'reliable': true,
        'serialization': 'json',
        'metadata': <String, Object?>{'app': 'fretboard'},
      },
    });
  }

  Future<void> _handleOffer(Map<String, Object?> message) async {
    if (!_hosting || _pc != null) return;
    final Map<String, Object?>? payload = _payload(message);
    if (payload == null) return;
    _remotePeerId = message['src'] as String?;
    _connectionId = payload['connectionId'] as String?;
    final Map<String, Object?>? sdp = _asMap(payload['sdp']);
    if (_remotePeerId == null || _connectionId == null || sdp == null) return;

    final web.RTCPeerConnection pc = _createPeerConnection();
    await pc
        .setRemoteDescription(
          web.RTCSessionDescriptionInit(
            type: sdp['type']! as String,
            sdp: sdp['sdp'] as String? ?? '',
          ),
        )
        .toDart;
    _remoteReady = true;
    await _flushCandidates();

    final web.RTCSessionDescriptionInit answer = (await pc
        .createAnswer()
        .toDart)!;
    await pc
        .setLocalDescription(
          web.RTCLocalSessionDescriptionInit(
            sdp: answer.sdp,
            type: answer.type,
          ),
        )
        .toDart;

    _sendSignal(<String, Object?>{
      'type': 'ANSWER',
      'dst': _remotePeerId,
      'payload': <String, Object?>{
        'sdp': <String, Object?>{'type': answer.type, 'sdp': answer.sdp},
        'type': 'data',
        'connectionId': _connectionId,
      },
    });
  }

  Future<void> _handleAnswer(Map<String, Object?> message) async {
    final web.RTCPeerConnection? pc = _pc;
    final Map<String, Object?>? payload = _payload(message);
    if (pc == null || payload == null) return;
    if (payload['connectionId'] != _connectionId) return;
    final Map<String, Object?>? sdp = _asMap(payload['sdp']);
    if (sdp == null) return;

    await pc
        .setRemoteDescription(
          web.RTCSessionDescriptionInit(
            type: sdp['type']! as String,
            sdp: sdp['sdp'] as String? ?? '',
          ),
        )
        .toDart;
    _remoteReady = true;
    await _flushCandidates();
  }

  Future<void> _handleCandidate(Map<String, Object?> message) async {
    final Map<String, Object?>? payload = _payload(message);
    if (payload == null) return;
    if (payload['connectionId'] != _connectionId) return;
    final Map<String, Object?>? candidate = _asMap(payload['candidate']);
    if (candidate == null) return;

    final web.RTCIceCandidateInit init = web.RTCIceCandidateInit(
      candidate: candidate['candidate'] as String? ?? '',
      sdpMid: candidate['sdpMid'] as String?,
      sdpMLineIndex: candidate['sdpMLineIndex'] as int?,
    );
    if (!_remoteReady || _pc == null) {
      _pendingCandidates.add(init);
      return;
    }
    await _pc!.addIceCandidate(init).toDart;
  }

  web.RTCPeerConnection _createPeerConnection() {
    final web.RTCPeerConnection pc = web.RTCPeerConnection(
      web.RTCConfiguration(
        iceServers: <web.RTCIceServer>[
          web.RTCIceServer(urls: 'stun:stun.l.google.com:19302'.toJS),
          web.RTCIceServer(urls: 'stun:stun1.l.google.com:19302'.toJS),
        ].toJS,
      ),
    );
    _pc = pc;

    pc.onicecandidate = ((web.Event event) {
      final web.RTCPeerConnectionIceEvent iceEvent =
          event as web.RTCPeerConnectionIceEvent;
      final web.RTCIceCandidate? candidate = iceEvent.candidate;
      if (candidate == null || _remotePeerId == null) return;
      final Object? json = candidate.toJSON().dartify();
      _sendSignal(<String, Object?>{
        'type': 'CANDIDATE',
        'dst': _remotePeerId,
        'payload': <String, Object?>{
          'candidate': json,
          'type': 'data',
          'connectionId': _connectionId,
        },
      });
    }).toJS;

    pc.ondatachannel = ((web.Event event) {
      final web.RTCDataChannelEvent channelEvent =
          event as web.RTCDataChannelEvent;
      _bindChannel(channelEvent.channel);
    }).toJS;

    pc.onconnectionstatechange = ((web.Event _) {
      final String state = pc.connectionState;
      if (state == 'failed' || state == 'disconnected' || state == 'closed') {
        if (!_closed) _events.add(ShareTransportEvent.disconnected);
      }
    }).toJS;

    return pc;
  }

  void _bindChannel(web.RTCDataChannel channel) {
    _channel = channel;
    channel.onopen = ((web.Event _) {
      if (!_closed) _events.add(ShareTransportEvent.connected);
    }).toJS;
    channel.onmessage = ((web.MessageEvent event) {
      final JSAny? data = event.data;
      if (data == null) return;
      _messages.add((data as JSString).toDart);
    }).toJS;
    channel.onclose = ((web.Event _) {
      if (!_closed) _events.add(ShareTransportEvent.disconnected);
    }).toJS;
  }

  Future<void> _waitUntilConnected() async {
    if (_channel?.readyState == 'open') return;
    final Completer<void> ready = Completer<void>();
    late final StreamSubscription<ShareTransportEvent> sub;
    sub = events.listen((ShareTransportEvent event) {
      if (event == ShareTransportEvent.connected && !ready.isCompleted) {
        ready.complete();
      } else if (event == ShareTransportEvent.failed && !ready.isCompleted) {
        ready.completeError(StateError('Could not connect to that code.'));
      }
    });
    try {
      await ready.future.timeout(_connectTimeout);
    } finally {
      await sub.cancel();
    }
  }

  Future<void> _flushCandidates() async {
    final web.RTCPeerConnection? pc = _pc;
    if (pc == null) return;
    final List<web.RTCIceCandidateInit> pending =
        List<web.RTCIceCandidateInit>.of(_pendingCandidates);
    _pendingCandidates.clear();
    for (final web.RTCIceCandidateInit candidate in pending) {
      await pc.addIceCandidate(candidate).toDart;
    }
  }

  void _sendSignal(Map<String, Object?> message) {
    final web.WebSocket? socket = _socket;
    if (socket == null || socket.readyState != web.WebSocket.OPEN) return;
    socket.send(jsonEncode(message).toJS);
  }

  void _fail(String message) {
    if (!(_opened?.isCompleted ?? true)) {
      _opened!.completeError(StateError(message));
    }
    if (!_closed) _events.add(ShareTransportEvent.failed);
  }

  Map<String, Object?>? _payload(Map<String, Object?> message) {
    return _asMap(message['payload']);
  }

  Map<String, Object?>? _asMap(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return value.cast<String, Object?>();
    return null;
  }
}

String _randomToken(int length) {
  const String alphabet =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  final Random random = Random.secure();
  return String.fromCharCodes(<int>[
    for (int i = 0; i < length; i++)
      alphabet.codeUnitAt(random.nextInt(alphabet.length)),
  ]);
}
