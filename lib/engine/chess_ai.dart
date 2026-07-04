import 'dart:math';

import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter/foundation.dart';

/// Difficulty levels, matching the order on the home page.
class Difficulty {
  static const int easy = 0;
  static const int medium = 1;
  static const int hard = 2;
}

/// Computes the best move for the position [fen] at [difficulty].
///
/// The search runs in a background isolate (via [compute]) so the UI
/// stays responsive while the engine thinks. Returns the chosen move in
/// long algebraic form (e.g. `e2e4`, `f7f8q`), or null if the game is
/// already over.
Future<String?> computeAiMove(String fen, int difficulty) {
  return compute(_bestMove, <String, dynamic>{
    'fen': fen,
    'difficulty': difficulty,
  });
}

Future<String?> _bestMove(Map<String, dynamic> args) async {
  final game = bishop.Game(
    variant: bishop.Variant.standard(),
    fen: args['fen'] as String,
  );
  if (game.gameOver) return null;

  final int difficulty = args['difficulty'] as int;

  bishop.Move? move;
  switch (difficulty) {
    case Difficulty.easy:
      move = _easyMove(game);
      break;
    case Difficulty.medium:
      final result = await bishop.Engine(game: game).search(
        maxDepth: 3,
        timeLimit: 1200,
        timeBuffer: 400,
      );
      move = result.move;
      break;
    case Difficulty.hard:
    default:
      final result = await bishop.Engine(game: game).search(
        maxDepth: 5,
        timeLimit: 3500,
        timeBuffer: 1000,
      );
      move = result.move;
      break;
  }

  move ??= _randomMove(game);
  return game.toAlgebraic(move);
}

/// Easy: mostly random, but grabs an available capture some of the time,
/// so it doesn't feel completely oblivious.
bishop.Move _easyMove(bishop.Game game) {
  final rng = Random();
  final moves = game.generateLegalMoves();
  final captures = moves.where((m) => m.capture).toList();
  if (captures.isNotEmpty && rng.nextInt(100) < 40) {
    return captures[rng.nextInt(captures.length)];
  }
  return moves[rng.nextInt(moves.length)];
}

bishop.Move _randomMove(bishop.Game game) {
  final moves = game.generateLegalMoves();
  return moves[Random().nextInt(moves.length)];
}
