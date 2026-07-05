import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'game_connection.dart';
import 'protocol.dart';

/// UDP port used for host discovery on the local network.
const int kDiscoveryPort = 35291;
const String _discoverPing = 'NETWORK_CHESS_DISCOVER_V1';
const String _hostReplyPrefix = 'NETWORK_CHESS_HOST_V1|';

/// A host found on the local network by [LanScanner].
class DiscoveredLanHost {
  final String name;
  final InternetAddress address;
  final int port;

  const DiscoveredLanHost({
    required this.name,
    required this.address,
    required this.port,
  });

  String get id => '${address.address}:$port';
}

/// A [GameConnection] over a TCP socket. Messages are newline-delimited JSON.
class LanGameConnection extends BufferedGameConnection {
  @override
  final bool isHost;
  @override
  final String peerName;

  final Socket _socket;
  bool _closed = false;

  LanGameConnection(this._socket, {required this.isHost, this.peerName = ''}) {
    _socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
      (line) {
        final msg = NetMessage.decode(line);
        if (msg != null) emitMessage(msg);
      },
      onError: (_) => close(),
      onDone: () => close(),
      cancelOnError: true,
    );
    beginHeartbeat();
  }

  @override
  void send(NetMessage message) {
    if (_closed) return;
    try {
      _socket.write('${message.encode()}\n');
    } catch (_) {
      // Socket already dead; the listener's onError/onDone handles cleanup.
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await _socket.flush();
    } catch (_) {}
    try {
      _socket.destroy();
    } catch (_) {}
    closeMessageStream();
  }
}

/// Hosts a game on the LAN: accepts one TCP client and answers UDP
/// discovery pings with the host's name and TCP port.
class LanHostServer {
  final String hostName;
  final void Function(LanGameConnection connection) onClientConnected;

  ServerSocket? _server;
  RawDatagramSocket? _udp;
  bool _stopped = false;

  LanHostServer({required this.hostName, required this.onClientConnected});

  /// Starts listening. Throws a [SocketException] if binding fails
  /// (e.g. another host is already using the discovery port).
  Future<void> start() async {
    _server = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    _server!.listen(_handleClient);

    _udp = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      kDiscoveryPort,
      reuseAddress: true,
    );
    _udp!.listen((event) {
      if (event != RawSocketEvent.read) return;
      final datagram = _udp?.receive();
      if (datagram == null) return;
      final text = String.fromCharCodes(datagram.data);
      if (text != _discoverPing) return;
      final reply = '$_hostReplyPrefix$hostName|${_server!.port}';
      _udp?.send(utf8.encode(reply), datagram.address, datagram.port);
    });
  }

  void _handleClient(Socket socket) {
    if (_stopped) {
      socket.destroy();
      return;
    }
    // One opponent only: stop advertising and accepting.
    final connection = LanGameConnection(socket, isHost: true);
    stopAdvertising();
    onClientConnected(connection);
  }

  /// Stops answering discovery pings and accepting new clients.
  /// Any already-established connection stays alive.
  void stopAdvertising() {
    _stopped = true;
    _udp?.close();
    _udp = null;
    _server?.close();
    _server = null;
  }

  Future<void> stop() async => stopAdvertising();
}

/// Discovers LAN hosts by broadcasting UDP pings and collecting replies.
class LanScanner {
  final _hosts = <String, DiscoveredLanHost>{};
  final _controller = StreamController<List<DiscoveredLanHost>>.broadcast();

  RawDatagramSocket? _udp;
  Timer? _pingTimer;

  /// Emits the (growing) list of discovered hosts.
  Stream<List<DiscoveredLanHost>> get hosts => _controller.stream;

  Future<void> start() async {
    _udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    _udp!.broadcastEnabled = true;
    _udp!.listen((event) {
      if (event != RawSocketEvent.read) return;
      final datagram = _udp?.receive();
      if (datagram == null) return;
      _handleReply(datagram);
    });

    _sendPings();
    _pingTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _sendPings(),
    );
  }

  void _handleReply(Datagram datagram) {
    final text = utf8.decode(datagram.data, allowMalformed: true);
    if (!text.startsWith(_hostReplyPrefix)) return;
    final parts = text.substring(_hostReplyPrefix.length).split('|');
    if (parts.length != 2) return;
    final port = int.tryParse(parts[1]);
    if (port == null) return;
    final host = DiscoveredLanHost(
      name: parts[0].isEmpty ? datagram.address.address : parts[0],
      address: datagram.address,
      port: port,
    );
    _hosts[host.id] = host;
    if (!_controller.isClosed) {
      _controller.add(_hosts.values.toList());
    }
  }

  Future<void> _sendPings() async {
    final udp = _udp;
    if (udp == null) return;
    final data = utf8.encode(_discoverPing);

    // Global broadcast — covers most home networks and phone hotspots.
    try {
      udp.send(data, InternetAddress('255.255.255.255'), kDiscoveryPort);
    } catch (_) {}

    // Per-interface directed broadcast as a fallback (assumes /24).
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (addr.isLoopback) continue;
          final octets = addr.address.split('.');
          if (octets.length != 4) continue;
          final broadcast =
              '${octets[0]}.${octets[1]}.${octets[2]}.255';
          try {
            udp.send(data, InternetAddress(broadcast), kDiscoveryPort);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  /// Connects to [host] and returns a ready-to-use connection.
  Future<LanGameConnection> connect(DiscoveredLanHost host) async {
    final socket = await Socket.connect(
      host.address,
      host.port,
      timeout: const Duration(seconds: 8),
    );
    return LanGameConnection(socket, isHost: false, peerName: host.name);
  }

  Future<void> stop() async {
    _pingTimer?.cancel();
    _pingTimer = null;
    _udp?.close();
    _udp = null;
    await _controller.close();
  }
}
