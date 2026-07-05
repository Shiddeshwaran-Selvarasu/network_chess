import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import 'game_connection.dart';
import 'protocol.dart';

/// Bluetooth / Nearby Connections transport. **Android only.**
///
/// Uses Google's Nearby Connections API, which combines Bluetooth,
/// BLE and Wi-Fi Direct — no router or internet required.
class NearbyTransport {
  static const Strategy strategy = Strategy.P2P_POINT_TO_POINT;
  static const String serviceId = 'com.example.network_chess';

  static bool get isSupported => Platform.isAndroid;

  /// Requests the runtime permissions Nearby Connections needs.
  /// Returns true if enough permissions were granted to proceed.
  static Future<bool> requestPermissions() async {
    if (!isSupported) return false;
    final statuses = await [
      Permission.location,
      Permission.bluetooth,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.nearbyWifiDevices,
    ].request();

    // Location is required on Android <= 12; the bluetooth* group on 12+.
    // Depending on the OS version some of these report "granted" simply
    // because they don't apply, so just make sure nothing critical is
    // outright denied.
    final location = statuses[Permission.location];
    final btConnect = statuses[Permission.bluetoothConnect];
    return (location?.isGranted ?? false) ||
        (btConnect?.isGranted ?? false);
  }
}

/// A [GameConnection] over an established Nearby Connections endpoint.
class NearbyGameConnection extends BufferedGameConnection {
  @override
  final bool isHost;
  @override
  final String peerName;

  final String endpointId;
  bool _closed = false;

  NearbyGameConnection({
    required this.endpointId,
    required this.isHost,
    this.peerName = '',
  });

  /// Called by the session objects when a payload arrives.
  void handlePayload(Payload payload) {
    final bytes = payload.bytes;
    if (bytes == null) return;
    final msg = NetMessage.decode(utf8.decode(bytes, allowMalformed: true));
    if (msg != null) emitMessage(msg);
  }

  /// Called by the session objects when the endpoint disconnects.
  void handleDisconnected() {
    _closed = true;
    closeMessageStream();
  }

  @override
  void send(NetMessage message) {
    if (_closed) return;
    try {
      Nearby().sendBytesPayload(
        endpointId,
        Uint8List.fromList(utf8.encode(message.encode())),
      );
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await Nearby().disconnectFromEndpoint(endpointId);
    } catch (_) {}
    closeMessageStream();
  }
}

/// Advertises this device so nearby players can find and join it.
class NearbyHostSession {
  final String hostName;
  final void Function(NearbyGameConnection connection) onClientConnected;
  final void Function(String error)? onError;

  NearbyGameConnection? _connection;
  bool _stopped = false;

  NearbyHostSession({
    required this.hostName,
    required this.onClientConnected,
    this.onError,
  });

  Future<void> start() async {
    try {
      await Nearby().startAdvertising(
        hostName,
        NearbyTransport.strategy,
        serviceId: NearbyTransport.serviceId,
        onConnectionInitiated: (String id, ConnectionInfo info) {
          _connection = NearbyGameConnection(
            endpointId: id,
            isHost: true,
            peerName: info.endpointName,
          );
          Nearby().acceptConnection(
            id,
            onPayLoadRecieved: (String endpointId, Payload payload) {
              _connection?.handlePayload(payload);
            },
          );
        },
        onConnectionResult: (String id, Status status) {
          if (status == Status.CONNECTED && _connection != null && !_stopped) {
            Nearby().stopAdvertising();
            _connection!.beginHeartbeat();
            onClientConnected(_connection!);
          } else if (status != Status.CONNECTED) {
            _connection = null;
          }
        },
        onDisconnected: (String id) {
          _connection?.handleDisconnected();
        },
      );
    } catch (e) {
      onError?.call(e.toString());
    }
  }

  Future<void> stop() async {
    _stopped = true;
    try {
      await Nearby().stopAdvertising();
    } catch (_) {}
  }
}

/// A nearby (Bluetooth) host found during discovery.
class DiscoveredNearbyHost {
  final String endpointId;
  final String name;
  const DiscoveredNearbyHost({required this.endpointId, required this.name});
}

/// Discovers nearby hosts and connects to one of them.
class NearbyJoinSession {
  final String playerName;
  final void Function(List<DiscoveredNearbyHost> hosts) onHostsChanged;
  final void Function(NearbyGameConnection connection) onConnected;
  final void Function(String error)? onError;

  final _hosts = <String, DiscoveredNearbyHost>{};
  NearbyGameConnection? _connection;

  NearbyJoinSession({
    required this.playerName,
    required this.onHostsChanged,
    required this.onConnected,
    this.onError,
  });

  Future<void> start() async {
    try {
      await Nearby().startDiscovery(
        playerName,
        NearbyTransport.strategy,
        serviceId: NearbyTransport.serviceId,
        onEndpointFound: (String id, String name, String serviceId) {
          _hosts[id] = DiscoveredNearbyHost(endpointId: id, name: name);
          onHostsChanged(_hosts.values.toList());
        },
        onEndpointLost: (String? id) {
          if (id != null) {
            _hosts.remove(id);
            onHostsChanged(_hosts.values.toList());
          }
        },
      );
    } catch (e) {
      onError?.call(e.toString());
    }
  }

  Future<void> connect(DiscoveredNearbyHost host) async {
    try {
      await Nearby().requestConnection(
        playerName,
        host.endpointId,
        onConnectionInitiated: (String id, ConnectionInfo info) {
          _connection = NearbyGameConnection(
            endpointId: id,
            isHost: false,
            peerName: info.endpointName,
          );
          Nearby().acceptConnection(
            id,
            onPayLoadRecieved: (String endpointId, Payload payload) {
              _connection?.handlePayload(payload);
            },
          );
        },
        onConnectionResult: (String id, Status status) {
          if (status == Status.CONNECTED && _connection != null) {
            Nearby().stopDiscovery();
            _connection!.beginHeartbeat();
            onConnected(_connection!);
          } else {
            _connection = null;
            onError?.call('Connection was rejected or failed.');
          }
        },
        onDisconnected: (String id) {
          _connection?.handleDisconnected();
        },
      );
    } catch (e) {
      onError?.call(e.toString());
    }
  }

  Future<void> stop() async {
    try {
      await Nearby().stopDiscovery();
    } catch (_) {}
  }
}
