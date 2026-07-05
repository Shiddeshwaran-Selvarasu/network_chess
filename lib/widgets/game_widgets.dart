import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/starchart_theme.dart';

/// The design's loader: a ring of eight glowing dots that rotates
/// (2.4s/turn) while each dot pulses with a staggered delay.
class CosmicLoader extends StatefulWidget {
  const CosmicLoader({super.key, this.size = 64});

  final double size;

  @override
  State<CosmicLoader> createState() => _CosmicLoaderState();
}

class _CosmicLoaderState extends State<CosmicLoader>
    with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _spin.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    final colors = [
      sc.nebula, sc.star, sc.info, sc.success,
      sc.nebula, sc.warn, sc.info, sc.star, //
    ];
    final size = widget.size;
    final dot = size * 0.16;
    final radius = size / 2 - size * 0.11;
    return SizedBox(
      width: size,
      height: size,
      child: AnimatedBuilder(
        animation: Listenable.merge([_spin, _pulse]),
        builder: (context, _) => Transform.rotate(
          angle: _spin.value * 2 * math.pi,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < 8; i++)
                Builder(builder: (context) {
                  final angle = i / 8 * 2 * math.pi;
                  // Exact replica of the design's sc-dot keyframes:
                  // 0%/100% → scale .55, opacity .5; 50% → scale 1.15,
                  // opacity 1; ease-in-out; delay i × 0.13s of 1.1s.
                  var phase = (_pulse.value - i * (0.13 / 1.1)) % 1.0;
                  if (phase < 0) phase += 1.0;
                  final tri = phase < 0.5 ? phase * 2 : 2 - phase * 2;
                  final eased = Curves.easeInOut.transform(tri);
                  final scale = 0.55 + 0.60 * eased;
                  final color = colors[i];
                  return Positioned(
                    left: size / 2 + math.cos(angle) * radius - dot / 2,
                    top: size / 2 + math.sin(angle) * radius - dot / 2,
                    child: Opacity(
                      opacity: 0.5 + 0.5 * eased,
                      child: Transform.scale(
                        scale: scale,
                        child: Container(
                          width: dot,
                          height: dot,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: color, blurRadius: 10),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

/// Formats seconds as m:ss (design's fmtTime).
String fmtClock(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final m = s ~/ 60;
  final r = s % 60;
  return '$m:${r.toString().padLeft(2, '0')}';
}

const Map<String, String> _sanFigurines = {
  'K': '♚', 'Q': '♛', 'R': '♜', 'B': '♝', 'N': '♞', //
};

/// Replaces piece letters in a SAN string with figurine glyphs,
/// like the design's sanGlyph().
String figurineSan(String san) {
  var out = san;
  _sanFigurines.forEach((k, v) => out = out.replaceAll(k, v));
  return out;
}

/// Captured material for both sides, computed from a FEN string.
class CapturedMaterial {
  /// Glyphs of black pieces captured by white / white pieces by black.
  final List<String> byWhite;
  final List<String> byBlack;

  /// Material advantage in points, positive = white is ahead.
  final int advantage;

  const CapturedMaterial(this.byWhite, this.byBlack, this.advantage);

  static const Map<String, int> _values = {
    'q': 9, 'r': 5, 'b': 3, 'n': 3, 'p': 1, //
  };
  static const Map<String, int> _start = {
    'q': 1, 'r': 2, 'b': 2, 'n': 2, 'p': 8, //
  };
  static const Map<String, String> _glyphs = {
    'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟', //
  };

  factory CapturedMaterial.fromFen(String fen) {
    final placement = fen.split(' ').first;
    final counts = <String, int>{};
    for (final rune in placement.runes) {
      final ch = String.fromCharCode(rune);
      if (RegExp(r'[a-zA-Z]').hasMatch(ch)) {
        counts[ch] = (counts[ch] ?? 0) + 1;
      }
    }
    final byWhite = <String>[]; // missing black pieces
    final byBlack = <String>[]; // missing white pieces
    int score = 0;
    for (final t in ['q', 'r', 'b', 'n', 'p']) {
      final missingBlack = _start[t]! - (counts[t] ?? 0);
      for (var i = 0; i < missingBlack; i++) {
        byWhite.add(_glyphs[t]!);
        score += _values[t]!;
      }
      final missingWhite = _start[t]! - (counts[t.toUpperCase()] ?? 0);
      for (var i = 0; i < missingWhite; i++) {
        byBlack.add(_glyphs[t]!);
        score -= _values[t]!;
      }
    }
    return CapturedMaterial(byWhite, byBlack, score);
  }
}

/// A player row from the design: avatar tile, name + side, captured pieces,
/// and either a clock or an active-turn dot on the right.
class PlayerRow extends StatelessWidget {
  const PlayerRow({
    super.key,
    required this.avatar,
    required this.name,
    required this.sub,
    required this.captured,
    required this.advantage,
    required this.active,
    this.clockSeconds,
    this.filled = false,
    this.badge,
    this.badgeColor,
  });

  /// A single glyph (profile icon) or null-safe icon replacement.
  final Widget avatar;
  final String name;
  final String sub;
  final List<String> captured;
  final int advantage;
  final bool active;

  /// Shows a mono clock instead of the turn dot when non-null.
  final int? clockSeconds;

  /// Subtle tile background (used in the desktop side panel, per the
  /// design screenshot); rows above/below the board stay transparent.
  final bool filled;

  /// Result badge glyph shown on the avatar once the game ends
  /// ('★' winner, '#' loser, '½' draw) with its color.
  final String? badge;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    final low =
        clockSeconds != null && clockSeconds! <= 20 && clockSeconds! > 0;

    Widget right;
    if (clockSeconds != null) {
      right = AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? sc.overlay : sc.sunken,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: sc.border),
        ),
        child: Text(
          fmtClock(clockSeconds!),
          style: TextStyle(
            fontFamily: 'Space Mono',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: low ? sc.error : (active ? sc.text : sc.text2),
          ),
        ),
      );
    } else {
      right = const SizedBox.shrink();
    }

    // Minimal active-turn indicator: a small glowing dot by the name.
    final turnDot = Container(
      width: 7,
      height: 7,
      margin: const EdgeInsets.only(left: 7),
      decoration: BoxDecoration(
        color: sc.success,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: sc.success.withValues(alpha: 0.7), blurRadius: 7),
        ],
      ),
    );

    // No outline for the active player — the small glowing turn dot
    // (or the highlighted clock) is the only, minimal indicator.
    return Container(
      padding: EdgeInsets.symmetric(horizontal: filled ? 10 : 6, vertical: 8),
      decoration: BoxDecoration(
        color: filled ? sc.sunken : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: filled ? sc.border : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  color: sc.overlay,
                  border: Border.all(color: sc.border),
                ),
                child: Center(child: avatar),
              ),
              if (badge != null)
                Positioned(
                  top: -5,
                  right: -5,
                  child: Container(
                    width: 17,
                    height: 17,
                    decoration: BoxDecoration(
                      color: badgeColor ?? sc.star,
                      shape: BoxShape.circle,
                      border: Border.all(color: sc.bgBottom, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: (badgeColor ?? sc.star)
                              .withValues(alpha: 0.6),
                          blurRadius: 7,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        badge!,
                        style: TextStyle(
                          fontSize: 9.5,
                          height: 1,
                          fontWeight: FontWeight.w700,
                          color: badge == '★'
                              ? const Color(0xFF3D2E00)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Space Grotesk',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: sc.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      sub,
                      style: TextStyle(
                        fontFamily: 'DM Sans',
                        fontSize: 12,
                        color: sc.text3,
                      ),
                    ),
                    if (active) turnDot,
                  ],
                ),
                // Captured pieces: a single ellipsized line so long
                // capture lists can never overflow the row.
                SizedBox(
                  height: 16,
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          captured.join(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.2,
                            letterSpacing: -2,
                            color: sc.text3.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                      if (advantage > 0)
                        Padding(
                          padding: EdgeInsets.only(
                            left: captured.isEmpty ? 0 : 7,
                          ),
                          child: Text(
                            '+$advantage',
                            style: TextStyle(
                              fontFamily: 'Space Mono',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: sc.text3,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          right,
        ],
      ),
    );
  }
}

/// Horizontal move-history strip per the spec:
/// - piece glyphs render larger than the coordinate text
/// - consequential moves (capture / check / mate) tint the whole entry:
///   blue when the move favors the user, yellow when it hurts them
/// - check shows a glowing dot marker, mate a rounded-square marker
/// - the current move is highlighted and kept centered (clamped at ends)
class MoveStrip extends StatefulWidget {
  const MoveStrip({
    super.key,
    required this.sans,
    required this.whiteIsMine,
    this.viewPly,
    this.onSelect,
  });

  final List<String> sans;

  /// Whether the current user plays white (decides blue vs yellow tints).
  final bool whiteIsMine;

  /// The ply currently being viewed (0 = initial position,
  /// sans.length = live). Null means live.
  final int? viewPly;

  /// Called when the user taps a move or a step button.
  /// Null argument = back to the live position.
  final void Function(int? ply)? onSelect;

  @override
  State<MoveStrip> createState() => _MoveStripState();
}

class _MoveStripState extends State<MoveStrip> {
  final _controller = ScrollController();
  final _selectedKey = GlobalKey();

  int get _cur => widget.viewPly ?? widget.sans.length;

  void _select(int ply) {
    final clamped = ply.clamp(0, widget.sans.length);
    widget.onSelect?.call(clamped == widget.sans.length ? null : clamped);
  }

  void _scrollToCurrent({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final ctx = _selectedKey.currentContext;
      if (ctx != null) {
        // Spec 3.2: keep the selected move centered; clamps at the ends.
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: animate
              ? const Duration(milliseconds: 200)
              : Duration.zero,
          curve: Curves.easeOut,
        );
      } else if (widget.viewPly == null) {
        _controller.jumpTo(_controller.position.maxScrollExtent);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _scrollToCurrent(animate: false);
  }

  @override
  void didUpdateWidget(MoveStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sans.length != oldWidget.sans.length ||
        widget.viewPly != oldWidget.viewPly) {
      _scrollToCurrent(animate: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const String _glyphChars = '♚♛♜♝♞♟';

  Widget _token(BuildContext context, int i) {
    final sc = StarChart.of(context);
    final san = widget.sans[i];
    final selected = i + 1 == _cur;
    final moverIsWhite = i.isEven;
    final moverIsMine = moverIsWhite == widget.whiteIsMine;

    final isMate = san.contains('#');
    final isCheck = !isMate && san.contains('+');
    final consequential = isMate || isCheck || san.contains('x');

    // Spec 3.4: favors user → blue, hurts user → yellow; quiet → neutral;
    // the selected move overrides to white on nebula.
    final Color color = selected
        ? Colors.white
        : consequential
            ? (moverIsMine ? sc.info : sc.star)
            : sc.text2;

    final spans = <InlineSpan>[];
    if (moverIsWhite) {
      spans.add(TextSpan(
        text: '${i ~/ 2 + 1}. ',
        style: TextStyle(
          fontFamily: 'Space Mono',
          fontSize: 10.5,
          height: 1,
          color: color.withValues(alpha: 0.6),
        ),
      ));
    }
    for (final rune in figurineSan(san).runes) {
      final ch = String.fromCharCode(rune);
      final isGlyph = _glyphChars.contains(ch);
      spans.add(TextSpan(
        text: ch,
        style: TextStyle(
          fontFamily: isGlyph ? null : 'Space Mono',
          // Spec 3.3: the piece glyph is larger than the coordinate text.
          fontSize: isGlyph ? 16.5 : 12,
          fontWeight: FontWeight.w700,
          height: 1,
          color: color,
        ),
      ));
    }
    if (isCheck || isMate) {
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Container(
          width: isMate ? 7 : 6,
          height: isMate ? 7 : 6,
          margin: const EdgeInsets.only(left: 4),
          decoration: BoxDecoration(
            color: color,
            // Circle for check, rounded square for mate.
            shape: isMate ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: isMate ? BorderRadius.circular(2) : null,
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 6),
            ],
          ),
        ),
      ));
    }

    return Center(
      key: selected ? _selectedKey : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: widget.onSelect == null ? null : () => _select(i + 1),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? sc.nebula : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text.rich(
            TextSpan(children: spans),
            maxLines: 1,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    final len = widget.sans.length;
    // No step arrows — the strip itself is scrollable and tappable.
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: sc.sunken,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sc.border),
      ),
      child: widget.sans.isEmpty
          ? Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'Move history — no moves yet',
                  style: TextStyle(
                    fontFamily: 'Space Mono',
                    fontSize: 12,
                    color: sc.text3,
                  ),
                ),
              ),
            )
          : SingleChildScrollView(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < len; i++) _token(context, i),
                ],
              ),
            ),
    );
  }
}

