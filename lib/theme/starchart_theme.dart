import 'package:flutter/material.dart';

/// StarChart design system tokens, taken directly from the
/// "Network Chess — StarChart" design file.
///
/// Space-themed: deep-space backgrounds, nebula purple for interactive
/// elements, star yellow reserved for primary CTAs, pill-shaped buttons,
/// soft glows instead of hard elevation.
@immutable
class StarChart extends ThemeExtension<StarChart> {
  const StarChart({
    required this.dark,
    required this.bgTop,
    required this.bgBottom,
    required this.surface,
    required this.sunken,
    required this.overlay,
    required this.border,
    required this.text,
    required this.text2,
    required this.text3,
    required this.nebula,
    required this.star,
    required this.starText,
    required this.success,
    required this.warn,
    required this.error,
    required this.info,
  });

  final bool dark;
  final Color bgTop;
  final Color bgBottom;
  final Color surface;
  final Color sunken;
  final Color overlay;
  final Color border;
  final Color text;
  final Color text2;
  final Color text3;
  final Color nebula;
  final Color star;
  final Color starText;
  final Color success;
  final Color warn;
  final Color error;
  final Color info;

  /// Dark ("deep space") — the design's default mode.
  static const StarChart darkTokens = StarChart(
    dark: true,
    bgTop: Color(0xFF12102A),
    bgBottom: Color(0xFF0B0A1C),
    surface: Color(0xE026234A), // rgba(38,35,74,.88) — opaque enough for cards
    sunken: Color(0xB0090818),
    overlay: Color(0x248B78E0),
    border: Color(0x299484DC),
    text: Color(0xFFF0EEFA),
    text2: Color(0xFFB0AAD0),
    text3: Color(0xFF7C769C),
    nebula: Color(0xFF9C86F0),
    star: Color(0xFFF5C518),
    starText: Color(0xFF241B00),
    success: Color(0xFF4ADE80),
    warn: Color(0xFFFBBF24),
    error: Color(0xFFF87171),
    info: Color(0xFF60A5FA),
  );

  /// Light ("daylight") variant from the design's theme toggle.
  static const StarChart lightTokens = StarChart(
    dark: false,
    bgTop: Color(0xFFF7F5FF),
    bgBottom: Color(0xFFEFEBFB),
    surface: Color(0xF2FFFFFF),
    sunken: Color(0x0F7C5CD6),
    overlay: Color(0x1A7C5CD6),
    border: Color(0x297C5CD6),
    text: Color(0xFF1B1738),
    text2: Color(0xFF544D7A),
    text3: Color(0xFF8B84AC),
    nebula: Color(0xFF6D4BE0),
    star: Color(0xFFF5C518),
    starText: Color(0xFF3D2E00),
    success: Color(0xFF16A34A),
    warn: Color(0xFFD97706),
    error: Color(0xFFEF4444),
    info: Color(0xFF2563EB),
  );

  /// Nebula glow — for interactive/focused surfaces.
  List<BoxShadow> get glowNebula => [
        BoxShadow(
          color: nebula.withValues(alpha: dark ? 0.5 : 0.4),
          blurRadius: 24,
          spreadRadius: -6,
          offset: const Offset(0, 8),
        ),
      ];

  /// Star glow — for primary CTAs and achievements.
  List<BoxShadow> get glowStar => [
        BoxShadow(
          color: star.withValues(alpha: dark ? 0.45 : 0.5),
          blurRadius: 22,
          spreadRadius: -6,
          offset: const Offset(0, 8),
        ),
      ];

  /// Regular card drop shadow.
  List<BoxShadow> get shadow => [
        BoxShadow(
          color: dark
              ? Colors.black.withValues(alpha: 0.72)
              : const Color(0xFF32226E).withValues(alpha: 0.3),
          blurRadius: dark ? 50 : 40,
          spreadRadius: -24,
          offset: Offset(0, dark ? 24 : 14),
        ),
      ];

  @override
  StarChart copyWith({bool? dark}) => this;

  @override
  StarChart lerp(ThemeExtension<StarChart>? other, double t) =>
      t < 0.5 ? this : (other as StarChart? ?? this);

  static StarChart of(BuildContext context) =>
      Theme.of(context).extension<StarChart>()!;
}

