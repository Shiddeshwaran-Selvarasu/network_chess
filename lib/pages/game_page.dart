import 'package:flutter/material.dart';
import 'package:network_chess/engine/chess_ai.dart';
import 'package:network_chess/widgets/loading_animation.dart';
import 'package:square_bishop/square_bishop.dart';
import 'package:squares/squares.dart';
import 'package:bishop/bishop.dart' as bishop;

/// Play against the computer. The engine strength is set by [difficulty]
/// (see [Difficulty]) and the search runs off the UI thread.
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

  List<BoardTheme> boards = [
    BoardTheme.brown,
    BoardTheme.blueGrey,
    BoardTheme.dart,
    BoardTheme.pink,
  ];

  static const List<String> _difficultyNames = ['Easy', 'Medium', 'Hard'];

  @override
  void initState() {
    super.initState();
    _resetGame(false);
    // If the player chose black, the computer (white) moves first.
    if (widget.pieceColor == Squares.black) {
      WidgetsBinding.instance.addPostFrameCallback((_) => aiMove());
    }
  }

  void _resetGame([bool ss = true]) {
    game = bishop.Game(variant: bishop.Variant.standard());
    state = game.squaresState(widget.pieceColor);
    _gameOverShown = false;
    if (ss) setState(() {});
  }

  void _onMove(Move move) async {
    if (aiThinking) return;
    bool result = game.makeSquaresMove(move);
    if (result) {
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
      if (move != null) game.makeMove(move);
    }
    setState(() {
      aiThinking = false;
      state = game.squaresState(widget.pieceColor);
    });
    if (game.gameOver) _showGameOver();
  }

  void _showGameOver() {
    if (_gameOverShown || !mounted) return;
    _gameOverShown = true;
    String title;
    String body;
    if (game.checkmate) {
      final playerLost = game.turn == widget.pieceColor;
      title = playerLost ? 'You lost' : 'You won!';
      body = 'Checkmate.';
    } else {
      title = 'Draw';
      body = 'The game ended in a draw.';
    }
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Leave'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _resetGame();
              if (widget.pieceColor == Squares.black) aiMove();
            },
            child: const Text('Play again'),
          ),
        ],
      ),
    );
  }

  showAlert(var context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Row(
            children: const [
              Icon(
                Icons.warning_amber_rounded,
                color: Colors.red,
                size: 25,
              ),
              Padding(
                padding: EdgeInsets.all(5),
                child: Text("Discard game?"),
              ),
            ],
          ),
          actionsPadding:
              const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
          content: const Text(
            "Are sure you want to leave the game your progress will be deleted",
          ),
          actionsAlignment: MainAxisAlignment.end,
          elevation: 5,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text(
                "Cancel",
                style: TextStyle(
                  color: Colors.blue,
                  fontWeight: FontWeight.w500,
                  fontSize: 20,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: const Text(
                    "Leave",
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w500,
                      fontSize: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            showAlert(context);
          },
        ),
        title: Text('AI Chess (${_difficultyNames[widget.difficulty]})'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          aiThinking
              ? SizedBox(
                  height: MediaQuery.of(context).size.height * 0.2,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 25,
                        horizontal: MediaQuery.of(context).size.width * 0.4,
                      ),
                      child: const ColorLoader(
                        dotRadius: 10,
                        radius: 25,
                      ),
                    ),
                  ),
                )
              : SizedBox(height: MediaQuery.of(context).size.height * 0.2),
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
                    state: flipBoard ? state.board.flipped() : state.board,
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
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (!aiThinking && game.canUndo) {
            setState(() {
              game.undo();
              game.undo();
              state = game.squaresState(widget.pieceColor);
            });
          }
        },
        child: const Icon(Icons.undo),
      ),
    );
  }
}
