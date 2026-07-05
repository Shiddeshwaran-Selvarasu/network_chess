import 'dart:async';
import 'dart:math' as math;

import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:square_bishop/square_bishop.dart';
import 'package:squares/squares.dart';

import '../network/game_connection.dart';
import '../network/protocol.dart';
import '../state/app_settings.dart';
import '../theme/starchart_theme.dart';
import '../widgets/game_board.dart';
import '../widgets/game_widgets.dart';

/// The board screen for a game against a nearby friend, per the final
/// design: player rows with per-player clocks (when the host enabled a
/// clock), move history strip, resign, rematch, and a game-over overlay.
class MultiplayerGamePage extends StatefulWidget {
  const MultiplayerGamePage({
    super.key,
    required this.connection,
    required this.playerColor,
    required this.boardColor,
    this.timerMin = 0,
    this.opponentName = '',
  });

  final GameConnection connection;

  /// Squares.white or Squares.black — this device's side.
  final int playerColor;
  final int boardColor;

  /// Clock minutes per player; 0 = no clock. Chosen by the host.
  final int timerMin;
  final String opponentName;

  @override
  State<MultiplayerGamePage> createState() => _MultiplayerGamePageState();
}

class _MultiplayerGamePageState extends State<MultiplayerGamePage> {
  late bishop.Game game;
  late SquaresState state;
  StreamSubscription<NetMessage>? _sub;
  Timer? _clock;

  bool _gameEnded = false;
  GameOverInfo? _result;
  late String _opponent;
  int whiteTime = 0;
  int blackTime = 0;

  /// FEN after each ply (index 0 = initial position), for history preview.
  final List<String> _fens = [];

  /// Ply being viewed (0 = initial position); null = live board.
  int? viewPly;

  /// Delays the game-over popup so the final position stays visible first.
  Timer? _overlayTimer;

  /// True while our takeback request is awaiting the opponent's answer.
  bool _takebackPending = false;

  /// Both clocks freeze while a takeback request is being answered.
  bool _clockPaused = false;

  @override
  void initState() {
    super.initState();
    _opponent = widget.opponentName.isNotEmpty
        ? widget.opponentName
        : (widget.connection.peerName.isEmpty
            ? 'Opponent'
            : widget.connection.peerName);
    _startGame();
    _sub = widget.connection.messages.listen(
      _onMessage,
      onDone: _onConnectionLost,
    );
  }

  void _startGame() {
    game = bishop.Game(variant: bishop.Variant.standard());
    state = game.squaresState(widget.playerColor);
    _gameEnded = false;
    _result = null;
    whiteTime = widget.timerMin * 60;
    blackTime = widget.timerMin * 60;
    _fens
      ..clear()
      ..add(game.fen);
    viewPly = null;
    _takebackPending = false;
    _clockPaused = false;
    _startClock();
  }

  bool get _previewing => viewPly != null;

  /// The state shown on the board: live, or a historical snapshot.
  SquaresState get _displayState {
    final ply = viewPly;
    if (ply == null || ply >= _fens.length) return state;
    return bishop.Game(
      variant: bishop.Variant.standard(),
      fen: _fens[ply],
    ).squaresState(widget.playerColor);
  }

