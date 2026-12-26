/// A pipe that carries share messages to the other browser.
abstract class ShareTransport {
  /// Whether this platform can open a peer-to-peer session.
  bool get isSupported;

  /// Incoming messages from the other peer.
  Stream<String> get messages;

  /// Fires when the data channel opens or closes.
  Stream<ShareTransportEvent> get events;

  /// Registers [code] and waits for the other person to join.
  Future<void> host(String code);

  /// Connects to the peer that is hosting [code].
  Future<void> join(String code);

  /// Sends [message] to the connected peer.
  void send(String message);

  /// Tears down the signaling socket and the peer connection.
  Future<void> close();
}

enum ShareTransportEvent { connected, disconnected, failed }
