import 'package:flutter/material.dart';

import 'perch_motion.dart';

abstract final class PerchColors {
  static const canvas = Color(0xFF0E1117);
  static const panel = Color(0xFF12151C);
  static const surface = Color(0xFF161A22);
  static const card = Color(0xFF1C212D);
  static const cardHigh = Color(0xFF242B3A);
  static const pressed = Color(0xFF2E3648);
  static const border = Color(0x14FFFFFF);
  static const borderStrong = Color(0x1FFFFFFF);
  static const hairline = Color(0x0AFFFFFF);
  static const text = Color(0xFFF1F4F9);
  static const textBody = Color(0xFFCBD3DE);
  static const textMuted = Color(0xFF8F9BA8);
  static const textFaint = Color(0xFF5E6878);
  static const primary = Color(0xFF4B70E2);
  static const primaryBright = Color(0xFF5B7FED);
  static const primaryDeep = Color(0xFF3E63DB);
  static const indigo = Color(0xFF6366F1);
  static const primarySoft = Color(0xFF8FA8FF);
  static const signal = Color(0xFF38BDF8);
  static const online = Color(0xFF34D399);
  static const warning = Color(0xFFFBBF24);
  static const danger = Color(0xFFF43F5E);
  static const dangerSoft = Color(0xFFFDA4AF);
  static const power = Color(0xFFE53E3E);
  static const powerDeep = Color(0xFFC53030);
  static const netflix = Color(0xFFE50914);
  static const youtube = Color(0xFFFF0000);
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2F6BF0), indigo],
  );
}

abstract final class PerchFonts {
  static const display = 'Manrope';
  static const body = 'Hanken Grotesk';
  static const mono = 'JetBrains Mono';
}

abstract final class PerchStyle {
  static const radiusControl = 12.0;
  static const radiusCard = 18.0;
  static const radiusPod = 24.0;
  static const eyebrow = TextStyle(
    fontFamily: PerchFonts.body,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.4,
    color: PerchColors.textMuted,
  );
  static const mono = TextStyle(
    fontFamily: PerchFonts.mono,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: PerchColors.textMuted,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static BoxDecoration card({
    Color color = PerchColors.card,
    double radius = radiusCard,
    Color border = PerchColors.border,
  }) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
  );
  static const tactileShadow = [
    BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 4)),
  ];
}

abstract final class PerchTheme {
  static const _pageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: PerchPageTransitionsBuilder(),
      TargetPlatform.fuchsia: PerchPageTransitionsBuilder(),
      TargetPlatform.linux: PerchPageTransitionsBuilder(),
      TargetPlatform.macOS: PerchPageTransitionsBuilder(),
      TargetPlatform.windows: PerchPageTransitionsBuilder(),
      TargetPlatform.iOS: PerchPageTransitionsBuilder(),
    },
  );
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: PerchColors.primary,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF1E2A4D),
      onPrimaryContainer: PerchColors.primarySoft,
      secondary: PerchColors.signal,
      onSecondary: Color(0xFF00354A),
      tertiary: Color(0xFFF9A8D4),
      error: PerchColors.danger,
      onError: Colors.white,
      errorContainer: Color(0xFF3A1620),
      onErrorContainer: PerchColors.dangerSoft,
      surface: PerchColors.canvas,
      onSurface: PerchColors.text,
      onSurfaceVariant: PerchColors.textMuted,
      surfaceContainerLowest: PerchColors.canvas,
      surfaceContainerLow: PerchColors.surface,
      surfaceContainer: PerchColors.card,
      surfaceContainerHigh: PerchColors.cardHigh,
      surfaceContainerHighest: PerchColors.pressed,
      outline: Color(0xFF3A4252),
      outlineVariant: Color(0xFF262C38),
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: PerchFonts.body,
      scaffoldBackgroundColor: PerchColors.canvas,
      pageTransitionsTheme: _pageTransitions,
      splashFactory: InkSparkle.splashFactory,
    );
    final text = base.textTheme;
    TextStyle? display(TextStyle? s, double size, FontWeight weight) =>
        s?.copyWith(
          fontFamily: PerchFonts.display,
          fontSize: size,
          fontWeight: weight,
          letterSpacing: -0.3,
          color: PerchColors.text,
        );
    return base.copyWith(
      textTheme: text.copyWith(
        headlineLarge: display(text.headlineLarge, 30, FontWeight.w800),
        headlineMedium: display(text.headlineMedium, 26, FontWeight.w800),
        headlineSmall: display(text.headlineSmall, 22, FontWeight.w700),
        titleLarge: display(text.titleLarge, 19, FontWeight.w700),
        titleMedium: display(text.titleMedium, 16, FontWeight.w700),
        titleSmall: text.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: PerchColors.text,
        ),
        bodyLarge: text.bodyLarge?.copyWith(color: PerchColors.textBody),
        bodyMedium: text.bodyMedium?.copyWith(
          color: PerchColors.textBody,
          height: 1.45,
        ),
        bodySmall: text.bodySmall?.copyWith(
          color: PerchColors.textMuted,
          height: 1.4,
        ),
        labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        labelMedium: text.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: PerchColors.canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: PerchFonts.display,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: PerchColors.text,
        ),
        iconTheme: IconThemeData(color: PerchColors.textBody),
      ),
    );
  }
}
