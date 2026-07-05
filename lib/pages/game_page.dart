import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:network_chess/engine/chess_ai.dart';
import 'package:provider/provider.dart';
import 'package:square_bishop/square_bishop.dart';
import 'package:squares/squares.dart';
import 'package:bishop/bishop.dart' as bishop;

import '../state/app_settings.dart';
import '../theme/starchart_theme.dart';
import '../widgets/game_board.dart';
import '../widgets/game_widgets.dart';

/// Play against the bot. Layout per the final design:
/// - narrow: thinking bar, move strip, opponent row, board, own row, actions
/// - wide: (move strip + board) column beside a panel card
class GamePage extends StatefulWidget {
  const GamePage({
    super.key,
    required this.boardColor,
    required this.pieceColor,
    this.difficulty = Difficulty.easy,
  });

  final int boardColor;
  final int pieceColor;
  final int difficulty;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late bishop.Game game;
  late SquaresState state;
  bool aiThinking = false;
  bool flipBoard = false;
  bool _gameOverShown = false;

  /// FEN after each ply, starting with the initial position; used to
  /// preview any point of the game from the history strip.
  final List<String> _fens = [];

  /// Ply being viewed (0 = initial position); null = live board.
  int? viewPly;

  /// Delays the game-over popup so the final position stays visible first.
  Timer? _overlayTimer;

  static const List<String> _difficultyNames = ['Easy', 'Medium', 'Hard'];

  @override
  void dispose() {
    _overlayTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _resetGame(false);
    if (widget.pieceColor == Squares.black) {
      WidgetsBinding.instance.addPostFrameCallback((_) => aiMove());
    }
  }

  void _resetGame([bool ss = true]) {
    _overlayTimer?.cancel();
    game = bishop.Game(variant: bishop.Variant.standard());
    state = game.squaresState(widget.pieceColor);
    _gameOverShown = false;
    _fens
      ..clear()
      ..add(game.fen);
    viewPly = null;
    if (ss) setState(() {});
  }

  bool get _previewing => viewPly != null;

  /// The state shown on the board: live, or a historical snapshot.
  SquaresState get _displayState {
    final ply = viewPly;
    if (ply == null || ply >= _fens.length) return state;
    return bishop.Game(
      variant: bishop.Variant.standard(),
      fen: _fens[ply],
    ).squaresState(widget.pieceColor);
  }

  void _newGame() {
    _resetGame();
    if (widget.pieceColor == Squares.black) aiMove();
  }

  bool get _playerHasMoved {
    final len = game.moveHistorySan.length;
    return widget.pieceColor == Squares.white ? len >= 1 : len >= 2;
  }

  void _undoMove() {
    if (aiThinking || _previewing || !_playerHasMoved) return;
    setState(() {
      game.undo();
      game.undo();
      if (_fens.length > 2) _fens.removeRange(_fens.length - 2, _fens.length);
      state = game.squaresState(widget.pieceColor);
    });
  }

  void _onMove(Move move) async {
    if (aiThinking || _previewing) return;
    bool result = game.makeSquaresMove(move);
    if (result) {
      _fens.add(game.fen);
      setState(() => state = game.squaresState(widget.pieceColor));
    }
    if (game.gameOver) {
      _showGameOver();
      return;
    }
    if (state.state == PlayState.theirTurn && !aiThinking) {
      await aiMove();
    }
  }

  Future<void> aiMove() async {
    if (game.gameOver || !mounted) return;
    setState(() => aiThinking = true);
    String? alg;
    try {
      alg = await computeAiMove(game.fen, widget.difficulty);
    } catch (_) {
      alg = null;
    }
    if (!mounted) return;
    if (alg != null) {
      final move = game.getMove(alg);
      if (move != null && game.makeMove(move)) _fens.add(game.fen);
    }
    setState(() {
      aiThinking = false;
      state = game.squaresState(widget.pieceColor);
    });
    if (game.gameOver) _showGameOver();
  }

  bool get _won => game.checkmate && game.turn != widget.pieceColor;

  void _showGameOver() {
    if (_gameOverShown || !mounted) return;
    _gameOverShown = true;
    // Show the result inline first (status + Rematch/Leave); the popup
    // arrives after 5 seconds, per the design.
    setState(() {});
    _overlayTimer?.cancel();
    _overlayTimer = Timer(const Duration(seconds: 5), _showOverlayNow);
  }

