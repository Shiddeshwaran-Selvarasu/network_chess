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

  /// How often we probe the peer with a ping.
  static const Duration _pingInterval = Duration(seconds: 5);

  /// How long we tolerate hearing nothing at all from the peer (no ping,
  /// pong, or any other message) before declaring the connection lost.
  /// At a 5s ping cadence this means two missed heartbeats.
  static const Duration _silenceTimeout = Duration(seconds: 10);

  Timer? _pingTimer;
  Timer? _watchdogTimer;
  DateTime _lastInbound = DateTime.now();
  bool _heartbeatStarted = false;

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

  /// Starts the heartbeat: send a ping every [_pingInterval], answer the
  /// peer's pings, and drop the connection if nothing arrives for
  /// [_silenceTimeout]. Transports call this once the link is established.
  /// Safe to call more than once.
  void beginHeartbeat() {
    if (_heartbeatStarted || _streamClosed) return;
    _heartbeatStarted = true;
    _lastInbound = DateTime.now();
    _pingTimer = Timer.periodic(
      _pingInterval,
      (_) => send(const NetMessage.ping()),
    );
    _watchdogTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (DateTime.now().difference(_lastInbound) > _silenceTimeout) {
        // The peer has gone silent — treat as a lost connection. Closing
        // the stream surfaces as `onDone` to the game page.
        closeMessageStream();
      }
    });
  }

  /// Delivers [message] to the listener, or buffers it if there is none yet.
  /// Heartbeat traffic (ping/pong) is handled here and never forwarded to
  /// the UI: any inbound message counts as proof of life, a ping is answered
  /// with a pong, and a pong is swallowed.
  void emitMessage(NetMessage message) {
    if (_controller.isClosed || _streamClosed) return;
    _lastInbound = DateTime.now();
    if (message.type == NetMessage.typePing) {
      send(const NetMessage.pong());
      return;
    }
    if (message.type == NetMessage.typePong) {
      return;
    }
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
    _pingTimer?.cancel();
    _pingTimer = null;
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    if (_pending.isEmpty && !_controller.isClosed) {
      _controller.close();
    }
  }
}
