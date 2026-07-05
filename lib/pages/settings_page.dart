import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_settings.dart';
import '../theme/starchart_theme.dart';
import '../widgets/game_board.dart';
import '../widgets/sliding_segmented.dart';

/// Settings screen from the design: Profile (avatar + display name) and
/// Appearance (app theme, board theme, piece set).
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: context.read<AppSettings>().profileName,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    return StarBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Settings'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildProfileCard(context, settings),
                      const SizedBox(height: 16),
                      _buildAppearanceCard(context, settings),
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

  Widget _buildProfileCard(BuildContext context, AppSettings settings) {
    final sc = StarChart.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Profile', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            const MonoLabel('AVATAR'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                for (final icon in AppSettings.avatarIcons)
                  _AvatarButton(
                    icon: icon,
                    selected: settings.profileIcon == icon,
                    onTap: () => settings.profileIcon = icon,
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const MonoLabel('DISPLAY NAME'),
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
              onChanged: (v) => settings.profileName = v,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppearanceCard(BuildContext context, AppSettings settings) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            const MonoLabel('APP THEME'),
            const SizedBox(height: 8),
            SlidingSegmentedControl(
              tabs: const {
                0: Text('Dark'),
                1: Text('Light'),
                2: Text('System'),
              },
              selectIndex: switch (settings.themeMode) {
                ThemeMode.dark => 0,
                ThemeMode.light => 1,
                ThemeMode.system => 2,
              },
              onValueChanged: (i) => settings.themeMode = switch (i) {
                1 => ThemeMode.light,
                2 => ThemeMode.system,
                _ => ThemeMode.dark,
              },
            ),
            const SizedBox(height: 18),
            const MonoLabel('BOARD THEME'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int i = 0; i < kBoardThemes.length; i++)
                  ChoiceChip(
                    avatar: BoardThemeSwatch(themeIndex: i),
                    label: Text(kBoardThemeNames[i]),
                    selected: settings.boardTheme == i,
                    onSelected: (_) => settings.boardTheme = i,
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const MonoLabel('PIECE SET'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int i = 0; i < kPieceSetNames.length; i++)
                  ChoiceChip(
                    avatar: _PieceSwatch(index: i),
                    label: Text(kPieceSetNames[i]),
                    selected: settings.pieceSet == i,
                    onSelected: (_) => settings.pieceSet = i,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton({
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
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? sc.nebula : sc.border),
            boxShadow: selected ? sc.glowNebula : null,
          ),
          child: Center(
            child: Text(
              icon,
              style: TextStyle(
                fontSize: 21,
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

/// Mini two-square preview of a piece set (design's pieceSwatch).
class _PieceSwatch extends StatelessWidget {
  const _PieceSwatch({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final white = index == 1 ? '♔' : '♚';
    const black = '♛';
    final whiteColor = index == 2
        ? const Color(0xFFF6EFD8)
        : const Color(0xFFFBF3D6);
    final blackColor = switch (index) {
      1 => const Color(0xFF20204A),
      2 => const Color(0xFF2A2450),
      _ => const Color(0xFF241E48),
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 18,
            color: const Color(0xFF5B4FA8),
            child: Center(
              child: Text(
                white,
                style: TextStyle(fontSize: 12, height: 1, color: whiteColor),
              ),
            ),
          ),
          Container(
            width: 14,
            height: 18,
            color: const Color(0xFFD8CFF3),
            child: Center(
              child: Text(
                black,
                style: TextStyle(fontSize: 12, height: 1, color: blackColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
