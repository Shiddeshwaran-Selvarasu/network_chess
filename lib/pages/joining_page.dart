import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:squares/squares.dart';

import '../network/game_connection.dart';
import '../network/lan.dart';
import '../network/nearby.dart';
import '../network/protocol.dart';
import '../state/app_settings.dart';
import '../theme/starchart_theme.dart';
import '../widgets/game_widgets.dart';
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
    _playerName = context.read<AppSettings>().profileName;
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

  /// Introduces ourselves, waits for the host's `start`, then opens the
  /// board with the host's clock settings.
  void _onConnected(GameConnection connection) {
    connection.send(NetMessage.hello(name: _playerName));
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
      final timerMin = msg.data['timerMin'];
      final hostName = msg.data['name'];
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
            timerMin: timerMin is int ? timerMin : 0,
            opponentName: hostName is String ? hostName : '',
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
    return StarBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Join Game'),
        ),
        body: SafeArea(
          child: _connecting ? _buildConnecting(context) : _buildSearch(context),
        ),
      ),
    );
  }

  Widget _buildConnecting(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          CosmicLoader(size: 64),
          SizedBox(height: 28),
          Text('Connecting…'),
        ],
      ),
    );
  }

  Widget _buildSearch(BuildContext context) {
    final sc = StarChart.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_bluetoothAvailable) ...[
              const SizedBox(height: 16),
              Center(
                child: SlidingSegmentedControl(
                  tabs: const {
                    _modeWifi: Text('Wi-Fi (LAN)'),
                    _modeBluetooth: Text('Bluetooth'),
                  },
                  selectIndex: _mode,
                  onValueChanged: (i) => _switchMode(i ?? _modeWifi),
                ),
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: sc.error),
                ),
              ),
            Expanded(child: _buildHostList()),
          ],
        ),
      ),
    );
  }

  Widget _buildHostList() {
    final bool isWifi = _mode == _modeWifi;
    final int count = isWifi ? _lanHosts.length : _nearbyHosts.length;
    if (count == 0) {
      // Centered loader while searching, mirroring the host page.
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CosmicLoader(size: 64),
              const SizedBox(height: 22),
              Text(
                'Searching for hosts nearby…',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                isWifi
                    ? 'Ask your friend to tap "Host Game" on the '
                        'same network or hotspot.'
                    : 'Ask your friend to tap "Host Game" with '
                        'Bluetooth selected.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: count,
      itemBuilder: (context, index) {
        final String name =
            isWifi ? _lanHosts[index].name : _nearbyHosts[index].name;
        final String subtitle = isWifi
            ? _lanHosts[index].address.address
            : 'Bluetooth / Nearby';
        // Simple chevron rows per the design recording — no card chrome.
        final sc = StarChart.of(context);
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (isWifi) {
              _joinLanHost(_lanHosts[index]);
            } else {
              _joinNearbyHost(_nearbyHosts[index]);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    color: sc.overlay,
                    border: Border.all(color: sc.border),
                  ),
                  child: Icon(Icons.person_outline,
                      size: 19, color: sc.nebula),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Space Grotesk',
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: sc.text,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: 'Space Mono',
                          fontSize: 11.5,
                          color: sc.text3,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '›',
                  style: TextStyle(fontSize: 20, color: sc.text3),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
