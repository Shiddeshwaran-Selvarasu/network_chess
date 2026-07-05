import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_settings.dart';
import '../theme/starchart_theme.dart';
import 'home_page.dart';
import 'splash_page.dart';

/// Intro / welcome screen (spec 1.2): full screen, floating logo,
/// "Welcome", three feature rows, and a "Get started" CTA that opens
/// the first-run profile popup (spec 1.3).
class IntroPage extends StatelessWidget {
  const IntroPage({super.key});

  void _openProfilePopup(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const _ProfilePopup(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    return StarBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SizedBox.expand(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: FloatingLogo(size: 76)),
                        const SizedBox(height: 20),
                        Text(
                          'Welcome',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'A cosmic chess arena — play the engine or '
                          'challenge a friend on your local network.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'DM Sans',
                            fontSize: 14.5,
                            height: 1.5,
                            color: sc.text3,
                          ),
                        ),
                        const SizedBox(height: 28),
                        _FeatureRow(
                          icon: Icons.smart_toy_outlined,
                          tint: sc.nebula,
                          title: 'Play the bot',
                          subtitle: 'Three difficulty levels, offline',
                        ),
                        const SizedBox(height: 14),
                        _FeatureRow(
                          icon: Icons.wifi_tethering,
                          tint: sc.info,
                          title: 'Host & join',
                          subtitle: 'Over Wi-Fi or Bluetooth',
                        ),
                        const SizedBox(height: 14),
                        _FeatureRow(
                          icon: Icons.palette_outlined,
                          tint: sc.success,
                          title: 'Make it yours',
                          subtitle: 'Boards, pieces & your profile',
                        ),
                        const SizedBox(height: 30),
                        FilledButton(
                          style: ButtonStyle(
                            minimumSize: WidgetStateProperty.all(
                              const Size.fromHeight(52),
                            ),
                          ),
                          onPressed: () => _openProfilePopup(context),
                          child: const Text('Get started'),
                        ),
                      ],
                    ),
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

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            color: tint.withValues(alpha: sc.dark ? 0.15 : 0.1),
          ),
          child: Icon(icon, size: 23, color: tint),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Space Grotesk',
                  fontWeight: FontWeight.w600,
                  fontSize: 15.5,
                  color: sc.text,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'DM Sans',
                  fontSize: 12.5,
                  color: sc.text3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// First-run "Create your profile" modal (spec 1.3). The save button is
/// disabled until a non-empty name is entered.
class _ProfilePopup extends StatefulWidget {
  const _ProfilePopup();

  @override
  State<_ProfilePopup> createState() => _ProfilePopupState();
}

class _ProfilePopupState extends State<_ProfilePopup> {
  final _nameController = TextEditingController();
  String _icon = AppSettings.avatarIcons.first;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _canSave => _nameController.text.trim().isNotEmpty;

  void _save() {
    final settings = context.read<AppSettings>();
    settings.profileName = _nameController.text;
    settings.profileIcon = _icon;
    // One-time: stored in app data until the user clears it.
    settings.completeOnboarding();
    final navigator = Navigator.of(context);
    navigator.pop(); // close popup
    navigator.pushReplacement(
      MaterialPageRoute(builder: (context) => const HomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: sc.dark ? const Color(0xFF211D50) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: sc.border),
          boxShadow: sc.glowNebula,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: sc.overlay,
                    boxShadow: sc.glowNebula,
                  ),
                  child: Center(
                    child: Text(
                      _icon,
                      style: TextStyle(
                        fontSize: 30,
                        height: 1,
                        color: sc.nebula,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Create your profile',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Space Grotesk',
                  fontWeight: FontWeight.w700,
                  fontSize: 21,
                  color: sc.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Pick an avatar and a name to get started.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'DM Sans',
                  fontSize: 13.5,
                  color: sc.text3,
                ),
              ),
              const SizedBox(height: 20),
              const MonoLabel('AVATAR'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  for (final icon in AppSettings.avatarIcons)
                    _AvatarChoice(
                      icon: icon,
                      selected: _icon == icon,
                      onTap: () => setState(() => _icon = icon),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              const MonoLabel('DISPLAY NAME'),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                maxLength: 16,
                autofocus: true,
                decoration: const InputDecoration(
                  counterText: '',
                  hintText: 'Your name',
                ),
                style: TextStyle(
                  fontFamily: 'DM Sans',
                  fontSize: 16,
                  color: sc.text,
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (_canSave) _save();
                },
              ),
              const SizedBox(height: 22),
              FilledButton(
                style: ButtonStyle(
                  minimumSize:
                      WidgetStateProperty.all(const Size.fromHeight(50)),
                ),
                onPressed: _canSave ? _save : null,
                child: const Text('Enter the arena'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarChoice extends StatelessWidget {
  const _AvatarChoice({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    return Material(
      color: selected ? sc.nebula : sc.sunken,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: selected ? sc.nebula : sc.border),
            boxShadow: selected ? sc.glowNebula : null,
          ),
          child: Center(
            child: Text(
              icon,
              style: TextStyle(
                fontSize: 19,
                height: 1,
                color: selected
                    ? (sc.dark ? const Color(0xFF17143A) : Colors.white)
                    : sc.text2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