/// The kind of game ending, mapped to the design's copy.
enum GameOverKind { checkmate, draw, resign, timeout, opponentLeft, connectionLost }

class GameOverInfo {
  final GameOverKind kind;
  final bool won;
  final String opponentName;

  const GameOverInfo({
    required this.kind,
    required this.won,
    required this.opponentName,
  });

  String get title {
    switch (kind) {
      case GameOverKind.draw:
        return 'Stalemate';
      case GameOverKind.timeout:
        return won ? 'You win on time!' : 'Out of time';
      case GameOverKind.resign:
        return won ? 'You win!' : 'You resigned';
      case GameOverKind.opponentLeft:
        return 'Opponent left';
      case GameOverKind.connectionLost:
        return 'Connection lost';
      case GameOverKind.checkmate:
        return won ? 'Checkmate — you win!' : 'Checkmate — you lose';
    }
  }

  String get subtitle {
    switch (kind) {
      case GameOverKind.draw:
        return "It's a draw — no legal moves.";
      case GameOverKind.timeout:
        return won ? "$opponentName's clock ran out." : 'Your clock ran out.';
      case GameOverKind.resign:
        return won
            ? '$opponentName resigned the game.'
            : 'Better luck next time.';
      case GameOverKind.opponentLeft:
        return '$opponentName left the game.';
      case GameOverKind.connectionLost:
        return 'The connection to your opponent was lost.';
      case GameOverKind.checkmate:
        return won ? 'A stellar victory.' : '$opponentName claimed the game.';
    }
  }

