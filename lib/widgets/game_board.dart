import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:square_bishop/square_bishop.dart';
import 'package:squares/squares.dart';

/// StarChart board themes, from the design file.
const BoardTheme _nebula = BoardTheme(
  lightSquare: Color(0xFFC9BFF7),
  darkSquare: Color(0xFF6E5FC6),
  check: Color(0xCCF87171),
  checkmate: Color(0xCCFBBF24),
  previous: Color(0x669C86F0),
  selected: Color(0x80F5C518),
  premove: Color(0x6660A5FA),
);

const BoardTheme _cosmic = BoardTheme(
  lightSquare: Color(0xFF93A6EC),
  darkSquare: Color(0xFF2F3A7C),
  check: Color(0xCCF87171),
  checkmate: Color(0xCCFBBF24),
  previous: Color(0x66A78BFA),
  selected: Color(0x80F5C518),
  premove: Color(0x6660A5FA),
);

const BoardTheme _starlight = BoardTheme(
  lightSquare: Color(0xFFF1E1A4),
  darkSquare: Color(0xFF7C6A2C),
  check: Color(0xCCF87171),
  checkmate: Color(0xCCFB923C),
  previous: Color(0x669C86F0),
  selected: Color(0x806D4BE0),
  premove: Color(0x6660A5FA),
);

const BoardTheme _aurora = BoardTheme(
  lightSquare: Color(0xFF9EE7CB),
  darkSquare: Color(0xFF2E6E58),
  check: Color(0xCCF87171),
  checkmate: Color(0xCCFBBF24),
  previous: Color(0x669C86F0),
  selected: Color(0x80F5C518),
  premove: Color(0x6660A5FA),
);

/// The board themes offered in Settings.
const List<BoardTheme> kBoardThemes = [_nebula, _cosmic, _starlight, _aurora];

const List<String> kBoardThemeNames = [
  'Nebula',
  'Cosmic',
  'Starlight',
  'Aurora',
];

// ---------------------------------------------------------------------------
// Piece sets (from the design's pieceView): unicode glyph sets with the
// design's ivory/indigo piece colors, plus the classic Merida image set.
// ---------------------------------------------------------------------------

const Map<String, String> _solidGlyphs = {
  'K': '♚', 'Q': '♛', 'R': '♜', 'B': '♝', 'N': '♞', 'P': '♟', //
};
const Map<String, String> _lineGlyphs = {
  'K': '♔', 'Q': '♕', 'R': '♖', 'B': '♗', 'N': '♘', 'P': '♙', //
};

