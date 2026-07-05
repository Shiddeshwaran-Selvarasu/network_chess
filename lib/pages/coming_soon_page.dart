import 'package:flutter/material.dart';

import '../theme/starchart_theme.dart';

/// "Online — coming soon" screen from the design.
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key});

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    return StarBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Online'),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          color: sc.star.withValues(
                            alpha: sc.dark ? 0.14 : 0.16,
                          ),
                          boxShadow: sc.glowStar,
                        ),
                        child: Icon(Icons.public, size: 52, color: sc.star),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: sc.star.withValues(
                            alpha: sc.dark ? 0.12 : 0.14,
                          ),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: sc.star.withValues(alpha: 0.33),
                          ),
                        ),
                        child: Text(
                          'COMING SOON',
                          style: TextStyle(
                            fontFamily: 'Space Mono',
                            fontSize: 11,
                            letterSpacing: 1,
                            color: sc.star,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Online play',
                        style: TextStyle(
                          fontFamily: 'Space Grotesk',
                          fontWeight: FontWeight.w700,
                          fontSize: 26,
                          letterSpacing: -0.5,
                          color: sc.text,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Ranked matchmaking, friend invites, and '
                        'cross-galaxy games are on the way. For now, play '
                        'the computer or a friend on your local network.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'DM Sans',
                          fontSize: 14.5,
                          height: 1.55,
                          color: sc.text3,
                        ),
                      ),
                      const SizedBox(height: 26),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new, size: 14),
                        label: const Text('Back to menu'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