  void _showOverlayNow() {
    if (!mounted || !game.gameOver) return;
    showGameOverOverlay(
      context,
      info: GameOverInfo(
        kind: game.checkmate ? GameOverKind.checkmate : GameOverKind.draw,
        won: _won,
        opponentName: 'The bot',
      ),
      onPlayAgain: _newGame,
      onLeave: () => Navigator.pop(context),
    );
  }

  void _confirmLeave() {
    if (game.gameOver || !_playerHasMoved) {
      Navigator.pop(context);
      return;
    }
    showLeaveConfirm(
      context,
      title: 'Discard game?',
      message: 'Are you sure you want to leave? Your progress will be lost.',
      onConfirm: () => Navigator.pop(context),
    );
  }

  String get _statusText {
    if (game.gameOver) {
      if (!game.checkmate) return 'Stalemate · draw';
      return _won ? 'Checkmate · you win' : 'Checkmate · you lose';
    }
    if (aiThinking || state.state != PlayState.ourTurn) {
      return 'Bot is thinking…';
    }
    return 'Your turn';
  }

  Color _dotColor(StarChart sc) {
    if (game.gameOver) {
      if (!game.checkmate) return sc.info;
      return _won ? sc.star : sc.error;
    }
    return state.state == PlayState.ourTurn ? sc.success : sc.warn;
  }