/// Builds the app [ThemeData] for one StarChart mode.
ThemeData starChartTheme(StarChart sc) {
  final brightness = sc.dark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: sc.star,
    onPrimary: sc.starText,
    secondary: sc.nebula,
    onSecondary: sc.dark ? const Color(0xFF17143A) : Colors.white,
    secondaryContainer: sc.nebula.withValues(alpha: sc.dark ? 0.22 : 0.14),
    onSecondaryContainer: sc.dark ? sc.text : sc.nebula,
    primaryContainer: sc.nebula.withValues(alpha: sc.dark ? 0.22 : 0.14),
    onPrimaryContainer: sc.text,
    error: sc.error,
    onError: sc.dark ? const Color(0xFF17143A) : Colors.white,
    surface: sc.bgBottom,
    onSurface: sc.text,
    onSurfaceVariant: sc.text2,
    outline: sc.border,
    outlineVariant: sc.border,
    surfaceContainerHighest: sc.surface,
    surfaceContainerHigh: sc.surface,
    surfaceContainer: sc.surface,
  );

  const pill = StadiumBorder();
  final bodyColor = sc.text;

  TextStyle heading(double size, FontWeight w) => TextStyle(
        fontFamily: 'Space Grotesk',
        fontSize: size,
        fontWeight: w,
        color: bodyColor,
        letterSpacing: -0.3,
      );
  TextStyle body(double size, FontWeight w, {Color? color}) => TextStyle(
        fontFamily: 'DM Sans',
        fontSize: size,
        fontWeight: w,
        color: color ?? bodyColor,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: sc.bgBottom,
    fontFamily: 'DM Sans',
    extensions: [sc],
    textTheme: TextTheme(
      displaySmall: heading(36, FontWeight.w700),
      headlineMedium: heading(28, FontWeight.w700),
      headlineSmall: heading(22, FontWeight.w600),
      titleLarge: heading(22, FontWeight.w600),
      titleMedium: heading(18, FontWeight.w600),
      titleSmall: heading(15, FontWeight.w600),
      bodyLarge: body(16, FontWeight.w400),
      bodyMedium: body(15, FontWeight.w400, color: sc.text2),
      bodySmall: body(13, FontWeight.w400, color: sc.text3),
      labelLarge: body(14, FontWeight.w600, color: sc.text2),
      labelMedium: body(12, FontWeight.w500, color: sc.text3),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      foregroundColor: sc.text,
      titleTextStyle: heading(18, FontWeight.w600),
      iconTheme: IconThemeData(color: sc.text2),
    ),
    cardTheme: CardThemeData(
      color: sc.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sc.border),
      ),
      margin: EdgeInsets.zero,
    ),
    // Primary CTA: star yellow pill.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: sc.star,
        foregroundColor: sc.starText,
        shape: pill,
        textStyle: body(16, FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
    // Secondary: nebula-tinted pill.
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: sc.nebula.withValues(alpha: sc.dark ? 0.2 : 0.12),
        foregroundColor: sc.dark ? sc.text : sc.nebula,
        elevation: 0,
        shape: pill,
        textStyle: body(16, FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: sc.nebula,
        side: BorderSide(color: sc.nebula, width: 2),
        shape: pill,
        textStyle: body(15, FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: sc.text2,
        shape: pill,
        textStyle: body(15, FontWeight.w600),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStateProperty.all(pill),
        side: WidgetStateProperty.all(BorderSide(color: sc.border)),
        textStyle: WidgetStateProperty.all(body(14, FontWeight.w600)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? sc.nebula
              : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? (sc.dark ? const Color(0xFF17143A) : Colors.white)
              : sc.text2,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.transparent,
      selectedColor: sc.nebula,
      side: BorderSide(color: sc.border),
      shape: const StadiumBorder(),
      labelStyle: body(13, FontWeight.w600, color: sc.text2),
      secondaryLabelStyle: body(13, FontWeight.w600),
      checkmarkColor: sc.dark ? const Color(0xFF17143A) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: sc.sunken,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: sc.border, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: sc.border, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: sc.nebula, width: 2),
      ),
      hintStyle: body(15, FontWeight.w400, color: sc.text3),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: sc.dark ? const Color(0xFF211D50) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: sc.border),
      ),
      titleTextStyle: heading(20, FontWeight.w600),
      contentTextStyle: body(15, FontWeight.w400, color: sc.text2),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: sc.text2,
      textColor: sc.text,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: sc.nebula,
      linearTrackColor: sc.overlay,
    ),
    dividerTheme: DividerThemeData(color: sc.border),
    iconTheme: IconThemeData(color: sc.text2),
  );
}

/// Deep-space gradient backdrop behind every screen.
/// Wrap a Scaffold body in this to get the design's background.
class StarBackdrop extends StatelessWidget {
  const StarBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sc.bgTop, sc.bgBottom],
        ),
      ),
      child: child,
    );
  }
}

/// The glowing knight avatar tile used on the home screen and lists.
class NebulaAvatar extends StatelessWidget {
  const NebulaAvatar({
    super.key,
    this.glyph = '♞',
    this.size = 64,
  });

  final String glyph;
  final double size;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF9C86F0), Color(0xFF6D4BE0)],
        ),
        boxShadow: sc.glowNebula,
      ),
      child: Center(
        child: Text(
          glyph,
          style: TextStyle(
            fontSize: size * 0.5,
            color: sc.star,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Space Mono uppercase section label, per the StarChart design.
class MonoLabel extends StatelessWidget {
  const MonoLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Space Mono',
        fontSize: 11,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w400,
        color: sc.text3,
      ),
    );
  }
}

/// Status pill ("Your turn", "Thinking…") with a pulsing colored dot.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.color,
    this.busy = false,
  });

  final String label;
  final Color? color;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final sc = StarChart.of(context);
    final dot = color ?? sc.success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: sc.sunken,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: sc.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2, color: dot),
            )
          else
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: dot,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: dot.withValues(alpha: 0.6),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'DM Sans',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: sc.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
