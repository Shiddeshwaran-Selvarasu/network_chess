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

/// Host a game: advertise over Wi-Fi (LAN) or Bluetooth (Nearby, Android)
/// and wait for a friend to join.
class HostingPage extends StatefulWidget {
  const HostingPage({
    super.key,
    required this.boardColor,
    required this.pieceColor,
  });

  final int boardColor;

  /// The color the host will play with.
  final int pieceColor;

  @override
  State<HostingPage> createState() => _HostingPageState();
}

class _HostingPageState extends State<HostingPage> {
  static const int _modeWifi = 0;
  static const int _modeBluetooth = 1;

  int _mode = _modeWifi;
  bool _hosting = false;
  String? _error;
  late final TextEditingController _nameController;

  LanHostServer? _lanServer;
  NearbyHostSession? _nearbySession;

  bool get _bluetoothAvailable => NearbyTransport.isSupported;

  @override
  void initState() {
    super.initState();
    final suffix = Random().nextInt(900) + 100;
    String defaultName = 'Player$suffix';
    try {
      if (Platform.localHostname.isNotEmpty) {
        defaultName = Platform.localHostname;
      }
    } catch (_) {}
    _nameController = TextEditingController(text: defaultName);
  }

  @override
  void dispose() {
    _stopHosting();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _startHosting() async {
    setState(() {
      _error = null;
      _hosting = true;
    });
    try {
      if (_mode == _modeWifi) {
        _lanServer = LanHostServer(
          hostName: _nameController.text.trim(),
          onClientConnected: _onOpponentConnected,
        );
        await _lanServer!.start();
      } else {
        final granted = await NearbyTransport.requestPermissions();
        if (!granted) {
          setState(() {
            _hosting = false;
            _error = 'Bluetooth/location permissions are required '
                'to host over Bluetooth.';
          });
          return;
        }
        _nearbySession = NearbyHostSession(
          hostName: _nameController.text.trim(),
          onClientConnected: _onOpponentConnected,
          onError: (e) {
            if (mounted) {
              setState(() {
                _hosting = false;
                _error = e;
              });
            }
          },
        );
        await _nearbySession!.start();
      }
    } catch (e) {
      setState(() {
        _hosting = false;
        _error = 'Could not start hosting: $e';
      });
    }
  }

  void _stopHosting() {
    _lanServer?.stop();
    _lanServer = null;
    _nearbySession?.stop();
    _nearbySession = null;
  }

  void _onOpponentConnected(GameConnection connection) {
    if (!mounted) {
      connection.close();
      return;
    }
    // Tell the joiner which color the host plays; they take the other.
    connection.send(NetMessage.start(hostColor: widget.pieceColor));
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => MultiplayerGamePage(
          connection: connection,
          playerColor: widget.pieceColor,
          boardColor: widget.boardColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Host Game'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: _hosting ? _buildWaiting(context) : _buildSetup(context),
    );
  }

  Widget _buildSetup(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text('Your name:'),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: TextField(
            controller: _nameController,
            maxLength: 20,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              counterText: '',
            ),
          ),
        ),
        if (_bluetoothAvailable) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('Connection:'),
          ),
          SlidingSegmentedControl(
            tabs: const {
              _modeWifi: Text('Wi-Fi'),
              _modeBluetooth: Text('Bluetooth'),
            },
            selectIndex: _mode,
            onValueChanged: (i) => setState(() => _mode = i ?? _modeWifi),
          ),
        ] else
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Hosting over Wi-Fi — both devices must be on the '
              'same network or hotspot.',
            ),
          ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'You will play as '
            '${widget.pieceColor == Squares.white ? "White" : "Black"}.',
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: ElevatedButton.icon(
              onPressed: _startHosting,
              icon: const Icon(Icons.wifi_tethering),
              label: const Text('Start Hosting'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWaiting(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const ColorLoader(dotRadius: 10, radius: 25),
          const SizedBox(height: 40),
          Text(
            'Waiting for a friend to join…',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Text(
            _mode == _modeWifi
                ? 'Make sure they are on the same Wi-Fi network or hotspot.'
                : 'Make sure Bluetooth and Location are turned on '
                    'on both devices.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          TextButton(
            onPressed: () {
              _stopHosting();
              setState(() => _hosting = false);
            },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