  String get glyph {
    if (won) return '★';
    if (kind == GameOverKind.draw) return '½';
    return '♚';
  }
}


/// Winner celebration: 14 ✦ stars bursting outward from the card.
class _StarBurst extends StatefulWidget {
  const _StarBurst();

  @override
  State<_StarBurst> createState() => _StarBurstState();
}

class _StarBurstState extends State<_StarBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..forward();
  final _rng = math.Random();
  late final List<_BurstStar> _stars = List.generate(14, (i) {
    final angle = i / 14 * 2 * math.pi;
    final distance = 90 + _rng.nextDouble() * 70;
    return _BurstStar(
      dx: math.cos(angle) * distance,
      dy: math.sin(angle) * distance,
      rotation: (_rng.nextDouble() * 2 - 1) * 3.8,
      size: 14 + _rng.nextDouble() * 18,
    );
  });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeOut.transform(_controller.value);
          final fade = t < 0.3 ? t / 0.3 : 1 - (t - 0.3) / 0.7;
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < _stars.length; i++)
                Transform.translate(
                  offset: Offset(_stars[i].dx * t, _stars[i].dy * t),
                  child: Transform.rotate(
                    angle: _stars[i].rotation * t,
                    child: Text(
                      '✦',
                      style: TextStyle(
                        fontSize: _stars[i].size,
                        height: 1,
                        color: (i.isEven ? sc.star : sc.nebula)
                            .withValues(alpha: fade.clamp(0.0, 1.0)),
                        shadows: [
                          Shadow(
                            color: i.isEven ? sc.star : sc.nebula,
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BurstStar {
  const _BurstStar({
    required this.dx,
    required this.dy,
    required this.rotation,
    required this.size,
  });

  final double dx;
  final double dy;
  final double rotation;
  final double size;
}

/// The design's game-over overlay: blurred dimmed backdrop, pop-in card
/// with result glyph, ✕ close, Play again / Review board / Leave, and a
/// star burst when the player won.
Future<void> showGameOverOverlay(
  BuildContext context, {
  required GameOverInfo info,
  VoidCallback? onPlayAgain,
  required VoidCallback onLeave,
}) {
  final sc = StarChart.of(context);
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Game over',
    barrierColor:
        sc.dark ? const Color(0xB8080618) : const Color(0x525A4A96),
    transitionDuration: const Duration(milliseconds: 360),
    transitionBuilder: (dialogContext, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 4 * animation.value,
          sigmaY: 4 * animation.value,
        ),
        child: FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.86, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
    pageBuilder: (dialogContext, _, _) => _GameOverCard(
      info: info,
      onPlayAgain: onPlayAgain,
      onLeave: onLeave,
    ),
  );
}

class _GameOverCard extends StatelessWidget {
  const _GameOverCard({
    required this.info,
    required this.onPlayAgain,
    required this.onLeave,
  });

  final GameOverInfo info;
  final VoidCallback? onPlayAgain;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    final tint = info.won
        ? sc.star
        : (info.kind == GameOverKind.draw ? sc.info : sc.error);
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (info.won) const _StarBurst(),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: info.won ? sc.star : sc.border,
                      ),
                      boxShadow: info.won ? sc.glowStar : sc.shadow,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(19),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(26, 26, 26, 24),
                          // Translucent surface over the blurred board,
                          // like the design (surface at ~55% opacity).
                          color: sc.dark
                              ? const Color(0xB326234A)
                              : const Color(0xCCFFFFFF),
                          child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          info.glyph,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 44,
                            height: 1,
                            color: tint,
                            shadows: [
                              Shadow(
                                color: tint.withValues(alpha: 0.65),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          info.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Space Grotesk',
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            height: 1.2,
                            color: sc.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          info.subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'DM Sans',
                            fontSize: 14,
                            color: sc.text3,
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (onPlayAgain != null) ...[
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                              onPlayAgain!();
                            },
                            icon: const Text('✦'),
                            label: const Text('Play again'),
                          ),
                          const SizedBox(height: 10),
                        ],
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Review board'),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            onLeave();
                          },
                          child: const Text('Leave'),
                        ),
                      ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Material(
                      color: sc.sunken,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.pop(context),
                        child: SizedBox(
                          width: 30,
                          height: 30,
                          child:
                              Icon(Icons.close, size: 15, color: sc.text2),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Leave/discard confirmation styled like the rest of the StarChart
/// popups (translucent blurred card, pop-in, red confirm pill).
Future<void> showLeaveConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Leave',
  required VoidCallback onConfirm,
}) {
  final sc = StarChart.of(context);
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor:
        sc.dark ? const Color(0xB8080618) : const Color(0x525A4A96),
    transitionDuration: const Duration(milliseconds: 320),
    transitionBuilder: (dialogContext, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 4 * animation.value,
          sigmaY: 4 * animation.value,
        ),
        child: FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.88, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
    pageBuilder: (dialogContext, _, _) => SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: sc.border),
                  boxShadow: sc.shadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                      color: sc.dark
                          ? const Color(0xB326234A)
                          : const Color(0xCCFFFFFF),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 38,
                            color: sc.error,
                            shadows: [
                              Shadow(
                                color: sc.error.withValues(alpha: 0.6),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Space Grotesk',
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: sc.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            message,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'DM Sans',
                              fontSize: 14,
                              height: 1.45,
                              color: sc.text3,
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: sc.error,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(46),
                            ),
                            onPressed: () {
                              Navigator.pop(dialogContext);
                              onConfirm();
                            },
                            child: Text(confirmLabel),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('Cancel'),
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
    ),
  );
}

/// Sequential three-dot "thinking/waiting" pulse.
class ThreeDots extends StatefulWidget {
  const ThreeDots({super.key, this.size = 6, this.color});

  final double size;
  final Color? color;

  @override
  State<ThreeDots> createState() => _ThreeDotsState();
}

class _ThreeDotsState extends State<ThreeDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    final color = widget.color ?? sc.nebula;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Builder(builder: (context) {
              var phase = (_controller.value - i * 0.18) % 1.0;
              if (phase < 0) phase += 1.0;
              final tri = phase < 0.5 ? phase * 2 : 2 - phase * 2;
              final wave = Curves.easeInOut.transform(tri);
              return Container(
                width: widget.size,
                height: widget.size,
                margin: EdgeInsets.symmetric(horizontal: widget.size * 0.28),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.35 + 0.65 * wave),
                  shape: BoxShape.circle,
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// A standalone clock chip: side-color dot + mono time, kept separate
/// from the player rows.
class ClockChip extends StatelessWidget {
  const ClockChip({
    super.key,
    required this.seconds,
    required this.active,
    required this.isWhite,
    this.paused = false,
  });

  final int seconds;
  final bool active;
  final bool isWhite;

  /// Both clocks freeze while a takeback request is being answered.
  final bool paused;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    final low = seconds <= 20 && seconds > 0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: active ? sc.overlay : sc.sunken,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: active ? sc.nebula : sc.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: isWhite
                  ? const Color(0xFFFBF3D6)
                  : const Color(0xFF241E48),
              shape: BoxShape.circle,
              border: Border.all(color: sc.border),
            ),
          ),
          const SizedBox(width: 10),
          if (paused) ...[
            Icon(Icons.pause_rounded, size: 14, color: sc.text3),
            const SizedBox(width: 3),
          ],
          Text(
            fmtClock(seconds),
            style: TextStyle(
              fontFamily: 'Space Mono',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: paused
                  ? sc.text3
                  : low
                      ? sc.error
                      : (active ? sc.text : sc.text2),
            ),
          ),
        ],
      ),
    );
  }
}

