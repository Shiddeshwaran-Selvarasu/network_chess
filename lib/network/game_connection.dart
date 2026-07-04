import 'dart:async';

import 'protocol.dart';

/// A live, transport-agnostic connection to the opponent.
///
/// Implementations: `LanGameConnection` (TCP over Wi-Fi/LAN) and
/// `NearbyGameConnection` (Bluetooth / Nearby Connections, Android only).
abstract class GameConnection {
  /// True on the side that hosted the game.
  bool get isHost;

  /// Human-readable name of the peer, if known.
  String get peerName;

  /// Decoded messages from the opponent. The stream closes when the
  /// connection is lost or closed.
  Stream<NetMessage> get messages;

  /// Sends a message to the opponent. Safe to call after disconnect
  /// (it becomes a no-op).
  void send(NetMessage message);

  /// Closes the connection and releases resources.
  Future<void> close();
}

/// Shared plumbing for connection implementations: messages that arrive
/// while nobody is listening (e.g. between the joining page and the game
/// page subscribing) are buffered and delivered to the next listener
/// instead of being dropped.
abstract class BufferedGameConnection implements GameConnection {
  final StreamController<NetMessage> _controller =
      StreamController<NetMessage>.broadcast();
  final List<NetMessage> _pending = [];
  bool _streamClosed = false;

  BufferedGameConnection() {
    _controller.onListen = () {
      for (final m in _pending) {
        _controller.add(m);
      }
      _pending.clear();
      if (_streamClosed && !_controller.isClosed) _controller.close();
    };
  }

  @override
  Stream<NetMessage> get messages => _controller.stream;

  /// Delivers [message] to the listener, or buffers it if there is none yet.
  void emitMessage(NetMessage message) {
    if (_controller.isClosed || _streamClosed) return;
    if (_controller.hasListener) {
      _controller.add(message);
    } else {
      _pending.add(message);
    }
  }

  /// Marks the stream as finished. If undelivered messages are still
  /// buffered, closing is deferred until they are flushed to a listener.
  void closeMessageStream() {
    _streamClosed = true;
    if (_pending.isEmpty && !_controller.isClosed) {
      _controller.close();
    }
  }
}
