import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:squares/squares.dart';

import '../network/game_connection.dart';
import '../network/lan.dart';
import '../network/nearby.dart';
import '../network/protocol.dart';
import '../widgets/loading_animation.dart';
import '../widgets/sliding_segmented.dart';
import 'multiplayer_game_page.dart';

/// Find and join a nearby game over Wi-Fi (LAN) or Bluetooth (Android).
class JoiningPage extends StatefulWidget {
  const JoiningPage({
    super.key,
    this.boardColor = 0,
  });

  final int boardColor;

  @override
  State<JoiningPage> createState() => _JoiningPageState();
}

class _JoiningPageState extends State<JoiningPage> {
  static const int _modeWifi = 0;
  static const int _modeBluetooth = 1;

  int _mode = _modeWifi;
  bool _connecting = false;
  String? _error;
  late final String _playerName;

  LanScanner? _lanScanner;
  StreamSubscription<List<DiscoveredLanHost>>? _lanSub;
  List<DiscoveredLanHost> _lanHosts = [];

  NearbyJoinSession? _nearbySession;
  List<DiscoveredNearbyHost> _nearbyHosts = [];

  bool get _bluetoothAvailable => NearbyTransport.isSupported;

  @override
  void initState() {
    super.initState();
    final suffix = Random().nextInt(900) + 100;
    String name = 'Player$suffix';
    try {
      if (Platform.localHostname.isNotEmpty) name = Platform.localHostname;
    } catch (_) {}
    _playerName = name;
    _startScanning();
  }

  @override
  void dispose() {
    _stopScanning();
    super.dispose();
  }

  Future<void> _startScanning() async {
    setState(() => _error = null);
    try {
      if (_mode == _modeWifi) {
        _lanScanner = LanScanner();
        _lanSub = _lanScanner!.hosts.listen((hosts) {
          if (mounted) setState(() => _lanHosts = hosts);
        });
        await _lanScanner!.start();
      } else {
        final granted = await NearbyTransport.requestPermissions();
        if (!granted) {
          setState(() {
            _error = 'Bluetooth/location permissions are required '
                'to search over Bluetooth.';
          });
          return;
        }
        _nearbySession = NearbyJoinSession(
          playerName: _playerName,
          onHostsChanged: (hosts) {
            if (mounted) setState(() => _nearbyHosts = hosts);
          },
          onConnected: _onConnected,
          onError: (e) {
            if (mounted) {
              setState(() {
                _connecting = false;
                _error = e;
              });
            }
          },
        );
        await _nearbySession!.start();
      }
    } catch (e) {
      setState(() => _error = 'Could not start searching: $e');
    }
  }

  void _stopScanning() {
    _lanSub?.cancel();
    _lanSub = null;
    _lanScanner?.stop();
    _lanScanner = null;
    _nearbySession?.stop();
    _nearbySession = null;
    _lanHosts = [];
    _nearbyHosts = [];
  }

  void _switchMode(int mode) {
    if (mode == _mode) return;
    _stopScanning();
    setState(() {
      _mode = mode;
      _connecting = false;
    });
    _startScanning();
  }

  Future<void> _joinLanHost(DiscoveredLanHost host) async {
    setState(() {
      _connecting = true;
      _error = null;
    });
    try {
      final connection = await _lanScanner!.connect(host);
      _onConnected(connection);
    } catch (e) {
      if (mounted) {
        setState(() {
          _connecting = false;
          _error = 'Could not connect to ${host.name}: $e';
        });
      }
    }
  }

  Future<void> _joinNearbyHost(DiscoveredNearbyHost host) async {
    setState(() {
      _connecting = true;
      _error = null;
    });
    await _nearbySession?.connect(host);
  }

  /// Waits for the host's `start` message, then opens the board.
  void _onConnected(GameConnection connection) {
    late StreamSubscription<NetMessage> sub;
    final timeout = Timer(const Duration(seconds: 10), () {
      sub.cancel();
      connection.close();
      if (mounted) {
        setState(() {
          _connecting = false;
          _error = 'The host did not start the game.';
        });
      }
    });
    sub = connection.messages.listen((msg) {
      if (msg.type != NetMessage.typeStart) return;
      timeout.cancel();
      sub.cancel();
      final hostColor = msg.data['hostColor'];
      final playerColor = (hostColor is int && hostColor == Squares.white)
          ? Squares.black
          : Squares.white;
      if (!mounted) {
        connection.close();
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MultiplayerGamePage(
            connection: connection,
            playerColor: playerColor,
            boardColor: widget.boardColor,
          ),
        ),
      );
    }, onDone: () {
      timeout.cancel();
      if (mounted && _connecting) {
        setState(() {
          _connecting = false;
          _error = 'The connection was closed by the host.';
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Join Game'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: _connecting
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  ColorLoader(dotRadius: 10, radius: 25),
                  SizedBox(height: 40),
                  Text('Connecting…'),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_bluetoothAvailable) ...[
                  const SizedBox(height: 10),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text('Search over:'),
                  ),
                  SlidingSegmentedControl(
                    tabs: const {
                      _modeWifi: Text('Wi-Fi'),
                      _modeBluetooth: Text('Bluetooth'),
                    },
                    selectIndex: _mode,
                    onValueChanged: (i) => _switchMode(i ?? _modeWifi),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 15),
                      Text(
                        _mode == _modeWifi
                            ? 'Searching on your Wi-Fi network…'
                            : 'Searching over Bluetooth…',
                      ),
                    ],
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      _error!,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                Expanded(child: _buildHostList()),
              ],
            ),
    );
  }

  Widget _buildHostList() {
    final bool isWifi = _mode == _modeWifi;
    final int count = isWifi ? _lanHosts.length : _nearbyHosts.length;
    if (count == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            isWifi
                ? 'No games found yet.\nAsk your friend to tap '
                    '"Host Game" on the same network.'
                : 'No games found yet.\nAsk your friend to tap '
                    '"Host Game" with Bluetooth selected.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      itemCount: count,
      itemBuilder: (context, index) {
        final String name =
            isWifi ? _lanHosts[index].name : _nearbyHosts[index].name;
        final String subtitle = isWifi
            ? _lanHosts[index].address.address
            : 'Bluetooth / Nearby';
        return ListTile(
          leading: const Icon(Icons.person),
          title: Text(name),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.play_arrow_rounded),
          onTap: () {
            if (isWifi) {
              _joinLanHost(_lanHosts[index]);
            } else {
              _joinNearbyHost(_nearbyHosts[index]);
            }
          },
        );
      },
    );
  }
}