/// Incoming takeback request: Accept / Decline, styled like the other
/// StarChart popups. Dismissing the barrier declines.
Future<void> showTakebackRequest(
  BuildContext context, {
  required String opponentName,
  required VoidCallback onAccept,
  required VoidCallback onDecline,
}) {
  final sc = StarChart.of(context);
  var answered = false;
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Takeback request',
    barrierColor:
        sc.dark ? const Color(0xB8080618) : const Color(0x525A4A96),
    transitionDuration: const Duration(milliseconds: 320),
    transitionBuilder: (dialogContext, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 4 * animation.value,
          sigmaY: 4 * animation.value,
        ),
        child: FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 0.88, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
    pageBuilder: (dialogContext, _, _) => SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: sc.border),
                  boxShadow: sc.shadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                      color: sc.dark
                          ? const Color(0xB326234A)
                          : const Color(0xCCFFFFFF),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Icon(
                            Icons.replay_rounded,
                            size: 38,
                            color: sc.nebula,
                            shadows: [
                              Shadow(
                                color: sc.nebula.withValues(alpha: 0.6),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Takeback request',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Space Grotesk',
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: sc.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$opponentName wants to take back their '
                            'last move.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'DM Sans',
                              fontSize: 14,
                              height: 1.45,
                              color: sc.text3,
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: sc.nebula,
                              foregroundColor: sc.dark
                                  ? const Color(0xFF17143A)
                                  : Colors.white,
                              minimumSize: const Size.fromHeight(46),
                            ),
                            onPressed: () {
                              answered = true;
                              Navigator.pop(dialogContext);
                              onAccept();
                            },
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Accept'),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: () {
                              answered = true;
                              Navigator.pop(dialogContext);
                              onDecline();
                            },
                            child: const Text('Decline'),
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
    ),
  ).then((_) {
    // Barrier dismissed without choosing → decline.
    if (!answered) onDecline();
  });
}

/// A lightweight, non-blocking top toast — used for transient confirmations
/// (e.g. takeback accepted/declined) instead of a Material SnackBar. It floats
/// in from the top, styled like the other StarChart surfaces, and auto-
/// dismisses. Multiple toasts stack by simply replacing the newest.
void showStarToast(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final sc = StarChart.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _StarToast(
      message: message,
      sc: sc,
      onGone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _StarToast extends StatefulWidget {
  const _StarToast({
    required this.message,
    required this.sc,
    required this.onGone,
  });

  final String message;
  final StarChart sc;
  final VoidCallback onGone;

  @override
  State<_StarToast> createState() => _StarToastState();
}

class _StarToastState extends State<_StarToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _hideTimer = Timer(const Duration(milliseconds: 2200), _dismiss);
  }

  Future<void> _dismiss() async {
    if (!mounted) return;
    await _c.reverse();
    widget.onGone();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sc = widget.sc;
    final curved = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _c,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.35),
              end: Offset.zero,
            ).animate(curved),
            child: Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                decoration: BoxDecoration(
                  color: sc.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: sc.border),
                  boxShadow: sc.shadow,
                ),
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: sc.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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
