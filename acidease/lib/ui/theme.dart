import 'package:flutter/material.dart';

/// AcidEase brand tokens (Chapter 3, Figure 2) and text helpers.
class AE {
  static const Color cobalt = Color(0xFF2457D6);
  static const Color ink = Color(0xFF101A2C);
  static const Color red = Color(0xFFD92B25);
  static const Color orange = Color(0xFFF28A25);
  static const Color yellow = Color(0xFFF6C21B);
  static const Color green = Color(0xFF49B05A);
  static const Color strong = Color(0xFFE8572A);
  static const Color teal = Color(0xFF1FA39A);
  static const Color lightBlue = Color(0xFF8FB0FF);
  static const Color violet = Color(0xFF7C4DCC);

  /// Gray tiles, chat bubbles, empty calendar cells.
  static const Color tile = Color(0xFFF1F3F6);

  /// Calendar empty cell / track gray.
  static const Color track = Color(0xFFE7E9EE);

  /// Report page background.
  static const Color page = Color(0xFFF1F3F6);
  static const Color line = Color(0xFFE4E7EC);
  static const Color muted = Color(0xFF5B6475);
  static const Color faint = Color(0xFF8A93A3);

  /// Calm, Mild, Medium, Strong, Severe.
  static const List<Color> levels = [green, yellow, orange, strong, red];
  static const List<String> levelNames = ['Calm', 'Mild', 'Medium', 'Strong', 'Severe'];

  /// Logo indicator strip (7 colors, Chapter 3 Figure 1E).
  static const List<Color> strip = [red, orange, yellow, green, teal, cobalt, violet];

  /// Short 5-color strip used above the active tab and on screens.
  static const List<Color> strip5 = [red, orange, yellow, green, cobalt];

  /// Headings / big numbers: Bricolage Grotesque ExtraBold.
  static TextStyle display(double size, {Color color = ink, double height = 1.0, double spacing = -0.5}) => TextStyle(
    fontFamily: 'Bricolage',
    fontSize: size,
    fontWeight: FontWeight.w800,
    fontVariations: [const FontVariation('wght', 800), FontVariation('opsz', size.clamp(12, 96).toDouble())],
    color: color,
    height: height,
    letterSpacing: spacing,
  );

  /// Everything else: Figtree.
  static TextStyle body(
    double size, {
    FontWeight w = FontWeight.w500,
    Color color = ink,
    double height = 1.3,
    double spacing = 0,
  }) => TextStyle(
    fontFamily: 'Figtree',
    fontSize: size,
    fontWeight: w,
    fontVariations: [FontVariation('wght', w.value.toDouble())],
    color: color,
    height: height,
    letterSpacing: spacing,
  );
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Figtree',
    scaffoldBackgroundColor: Colors.white,
    colorScheme: ColorScheme.fromSeed(seedColor: AE.cobalt, primary: AE.cobalt, surface: Colors.white),
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: _RiseTransition(), TargetPlatform.iOS: _RiseTransition()},
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AE.ink,
      contentTextStyle: AE.body(15, color: Colors.white),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// New screens fade in while rising a little; the screen underneath dims back slightly.
class _RiseTransition extends PageTransitionsBuilder {
  const _RiseTransition();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final inCurve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final under = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.6).animate(under),
      child: ScaleTransition(
        scale: Tween<double>(begin: 1, end: 0.96).animate(under),
        child: FadeTransition(
          opacity: inCurve,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(inCurve),
            child: child,
          ),
        ),
      ),
    );
  }
}