  void _startClock() {
    _clock?.cancel();
    if (widget.timerMin <= 0) return;
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_gameEnded || game.gameOver || !mounted || _clockPaused) return;
      setState(() {
        if (game.turn == Squares.white) {
          whiteTime--;
        } else {
          blackTime--;
        }
      });
      final flagged = whiteTime <= 0
          ? Squares.white
          : (blackTime <= 0 ? Squares.black : null);
      if (flagged != null) {
        _clock?.cancel();
        if (flagged == widget.playerColor) {
          // Tell the opponent we lost on time (authoritative for our side).
          widget.connection.send(const NetMessage.flag());
        }
        _endGame(GameOverInfo(
          kind: GameOverKind.timeout,
          won: flagged != widget.playerColor,
          opponentName: _opponent,
        ));
      }
    });
  }

  @override
  void dispose() {
    _overlayTimer?.cancel();
    _clock?.cancel();
    _sub?.cancel();
    widget.connection.close();
    super.dispose();
  }

  void _onMessage(NetMessage msg) {
    switch (msg.type) {
      case NetMessage.typeHello:
        final name = msg.data['name'];
        if (name is String && name.trim().isNotEmpty && mounted) {
          setState(() => _opponent = name.trim());
        }
        break;
      case NetMessage.typeMove:
        final from = msg.data['from'];
        final to = msg.data['to'];
        if (from is! int || to is! int) return;
        final move = Move(
          from: from,
          to: to,
          promo: msg.data['promo'] as String?,
        );
        final ok = game.makeSquaresMove(move);
        if (ok && mounted) {
          _fens.add(game.fen);
          setState(() => state = game.squaresState(widget.playerColor));
          _checkGameOver();
        }
        break;
      case NetMessage.typeResign:
        _endGame(GameOverInfo(
          kind: GameOverKind.resign,
          won: true,
          opponentName: _opponent,
        ));
        break;
      case NetMessage.typeFlag:
        _endGame(GameOverInfo(
          kind: GameOverKind.timeout,
          won: true,
          opponentName: _opponent,
        ));
        break;
      case NetMessage.typeTakeback:
        if (_gameEnded || game.gameOver) break;
        setState(() => _clockPaused = true);
        showTakebackRequest(
          context,
          opponentName: _opponent,
          onAccept: () {
            widget.connection.send(const NetMessage.takebackAccept());
            _applyTakeback(requesterColor: 1 - widget.playerColor);
          },
          onDecline: () {
            widget.connection.send(const NetMessage.takebackDecline());
            if (mounted) setState(() => _clockPaused = false);
          },
        );
        break;
      case NetMessage.typeTakebackAccept:
        if (_takebackPending) {
          _takebackPending = false;
          _applyTakeback(requesterColor: widget.playerColor);
          if (mounted) {
            showStarToast(context, 'Takeback accepted');
          }
        }
        break;
      case NetMessage.typeTakebackDecline:
        if (_takebackPending && mounted) {
          setState(() {
            _takebackPending = false;
            _clockPaused = false;
          });
          showStarToast(context, '$_opponent declined the takeback');
        }
        break;
      case NetMessage.typeRematch:
        _rematch(remote: true);
        break;
      case NetMessage.typeBye:
        _endGame(GameOverInfo(
          kind: GameOverKind.opponentLeft,
          won: true,
          opponentName: _opponent,
        ));
        break;
    }
  }

  void _onConnectionLost() {
    if (!_gameEnded && mounted) {
      _endGame(GameOverInfo(
        kind: GameOverKind.connectionLost,
        won: false,
        opponentName: _opponent,
      ));
    }
  }

  void _onMove(Move move) {
    if (_gameEnded || _previewing) return;
    if (state.state != PlayState.ourTurn) return;
    final ok = game.makeSquaresMove(move);
    if (!ok) return;
    _fens.add(game.fen);
    widget.connection.send(
      NetMessage.move(from: move.from, to: move.to, promo: move.promo),
    );
    setState(() => state = game.squaresState(widget.playerColor));
    _checkGameOver();
  }

  void _checkGameOver() {
    if (!game.gameOver || _gameEnded) return;
    _endGame(GameOverInfo(
      kind: game.checkmate ? GameOverKind.checkmate : GameOverKind.draw,
      won: game.checkmate && game.turn != widget.playerColor,
      opponentName: _opponent,
    ));
  }

  void _endGame(GameOverInfo info) {
    if (_gameEnded || !mounted) return;
    _clock?.cancel();
    // Result shows inline first (status + Rematch/Leave); the popup
    // arrives after 5 seconds, per the design.
    setState(() {
      _gameEnded = true;
      _result = info;
    });
    _overlayTimer?.cancel();
    _overlayTimer = Timer(const Duration(seconds: 5), () {
      final result = _result;
      if (!mounted || !_gameEnded || result == null) return;
      final canRematch = result.kind != GameOverKind.opponentLeft &&
          result.kind != GameOverKind.connectionLost;
      showGameOverOverlay(
        context,
        info: result,
        onPlayAgain: canRematch ? () => _rematch(remote: false) : null,
        onLeave: _leave,
      );
    });
  }

  void _rematch({required bool remote}) {
    if (!mounted) return;
    _overlayTimer?.cancel();
    if (!remote) widget.connection.send(const NetMessage.rematch());
    // Close the game-over overlay if it is showing.
    Navigator.popUntil(context, (route) => route is! DialogRoute);
    setState(() => _startGame());
    if (remote) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$_opponent started a rematch')),
      );
    }
  }

  bool get _iHaveMoved {
    final len = game.moveHistorySan.length;
    return widget.playerColor == Squares.white ? len >= 1 : len >= 2;
  }

  void _requestTakeback() {
    if (_takebackPending || _gameEnded || !_iHaveMoved) return;
    setState(() {
      _takebackPending = true;
      _clockPaused = true; // both clocks freeze until answered
    });
    widget.connection.send(const NetMessage.takeback());
  }

  /// Rewinds the requester's last move. Both sides run the same logic:
  /// two plies when the requester is to move (opponent already replied),
  /// otherwise one.
  void _applyTakeback({required int requesterColor}) {
    if (!mounted || game.moveHistorySan.isEmpty) return;
    final plies = game.turn == requesterColor ? 2 : 1;
    setState(() {
      for (var i = 0; i < plies && game.canUndo; i++) {
        game.undo();
        if (_fens.length > 1) _fens.removeLast();
      }
      viewPly = null;
      _clockPaused = false;
      state = game.squaresState(widget.playerColor);
    });
  }

  void _leave() {
    _overlayTimer?.cancel();
    widget.connection.send(const NetMessage.bye());
    Navigator.pop(context);
  }

  void _confirmResign() {
    if (_gameEnded) return;
    showLeaveConfirm(
      context,
      title: 'Resign game?',
      message: 'You will forfeit this game against $_opponent.',
      confirmLabel: 'Resign',
      onConfirm: _resign,
    );
  }

  void _resign() {
    widget.connection.send(const NetMessage.resign());
    _endGame(GameOverInfo(
      kind: GameOverKind.resign,
      won: false,
      opponentName: _opponent,
    ));
  }

  void _confirmLeave() {
    if (_gameEnded) {
      _leave();
      return;
    }
    showLeaveConfirm(
      context,
      title: 'Leave game?',
      message: 'Leaving will forfeit the game for your opponent.',
      onConfirm: _leave,
    );
  }

  bool get _ourTurn => state.state == PlayState.ourTurn;

  String get _statusText {
    if (_result != null) {
      switch (_result!.kind) {
        case GameOverKind.draw:
          return 'Stalemate · draw';
        case GameOverKind.timeout:
          return _result!.won ? 'Win on time' : 'Lost on time';
        case GameOverKind.resign:
          return _result!.won ? 'Opponent resigned' : 'You resigned';
        case GameOverKind.opponentLeft:
          return 'Opponent left';
        case GameOverKind.connectionLost:
          return 'Connection lost';
        case GameOverKind.checkmate:
          return _result!.won ? 'Checkmate · you win' : 'Checkmate · you lose';
      }
    }
    return _ourTurn ? 'Your turn' : "$_opponent's turn";
  }

  Color _dotColor(StarChart sc) {
    final r = _result;
    if (r != null) {
      if (r.won) return sc.star;
      return r.kind == GameOverKind.draw ? sc.info : sc.error;
    }
    return _ourTurn ? sc.success : sc.warn;
  }

  PlayerRow _row(BuildContext context, {required bool me, bool filled = false}) {
    final sc = StarChart.of(context);
    final settings = context.read<AppSettings>();
    final captured = CapturedMaterial.fromFen(game.fen);
    final color = me ? widget.playerColor : 1 - widget.playerColor;
    final isWhite = color == Squares.white;
    final active = !_gameEnded &&
        !game.gameOver &&
        game.turn == color &&
        !_previewing;
    // Result badge once the game ends: ★ winner, # loser, ½ draw.
    String? badge;
    Color? badgeColor;
    final r = _result;
    if (r != null) {
      if (r.kind == GameOverKind.draw) {
        badge = '½';
        badgeColor = sc.info;
      } else if (r.kind == GameOverKind.checkmate ||
          r.kind == GameOverKind.resign ||
          r.kind == GameOverKind.timeout) {
        final rowWon = me ? r.won : !r.won;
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
          : Icon(Icons.person_outline, size: 21, color: sc.nebula),
      name: me ? settings.profileName : _opponent,
      sub: isWhite ? 'White' : 'Black',
      captured: isWhite ? captured.byWhite : captured.byBlack,
      advantage: isWhite ? captured.advantage : -captured.advantage,
      active: active,
    );
  }

  /// Separate clock chips (design's ClockChip), outside the player rows.
  Widget _clockBar(BuildContext context) {
    final myWhite = widget.playerColor == Squares.white;
    final live = !_gameEnded && !game.gameOver && !_previewing;
    ClockChip chip({required bool me}) {
      final isWhite = me ? myWhite : !myWhite;
      return ClockChip(
        seconds: isWhite ? whiteTime : blackTime,
        active: live && game.turn == (isWhite ? Squares.white : Squares.black),
        isWhite: isWhite,
        paused: _clockPaused && !_gameEnded,
      );
    }

    return Row(
      children: [
        Expanded(child: chip(me: false)),
        const SizedBox(width: 8),
        Expanded(child: chip(me: true)),
      ],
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
            title: Text('vs $_opponent'),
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
    final sc = StarChart.of(context);
    final r = _result;
    if (r == null) return (null, null);
    if (r.kind == GameOverKind.draw) {
      final half = KingBadge('½', sc.info);
      return (half, half);
    }
    if (r.kind != GameOverKind.checkmate &&
        r.kind != GameOverKind.resign &&
        r.kind != GameOverKind.timeout) {
      return (null, null);
    }
    final whiteWon = r.won == (widget.playerColor == Squares.white);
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
      interactive: !_previewing,
      whiteKingBadge: whiteBadge,
      blackKingBadge: blackBadge,
    );
  }

  MoveStrip _buildStrip(BuildContext context) {
    return MoveStrip(
      sans: game.moveHistorySan,
      whiteIsMine: widget.playerColor == Squares.white,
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
              _buildStrip(context),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.timerMin > 0) ...[
                    _clockBar(context),
                    const SizedBox(height: 8),
                  ],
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
                      if (widget.timerMin > 0) ...[
                        const SizedBox(height: 12),
                        _clockBar(context),
                      ],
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
                            color: _gameEnded ? _dotColor(sc) : sc.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (!_gameEnded && !_ourTurn)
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
    final sc = StarChart.of(context);
    if (_gameEnded) {
      final canRematch = _result != null &&
          _result!.kind != GameOverKind.opponentLeft &&
          _result!.kind != GameOverKind.connectionLost;
      final buttons = <Widget>[
        if (canRematch)
          FilledButton.icon(
            onPressed: () => _rematch(remote: false),
            icon: const Text('✦'),
            label: const Text('Rematch'),
          ),
        TextButton(
          onPressed: _leave,
          child: const Text('Leave'),
        ),
      ];
      // Full-width Rematch + Leave, per the design recording.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < buttons.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            buttons[i],
          ],
        ],
      );
    }
    // Takeback (needs the opponent's approval) above the resign pill.
    final takeback = ElevatedButton.icon(
      onPressed: _takebackPending || _previewing || !_iHaveMoved
          ? null
          : _requestTakeback,
      icon: _takebackPending
          ? const ThreeDots(size: 4.5)
          : const Icon(Icons.replay_rounded, size: 18),
      label: Text(
        _takebackPending ? 'Waiting for answer…' : 'Request takeback',
      ),
    );
    final resign = FilledButton.icon(
      onPressed: _previewing ? null : _confirmResign,
      style: FilledButton.styleFrom(
        backgroundColor: sc.error,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(46),
      ),
      icon: const Icon(Icons.flag_outlined, size: 18),
      label: const Text('Resign'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        takeback,
        const SizedBox(height: 10),
        resign,
      ],
    );
  }
}
