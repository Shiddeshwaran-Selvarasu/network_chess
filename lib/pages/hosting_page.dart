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

/// Host a game, per the final design: name, transport, clock per player,
/// your pieces, then a star CTA — and a broadcasting/waiting card.
class HostingPage extends StatefulWidget {
  const HostingPage({
    super.key,
    required this.boardColor,
  });

  final int boardColor;

  @override
  State<HostingPage> createState() => _HostingPageState();
}

class _HostingPageState extends State<HostingPage> {
  static const int _modeWifi = 0;
  static const int _modeBluetooth = 1;
  static const List<int> _clockOptions = [0, 5, 10, 15];

  int _mode = _modeWifi;
  int _timerMin = 10;
  int _pieceColor = Squares.white;
  bool _hosting = false;
  String? _error;
  late final TextEditingController _nameController;

  LanHostServer? _lanServer;
  NearbyHostSession? _nearbySession;

  bool get _bluetoothAvailable => NearbyTransport.isSupported;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: context.read<AppSettings>().profileName,
    );
  }

  @override
  void dispose() {
    _stopHosting();
    _nameController.dispose();
    super.dispose();
  }

  String get _hostName {
    final name = _nameController.text.trim();
    return name.isEmpty ? 'Player' : name;
  }

  Future<void> _startHosting() async {
    setState(() {
      _error = null;
      _hosting = true;
    });
    try {
      if (_mode == _modeWifi) {
        _lanServer = LanHostServer(
          hostName: _hostName,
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
          hostName: _hostName,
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
    connection.send(NetMessage.start(
      hostColor: _pieceColor,
      timerMin: _timerMin,
      name: _hostName,
    ));
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => MultiplayerGamePage(
          connection: connection,
          playerColor: _pieceColor,
          boardColor: widget.boardColor,
          timerMin: _timerMin,
        ),
      ),
    );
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
          title: const Text('Host Game'),
        ),
        body: SafeArea(
          child: _hosting ? _buildWaiting(context) : _buildSetup(context),
        ),
      ),
    );
  }

  Widget _buildSetup(BuildContext context) {
    final sc = StarChart.of(context);
    // Center outside the scroll view so the card sits mid-screen and
    // only scrolls when it doesn't fit.
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const MonoLabel('YOUR NAME'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _nameController,
                      maxLength: 16,
                      decoration: const InputDecoration(counterText: ''),
                      style: TextStyle(
                        fontFamily: 'DM Sans',
                        fontSize: 16,
                        color: sc.text,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_bluetoothAvailable) ...[
                      const MonoLabel('CONNECTION'),
                      SlidingSegmentedControl(
                        tabs: const {
                          _modeWifi: Text('Wi-Fi (LAN)'),
                          _modeBluetooth: Text('Bluetooth'),
                        },
                        selectIndex: _mode,
                        onValueChanged: (i) =>
                            setState(() => _mode = i ?? _modeWifi),
                      ),
                    ] else
                      Text(
                        'Hosting over Wi-Fi — both devices must be on the '
                        'same network or hotspot.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    const SizedBox(height: 16),
                    const MonoLabel('CLOCK PER PLAYER'),
                    SlidingSegmentedControl(
                      tabs: const {
                        0: Text('None'),
                        1: Text('5 min'),
                        2: Text('10 min'),
                        3: Text('15 min'),
                      },
                      selectIndex: _clockOptions.indexOf(_timerMin),
                      onValueChanged: (i) => setState(
                        () => _timerMin = _clockOptions[i ?? 2],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const MonoLabel('YOUR PIECES'),
                    SlidingSegmentedControl(
                      tabs: const {
                        Squares.white: Text('White'),
                        Squares.black: Text('Black'),
                      },
                      selectIndex: _pieceColor,
                      onValueChanged: (i) =>
                          setState(() => _pieceColor = i ?? Squares.white),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(color: sc.error),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      style: ButtonStyle(
                        minimumSize: WidgetStateProperty.all(
                          const Size.fromHeight(54),
                        ),
                      ),
                      onPressed: _startHosting,
                      icon: const Icon(Icons.wifi_tethering, size: 20),
                      label: const Text('Start Hosting'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWaiting(BuildContext context) {
    final sc = StarChart.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: CosmicLoader(size: 72),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Waiting for a friend to join…',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Broadcasting as “$_hostName” over '
                    '${_mode == _modeWifi ? 'Wi-Fi' : 'Bluetooth'}. '
                    'Keep this screen open.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'DM Sans',
                      fontSize: 13.5,
                      height: 1.5,
                      color: sc.text3,
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextButton(
                    onPressed: () {
                      _stopHosting();
                      setState(() => _hosting = false);
                    },
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
