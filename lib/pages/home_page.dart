import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dart:math' as math;

import '../state/app_settings.dart';
import '../theme/starchart_theme.dart';
import 'bot_setup_page.dart';
import 'coming_soon_page.dart';
import 'hosting_page.dart';
import 'joining_page.dart';
import 'settings_page.dart';
import 'splash_page.dart';

/// Home, per the final design: floating knight hero, a 2×2 grid of mode
/// tiles (Bot / Host / Join / Online), and a profile bar into Settings.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  void _push(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }

  @override
  Widget build(BuildContext context) {
    return StarBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 700;
              // Spec 2.2: wide menu (~900px cap) but never more than ~85%
              // of the available width.
              final maxWidth =
                  math.min(900.0, constraints.maxWidth * 0.85);
              return SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Padding(
                      // Spec 2.1: generous top padding above the logo
                      // (~72px desktop / ~90px mobile).
                      padding: EdgeInsets.fromLTRB(
                        wide ? 26 : 14,
                        wide ? 72 : 90,
                        wide ? 26 : 14,
                        40,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHero(context, wide),
                          SizedBox(height: wide ? 26 : 22),
                          _buildGrid(context, wide),
                          const SizedBox(height: 16),
                          _buildProfileBar(context),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHero(BuildContext context, bool wide) {
    final sc = StarChart.of(context);
    return Column(
      children: [
        const FloatingLogo(size: 70),
        const SizedBox(height: 14),
        Text(
          'Network Chess',
          style: TextStyle(
            fontFamily: 'Space Grotesk',
            fontWeight: FontWeight.w700,
            fontSize: wide ? 28 : 26,
            letterSpacing: -0.6,
            color: sc.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Play across the cosmos.',
          style: TextStyle(
            fontFamily: 'DM Sans',
            fontSize: 13.5,
            color: sc.text3,
          ),
        ),
      ],
    );
  }

  Widget _buildGrid(BuildContext context, bool wide) {
    final sc = StarChart.of(context);
    final settings = context.watch<AppSettings>();
    final tiles = [
      _ModeTile(
        icon: Icons.smart_toy_outlined,
        tint: sc.nebula,
        title: 'Play with Bot',
        subtitle: 'Offline vs the engine',
        wide: wide,
        onTap: () => _push(const BotSetupPage()),
      ),
      _ModeTile(
        icon: Icons.wifi_tethering,
        tint: sc.info,
        title: 'Host Game',
        subtitle: 'Wi-Fi or Bluetooth',
        wide: wide,
        onTap: () => _push(HostingPage(boardColor: settings.boardTheme)),
      ),
      _ModeTile(
        icon: Icons.person_search_outlined,
        tint: sc.success,
        title: 'Join Game',
        subtitle: 'Find a nearby host',
        wide: wide,
        onTap: () => _push(JoiningPage(boardColor: settings.boardTheme)),
      ),
      _ModeTile(
        icon: Icons.public,
        tint: sc.star,
        title: 'Online',
        subtitle: 'Coming soon',
        wide: wide,
        onTap: () => _push(const ComingSoonPage()),
      ),
    ];
    // Rows of two with intrinsic heights: tiles keep the design's minimum
    // size but grow with their content, so nothing overflows at any
    // window size or text scale.
    Widget row(Widget a, Widget b) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: a),
              const SizedBox(width: 14),
              Expanded(child: b),
            ],
          ),
        );
    return Column(
      children: [
        row(tiles[0], tiles[1]),
        const SizedBox(height: 14),
        row(tiles[2], tiles[3]),
      ],
    );
  }

  Widget _buildProfileBar(BuildContext context) {
    final sc = StarChart.of(context);
    final settings = context.watch<AppSettings>();
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _push(const SettingsPage()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                color: sc.overlay,
                boxShadow: sc.glowNebula,
              ),
              child: Center(
                child: Text(
                  settings.profileIcon,
                  style: TextStyle(fontSize: 22, color: sc.nebula, height: 1),
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    settings.profileName,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Space Grotesk',
                      fontWeight: FontWeight.w600,
                      fontSize: 15.5,
                      color: sc.text,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Profile · themes · settings',
                    style: TextStyle(
                      fontFamily: 'DM Sans',
                      fontSize: 12,
                      color: sc.text3,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.settings_outlined, size: 20, color: sc.text3),
          ],
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.wide,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    return Material(
      color: sc.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(wide ? 22 : 16),
          constraints: BoxConstraints(minHeight: wide ? 154 : 132),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: sc.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  color: tint.withValues(alpha: sc.dark ? 0.16 : 0.1),
                ),
                child: Icon(icon, size: 27, color: tint),
              ),
              const SizedBox(height: 12),
              const Spacer(),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Space Grotesk',
                  fontWeight: FontWeight.w600,
                  fontSize: wide ? 18 : 16,
                  color: sc.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'DM Sans',
                  fontSize: 12,
                  height: 1.4,
                  color: sc.text3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
