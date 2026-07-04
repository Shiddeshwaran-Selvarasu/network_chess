import 'dart:async';

import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter/material.dart';
import 'package:square_bishop/square_bishop.dart';
import 'package:squares/squares.dart';

import '../network/game_connection.dart';
import '../network/protocol.dart';

/// The board screen for a game against a nearby friend.
/// Both sides run the same [bishop.Game]; moves are exchanged over
/// [GameConnection] as square indices.
class MultiplayerGamePage extends StatefulWidget {
  const MultiplayerGamePage({
    super.key,
    required this.connection,
    required this.playerColor,
    required this.boardColor,
  });

  final GameConnection connection;

  /// Squares.white or Squares.black — this device's side.
  final int playerColor;
  final int boardColor;

  @override
  State<MultiplayerGamePage> createState() => _MultiplayerGamePageState();
}

class _MultiplayerGamePageState extends State<MultiplayerGamePage> {
  late bishop.Game game;
  late SquaresState state;
  StreamSubscription<NetMessage>? _sub;
  bool _gameEnded = false;

  List<BoardTheme> boards = [
    BoardTheme.brown,
    BoardTheme.blueGrey,
    BoardTheme.dart,
    BoardTheme.pink,
  ];

  @override
  void initState() {
    super.initState();
    game = bishop.Game(variant: bishop.Variant.standard());
    state = game.squaresState(widget.playerColor);
    _sub = widget.connection.messages.listen(
      _onMessage,
      onDone: _onConnectionLost,
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    widget.connection.close();
    super.dispose();
  }

  void _onMessage(NetMessage msg) {
    switch (msg.type) {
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
          setState(() => state = game.squaresState(widget.playerColor));
          _checkGameOver();
        }
        break;
      case NetMessage.typeResign:
        _endGame('You win!', 'Your opponent resigned.');
        break;
      case NetMessage.typeBye:
        _endGame('Opponent left', 'Your opponent left the game.');
        break;
    }
  }

  void _onConnectionLost() {
    if (!_gameEnded && mounted) {
      _endGame('Connection lost', 'The connection to your opponent was lost.');
    }
  }

  void _onMove(Move move) {
    if (_gameEnded) return;
    if (state.state != PlayState.ourTurn) return;
    final ok = game.makeSquaresMove(move);
    if (!ok) return;
    widget.connection.send(
      NetMessage.move(from: move.from, to: move.to, promo: move.promo),
    );
    setState(() => state = game.squaresState(widget.playerColor));
    _checkGameOver();
  }

  void _checkGameOver() {
    if (!game.gameOver || _gameEnded) return;
    String title;
    String body;
    if (game.checkmate) {
      // The side to move is the one who got mated.
      final playerLost = game.turn == widget.playerColor;
      title = playerLost ? 'You lost' : 'You won!';
      body = 'Checkmate.';
    } else {
      title = 'Draw';
      body = 'The game ended in a draw.';
    }
    _endGame(title, body);
  }

  void _endGame(String title, String body) {
    if (_gameEnded || !mounted) return;
    setState(() => _gameEnded = true);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext); // dialog
              Navigator.pop(context); // game page
            },
            child: const Text('Leave'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('View board'),
          ),
        ],
      ),
    );
  }

  void _confirmLeave() {
    if (_gameEnded) {
      Navigator.pop(context);
      return;
    }
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 25),
            Padding(
              padding: EdgeInsets.all(5),
              child: Text('Leave game?'),
            ),
          ],
        ),
        content: const Text(
          'Leaving will forfeit the game for your opponent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              widget.connection.send(const NetMessage.bye());
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text(
              'Leave',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  String get _statusText {
    if (_gameEnded) return 'Game over';
    if (state.state == PlayState.ourTurn) return 'Your turn';
    return "Opponent's turn";
  }

  @override
  Widget build(BuildContext context) {
    final opponent = widget.connection.peerName.isEmpty
        ? 'Opponent'
        : widget.connection.peerName;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _confirmLeave,
          ),
          title: Text('vs $opponent'),
          centerTitle: true,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.15,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _statusText,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'You play '
                      '${widget.playerColor == Squares.white ? "White" : "Black"}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.black,
                    border: Border.all(color: Colors.black, width: 5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BoardController(
                      state: state.board,
                      playState: state.state,
                      pieceSet: PieceSet.merida(),
                      theme: boards[widget.boardColor],
                      moves: state.moves,
                      onMove: _onMove,
                      onPremove: _onMove,
                      markerTheme: MarkerTheme(
                        empty: MarkerTheme.dot,
                        piece: MarkerTheme.corners(),
                      ),
                      promotionBehaviour: PromotionBehaviour.autoPremove,
                      animatePieces: true,
                      animationDuration: const Duration(milliseconds: 250),
                      animationCurve: Curves.easeInOut,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextButton.icon(
                onPressed: _gameEnded
                    ? null
                    : () {
                        widget.connection.send(const NetMessage.resign());
                        _endGame('You lost', 'You resigned.');
                      },
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Resign'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