PieceSet _glyphPieceSet({
  required Map<String, String> whiteGlyphs,
  required Map<String, String> blackGlyphs,
  required Color whiteColor,
  required Color blackColor,
  double stroke = 3,
}) {
  // Inverse-color outlines instead of shadows: white pieces get a dark
  // stroke, black pieces a light one, so both read on any square.
  final whiteOutline = Colors.black.withValues(alpha: 0.55);
  final blackOutline = Colors.white.withValues(alpha: 0.55);

  // Material(transparency) keeps drag feedback clean (without it, the
  // dragged glyph renders with the debug yellow-underline text style).
  Widget builder(String glyph, Color color, Color outline) => Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: FittedBox(
            fit: BoxFit.contain,
            child: Stack(
              children: [
                Text(
                  glyph,
                  style: TextStyle(
                    fontSize: 100,
                    height: 1,
                    decoration: TextDecoration.none,
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = stroke
                      ..strokeJoin = StrokeJoin.round
                      ..color = outline,
                  ),
                ),
                Text(
                  glyph,
                  style: TextStyle(
                    fontSize: 100,
                    height: 1,
                    decoration: TextDecoration.none,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  final pieces = <String, WidgetBuilder>{};
  for (final entry in whiteGlyphs.entries) {
    pieces[entry.key.toUpperCase()] =
        (context) => builder(entry.value, whiteColor, whiteOutline);
  }
  for (final entry in blackGlyphs.entries) {
    pieces[entry.key.toLowerCase()] =
        (context) => builder(blackGlyphs[entry.key]!, blackColor, blackOutline);
  }
  return PieceSet(pieces: pieces);
}

const List<String> kPieceSetNames = ['Classic', 'Outline', 'Neo', 'Merida'];

PieceSet pieceSetAt(int index) {
  switch (index) {
    case 1: // Outline: white uses line glyphs.
      return _glyphPieceSet(
        whiteGlyphs: _lineGlyphs,
        blackGlyphs: _solidGlyphs,
        whiteColor: const Color(0xFFFBF3D6),
        blackColor: const Color(0xFF20204A),
      );
    case 2: // Neo: warmer ivory, deeper indigo, bolder outline.
      return _glyphPieceSet(
        whiteGlyphs: _solidGlyphs,
        blackGlyphs: _solidGlyphs,
        whiteColor: const Color(0xFFF6EFD8),
        blackColor: const Color(0xFF2A2450),
        stroke: 4.5,
      );
    case 3: // Merida image set from the squares package.
      return PieceSet.merida();
    case 0: // Classic.
    default:
      return _glyphPieceSet(
        whiteGlyphs: _solidGlyphs,
        blackGlyphs: _solidGlyphs,
        whiteColor: const Color(0xFFFBF3D6),
        blackColor: const Color(0xFF241E48),
      );
  }
}

/// A small two-tone swatch previewing a board theme.
class BoardThemeSwatch extends StatelessWidget {
  const BoardThemeSwatch({super.key, required this.themeIndex, this.size = 18});

  final int themeIndex;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = kBoardThemes[themeIndex];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: LinearGradient(
          colors: [theme.lightSquare, theme.lightSquare, theme.darkSquare, theme.darkSquare],
          stops: const [0.0, 0.5, 0.5, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
    );
  }
}

/// A result badge pinned to a king's square ('★' gold / '#' red / '½').
class KingBadge {
  const KingBadge(this.glyph, this.color);

  final String glyph;
  final Color color;
}

/// The chess board, sized adaptively: it always fits inside the space it is
/// given (portrait phones, landscape desktop windows, split panes) while
/// staying square and centered.
class GameBoard extends StatelessWidget {
  const GameBoard({
    super.key,
    required this.state,
    required this.themeIndex,
    required this.onMove,
    this.pieceSetIndex = 0,
    this.flipped = false,
    this.interactive = true,
    this.whiteKingBadge,
    this.blackKingBadge,
  });

  final SquaresState state;
  final int themeIndex;
  final int pieceSetIndex;
  final void Function(Move move) onMove;
  final bool flipped;

  /// False while previewing a historical position: the board renders
  /// read-only (no move markers, no dragging).
  final bool interactive;

  /// Result badges rendered on each king's square once the game ends
  /// (design: gold ★ on the winner's king, red # on the loser's).
  final KingBadge? whiteKingBadge;
  final KingBadge? blackKingBadge;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 480.0;
        final maxH = constraints.maxHeight.isFinite ? constraints.maxHeight : 480.0;
        final side = math.max(160.0, math.min(math.min(maxW, maxH), 720.0));
        return Center(
          child: SizedBox(
            width: side,
            height: side,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6D4BE0).withValues(alpha: 0.45),
                    blurRadius: 32,
                    spreadRadius: -8,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BoardController(
                  state: flipped ? state.board.flipped() : state.board,
                  playState:
                      interactive ? state.state : PlayState.observing,
                  pieceSet: pieceSetAt(pieceSetIndex),
                  theme: kBoardThemes[themeIndex],
                  moves: interactive ? state.moves : const [],
                  onMove: onMove,
                  onPremove: onMove,
                  markerTheme: MarkerTheme(
                    empty: MarkerTheme.dot,
                    piece: MarkerTheme.corners(),
                  ),
                  promotionBehaviour: PromotionBehaviour.autoPremove,
                  // Dragged piece: one square big, centered on the cursor
                  // (squares translates by -size/2 from the pointer anchor
                  // when the offset is zero). Needs a full restart to
                  // take effect, not just hot reload.
                  dragFeedbackSize: 1.0,
                  dragFeedbackOffset: Offset.zero,
                  animatePieces: true,
                  animationDuration: const Duration(milliseconds: 250),
                  animationCurve: Curves.easeInOut,
                ),
              ),
                  ..._kingBadges(side),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Positions the result badges on the kings' squares, respecting the
  /// board orientation (and manual flip).
  List<Widget> _kingBadges(double side) {
    if (whiteKingBadge == null && blackKingBadge == null) return const [];
    final displayBoard = flipped ? state.board.flipped() : state.board;
    final blackAtBottom = displayBoard.orientation == Squares.black;
    final sq = side / 8;
    final badgeSize = (sq * 0.36).clamp(14.0, 22.0);

    Widget? badgeFor(String symbol, KingBadge? badge) {
      if (badge == null) return null;
      final index = displayBoard.board.indexOf(symbol);
      if (index < 0) return null;
      final visual = blackAtBottom ? 63 - index : index;
      final col = visual % 8;
      final row = visual ~/ 8;
      return Positioned(
        left: col * sq + sq - badgeSize * 0.72,
        top: row * sq - badgeSize * 0.28,
        child: Container(
          width: badgeSize,
          height: badgeSize,
          decoration: BoxDecoration(
            color: badge.color,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF12102A), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: badge.color.withValues(alpha: 0.6),
                blurRadius: 8,
              ),
            ],
          ),
          child: Center(
            child: Text(
              badge.glyph,
              style: TextStyle(
                fontSize: badgeSize * 0.58,
                height: 1,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.none,
                color: badge.glyph == '★'
                    ? const Color(0xFF3D2E00)
                    : Colors.white,
              ),
            ),
          ),
        ),
      );
    }

    return [
      badgeFor('K', whiteKingBadge),
      badgeFor('k', blackKingBadge),
    ].whereType<Widget>().toList();
  }
}