  PlayerRow _row(BuildContext context, {required bool me, bool filled = false}) {
    final sc = StarChart.of(context);
    final settings = context.read<AppSettings>();
    final captured = CapturedMaterial.fromFen(game.fen);
    final color = me ? widget.pieceColor : 1 - widget.pieceColor;
    final isWhite = color == Squares.white;
    final active = !game.gameOver && game.turn == color && !_previewing;
    // Result badge once the game ends: ★ winner, # loser, ½ draw.
    String? badge;
    Color? badgeColor;
    if (game.gameOver) {
      if (!game.checkmate) {
        badge = '½';
        badgeColor = sc.info;
      } else {
        final rowWon = me ? _won : !_won;
        badge = rowWon ? '★' : '#';
        badgeColor = rowWon ? sc.star : sc.error;
      }
    }
    return PlayerRow(
      filled: filled,
      badge: badge,
      badgeColor: badgeColor,
      avatar: me
          ? Text(
              settings.profileIcon,
              style: TextStyle(fontSize: 19, height: 1, color: sc.nebula),
            )
          : Icon(Icons.smart_toy_outlined, size: 21, color: sc.nebula),
      name: me ? settings.profileName : 'Bot',
      sub: me
          ? (isWhite ? 'White' : 'Black')
          : _difficultyNames[widget.difficulty],
      captured: isWhite ? captured.byWhite : captured.byBlack,
      advantage: isWhite ? captured.advantage : -captured.advantage,
      active: active,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      child: StarBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, size: 18),
              onPressed: _confirmLeave,
            ),
            title: Text('Bot · ${_difficultyNames[widget.difficulty]}'),
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 720;
                return wide
                    ? _buildWide(context, constraints)
                    : _buildNarrow(context, constraints);
              },
            ),
          ),
        ),
      ),
    );
  }

  (KingBadge?, KingBadge?) get _kingBadges {
    if (!game.gameOver) return (null, null);
    final sc = StarChart.of(context);
    if (!game.checkmate) {
      final half = KingBadge('½', sc.info);
      return (half, half);
    }
    final whiteWon = game.turn == Squares.black; // side to move got mated
    final star = KingBadge('★', sc.star);
    final mate = KingBadge('#', sc.error);
    return (whiteWon ? star : mate, whiteWon ? mate : star);
  }

  Widget _buildBoard(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final (whiteBadge, blackBadge) = _kingBadges;
    return GameBoard(
      state: _displayState,
      themeIndex: widget.boardColor,
      pieceSetIndex: settings.pieceSet,
      onMove: _onMove,
      flipped: flipBoard,
      interactive: !_previewing,
      whiteKingBadge: whiteBadge,
      blackKingBadge: blackBadge,
    );
  }

  MoveStrip _buildStrip(BuildContext context) {
    return MoveStrip(
      sans: game.moveHistorySan,
      whiteIsMine: widget.pieceColor == Squares.white,
      viewPly: viewPly,
      onSelect: (ply) => setState(() => viewPly = ply),
    );
  }

  Widget _buildNarrow(BuildContext context, BoxConstraints c) {
    // Constrain everything (history bar, rows, actions) to the board's
    // width so the strip never runs wider than the board.
    final side = math.min(
      c.maxWidth - 32.0,
      math.max(240.0, c.maxHeight - 300.0),
    );
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: side),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 4, 0, 10),
          child: Column(
            // Leftover space is split between the three groups:
            // history ↔ (profiles + board) ↔ buttons.
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 4,
                    child: aiThinking
                        ? const ClipRRect(
                            borderRadius:
                                BorderRadius.all(Radius.circular(4)),
                            child: LinearProgressIndicator(),
                          )
                        : null,
                  ),
                  const SizedBox(height: 8),
                  _buildStrip(context),
                ],
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _row(context, me: false),
                  AspectRatio(aspectRatio: 1, child: _buildBoard(context)),
                  _row(context, me: true),
                ],
              ),
              _buildActions(context, compact: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWide(BuildContext context, BoxConstraints c) {
    final sc = StarChart.of(context);
    // The board side drives the whole layout: the history bar sits in the
    // same fixed-width column, so it is exactly as wide as the board.
    const panelW = 290.0;
    const gap = 24.0;
    const stripH = 42.0;
    const stripGap = 12.0;
    final side = math
        .min(
          math.min(
            c.maxWidth - 44 - panelW - gap,
            c.maxHeight - 44 - stripH - stripGap,
          ),
          720.0,
        )
        .clamp(240.0, 720.0)
        .toDouble();
    return Center(
      child: SizedBox(
        height: side + stripH + stripGap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: side,
              child: Column(
                children: [
                  _buildStrip(context),
                  const SizedBox(height: stripGap),
                  Expanded(child: _buildBoard(context)),
                ],
              ),
            ),
            const SizedBox(width: gap),
            SizedBox(
              width: panelW,
              // Start the panel where the board starts (below the strip).
              child: Padding(
                padding: const EdgeInsets.only(top: stripH + stripGap),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _row(context, me: false, filled: true),
                      const SizedBox(height: 10),
                      _row(context, me: true, filled: true),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: sc.sunken,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: game.gameOver ? _dotColor(sc) : sc.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (aiThinking)
                              const ThreeDots(size: 5.5)
                            else
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: _dotColor(sc),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: _dotColor(sc)
                                          .withValues(alpha: 0.6),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _statusText,
                                style: TextStyle(
                                  fontFamily: 'DM Sans',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: sc.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildActions(context, compact: false),
                    ],
                  ),
                ),
                ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context, {required bool compact}) {
    if (game.gameOver) {
      final buttons = [
        FilledButton.icon(
          onPressed: _newGame,
          icon: const Text('✦'),
          label: const Text('Rematch'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Leave'),
        ),
      ];
      // Full-width Rematch + Leave, per the design.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          buttons[0],
          const SizedBox(height: 10),
          buttons[1],
        ],
      );
    }
    // Compact buttons share the available width (Expanded) so they can
    // never overflow on narrow/mobile screens.
    final tightPad = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
    );
    final undo = compact
        ? OutlinedButton.icon(
            style: tightPad,
            onPressed: aiThinking || _previewing || !_playerHasMoved
                ? null
                : _undoMove,
            icon: const Icon(Icons.undo, size: 16),
            label: const Text('Undo'),
          )
        : ElevatedButton.icon(
            onPressed: aiThinking || _previewing || !_playerHasMoved
                ? null
                : _undoMove,
            icon: const Icon(Icons.undo, size: 18),
            label: const Text('Undo move'),
          );
    final flip = OutlinedButton.icon(
      style: compact ? tightPad : null,
      onPressed: () => setState(() => flipBoard = !flipBoard),
      icon: const Icon(Icons.swap_vert, size: 16),
      label: const Text('Flip'),
    );
    final newGame = OutlinedButton.icon(
      style: compact ? tightPad : null,
      onPressed: aiThinking ? null : _newGame,
      icon: const Text('✦'),
      label: const Text('New'),
    );
    if (compact) {
      return Row(
        children: [
          Expanded(child: undo),
          const SizedBox(width: 8),
          Expanded(child: flip),
          const SizedBox(width: 8),
          Expanded(child: newGame),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        undo,
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: flip),
            const SizedBox(width: 8),
            Expanded(child: newGame),
          ],
        ),
      ],
    );
  }
}
