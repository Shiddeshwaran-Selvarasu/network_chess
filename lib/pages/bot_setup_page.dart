import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:squares/squares.dart';

import '../state/app_settings.dart';
import '../theme/starchart_theme.dart';
import '../widgets/sliding_segmented.dart';
import 'game_page.dart';

/// "Play with Bot" setup screen from the design: difficulty + pieces,
/// then a star-yellow Start game CTA.
class BotSetupPage extends StatefulWidget {
  const BotSetupPage({super.key});

  @override
  State<BotSetupPage> createState() => _BotSetupPageState();
}

class _BotSetupPageState extends State<BotSetupPage> {
  int difficulty = 1; // Medium, like the design default.
  int pieceColor = Squares.white;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    final settings = context.watch<AppSettings>();
    return StarBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Play with Bot'),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: sc.nebula.withValues(
                                    alpha: sc.dark ? 0.16 : 0.1,
                                  ),
                                ),
                                child: Icon(
                                  Icons.smart_toy_outlined,
                                  size: 26,
                                  color: sc.nebula,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Play with Bot',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  Text(
                                    'Set up this game',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          const MonoLabel('DIFFICULTY'),
                          const SizedBox(height: 8),
                          SlidingSegmentedControl(
                            tabs: const {
                              0: Text('Easy'),
                              1: Text('Medium'),
                              2: Text('Hard'),
                            },
                            selectIndex: difficulty,
                            onValueChanged: (i) =>
                                setState(() => difficulty = i ?? 1),
                          ),
                          const SizedBox(height: 16),
                          const MonoLabel('YOUR PIECES'),
                          const SizedBox(height: 8),
                          SlidingSegmentedControl(
                            tabs: const {
                              Squares.white: Text('White'),
                              Squares.black: Text('Black'),
                            },
                            selectIndex: pieceColor,
                            onValueChanged: (i) =>
                                setState(() => pieceColor = i ?? 0),
                          ),
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            style: ButtonStyle(
                              minimumSize: WidgetStateProperty.all(
                                const Size.fromHeight(54),
                              ),
                            ),
                            icon: const Text('♟'),
                            label: const Text('Start game'),
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => GamePage(
                                    boardColor: settings.boardTheme,
                                    pieceColor: pieceColor,
                                    difficulty: difficulty,
                                  ),
                                ),
                              );
                            },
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
      ),
    );
  }
}
