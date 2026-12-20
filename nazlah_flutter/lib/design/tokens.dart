import 'package:flutter/material.dart';

/// Dalil — "metro poster" identity.
/// One interface: dark night base with paper (off-white, never pure white)
/// sections for the information you read on the move. Official RCRC line
/// colours are graphic material (bands, rails, badges) — never icon tints.
/// Orange is reserved for the single primary action on a screen.
abstract final class DColors {
  // Night base
  static const night = Color(0xFF0E0E0E);
  static const surface = Color(0xFF181818);
  static const surfaceHigh = Color(0xFF222222);
  static const hairline = Color(0xFF2C2C2C);

  // Text on night
  static const text = Color(0xFFF2EEE6);
  static const textMuted = Color(0xFFA39D93); // 7.4:1 on night
  static const textFaint = Color(0xFF6E6A63); // decorative only

  // Paper sections (light, not white)
  static const paper = Color(0xFFEDE8DF);
  static const paperHigh = Color(0xFFE2DCD1);
  static const paperInk = Color(0xFF111111);
  static const paperMuted = Color(0xFF57514A); // 6.9:1 on paper
  static const paperRule = Color(0xFFCFC8BC);

  // The one action colour (logo orange). Ink text on it: 6.4:1.
  static const action = Color(0xFFFF591F);
  static const onAction = Color(0xFF111111);

  // Destructive swipe background (system-like red, AA with cream text).
  static const danger = Color(0xFF8E1F14);
}

/// Official Riyadh Metro line colours (RCRC).
enum LineColor {
  blue(1, Color(0xFF00ADE5), 'الأزرق', 'Blue'),
  red(2, Color(0xFFF0493A), 'الأحمر', 'Red'),
  orange(3, Color(0xFFF68D39), 'البرتقالي', 'Orange'),
  yellow(4, Color(0xFFFFD105), 'الأصفر', 'Yellow'),
  green(5, Color(0xFF43B649), 'الأخضر', 'Green'),
  purple(6, Color(0xFF984C9D), 'البنفسجي', 'Purple');

  const LineColor(this.number, this.color, this.nameAr, this.nameEn);
  final int number;
  final Color color;
  final String nameAr;
  final String nameEn;

  String name(bool ar) => ar ? nameAr : nameEn;

  /// Text colour that reads on the line colour itself.
  Color get on => switch (this) {
        LineColor.yellow || LineColor.orange || LineColor.blue || LineColor.green => DColors.paperInk,
        _ => DColors.text,
      };

  static LineColor fromId(String id) => switch (id) {
        'red' => LineColor.red,
        'orange' => LineColor.orange,
        'yellow' => LineColor.yellow,
        'green' => LineColor.green,
        'purple' => LineColor.purple,
        _ => LineColor.blue,
      };
}

abstract final class DSpace {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

abstract final class DSize {
  static const touch = 48.0; // Android minimum, ≥ Apple 44
  static const chip = 40.0;
  static const field = 56.0;
  static const button = 56.0;
  static const row = 76.0;
  static const thumb = 52.0;
  static const hero = 260.0;
  static const band = 14.0; // poster line band thickness
}

abstract final class DRadius {
  static const sm = 10.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const pill = 999.0;
}

abstract final class DType {
  static const family = 'IBMPlexSansArabic';

  static const poster = TextStyle(fontFamily: family, fontSize: 44, height: 1.05, fontWeight: FontWeight.w700, letterSpacing: -0.6);
  static const display = TextStyle(fontFamily: family, fontSize: 32, height: 1.15, fontWeight: FontWeight.w700, letterSpacing: -0.3);
  static const title = TextStyle(fontFamily: family, fontSize: 24, height: 1.25, fontWeight: FontWeight.w700);
  static const headline = TextStyle(fontFamily: family, fontSize: 19, height: 1.3, fontWeight: FontWeight.w600);
  static const body = TextStyle(fontFamily: family, fontSize: 16, height: 1.45, fontWeight: FontWeight.w400);
  static const label = TextStyle(fontFamily: family, fontSize: 14, height: 1.3, fontWeight: FontWeight.w500);
  static const caption = TextStyle(fontFamily: family, fontSize: 12, height: 1.3, fontWeight: FontWeight.w500, letterSpacing: 0.2);
  static const number = TextStyle(fontFamily: family, fontSize: 56, height: 1.0, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]);
}

/// Motion: short, transform/opacity only, disabled with system "reduce motion".
abstract final class DMotion {
  static const quick = Duration(milliseconds: 160);
  static const base = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 520);
  static const curve = Curves.easeOutCubic;

  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : d;
}

ThemeData dalilTheme() {
  const scheme = ColorScheme.dark(
    surface: DColors.night,
    onSurface: DColors.text,
    primary: DColors.action,
    onPrimary: DColors.onAction,
    secondary: DColors.text,
    onSecondary: DColors.night,
    outline: DColors.hairline,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: DColors.night,
    fontFamily: DType.family,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textSelectionTheme: const TextSelectionThemeData(cursorColor: DColors.action),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: DColors.night,
      foregroundColor: DColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      // The style needs its own colour: foregroundColor doesn't reach it.
      titleTextStyle: DType.headline.copyWith(color: DColors.text),
    ),
    dividerTheme: const DividerThemeData(color: DColors.hairline, thickness: 1, space: 1),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: DColors.paper,
      contentTextStyle: TextStyle(fontFamily: DType.family, color: DColors.paperInk, fontSize: 15),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
