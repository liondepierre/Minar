import 'package:flutter/material.dart';

class MinarTheme {
  // Dynamic App Theme Colors (Defaults to inky midnight)
  static Color midnightTop = const Color(0xFF0C1424);
  static Color midnightBottom = const Color(0xFF060A12);
  static Color surfaceSolid = const Color(0xFF0E1729);
  static Color surfaceSubtle = const Color(0xFF131F36);

  // Dynamic Accent Colors (Defaults to icon crescent gold)
  static Color goldLight = const Color(0xFFF4DC9F);
  static Color goldWarm = const Color(0xFFE8C582);
  static Color goldPill = const Color(0x1FE8C582);

  // Clean neutral typography
  static const Color textPrimary = Color(0xFFF3F5F8);
  static const Color textSecondary = Color(0xFF7E8EA6);
  static const Color sectionHeader = Color(0xFF6B7E99);
  static const Color borderFaint = Color(0x12FFFFFF);

  static String _currentTheme = 'midnight';
  static String _currentAccent = 'gold';
  static final Map<String, ThemeData> _themeCache = {};

  static LinearGradient get backgroundGradient => LinearGradient(
        colors: [midnightTop, midnightBottom],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  static void applyTheme({String theme = 'midnight', String accent = 'gold'}) {
    _currentTheme = theme;
    _currentAccent = accent;
    switch (theme) {
      case 'navy':
        midnightTop = const Color(0xFF0E1628);
        midnightBottom = const Color(0xFF0E1628);
        surfaceSolid = const Color(0xFF141E35);
        surfaceSubtle = const Color(0xFF1A2742);
        break;
      case 'glass':
        midnightTop = const Color(0xFF1B2940);
        midnightBottom = const Color(0xFF0E1628);
        surfaceSolid = const Color(0xFF18243A);
        surfaceSubtle = const Color(0xFF24334B);
        break;
      case 'burgundy':
        midnightTop = const Color(0xFF25131F);
        midnightBottom = const Color(0xFF100A11);
        surfaceSolid = const Color(0xFF2C1926);
        surfaceSubtle = const Color(0xFF3B2131);
        break;
      case 'slate':
        midnightTop = const Color(0xFF202936);
        midnightBottom = const Color(0xFF101722);
        surfaceSolid = const Color(0xFF273240);
        surfaceSubtle = const Color(0xFF334151);
        break;
      case 'teal':
        midnightTop = const Color(0xFF092426);
        midnightBottom = const Color(0xFF041112);
        surfaceSolid = const Color(0xFF103034);
        surfaceSubtle = const Color(0xFF174248);
        break;
      case 'pixel':
        midnightTop = const Color(0xFF1C2028);
        midnightBottom = const Color(0xFF14171D);
        surfaceSolid = const Color(0xFF252A34);
        surfaceSubtle = const Color(0xFF2E3440);
        break;
      case 'amoled':
        midnightTop = const Color(0xFF050505);
        midnightBottom = const Color(0xFF000000);
        surfaceSolid = const Color(0xFF0C0C0C);
        surfaceSubtle = const Color(0xFF151515);
        break;
      case 'emerald':
        midnightTop = const Color(0xFF071812);
        midnightBottom = const Color(0xFF030C09);
        surfaceSolid = const Color(0xFF0B2119);
        surfaceSubtle = const Color(0xFF112D23);
        break;
      case 'royal':
        midnightTop = const Color(0xFF101026);
        midnightBottom = const Color(0xFF070714);
        surfaceSolid = const Color(0xFF151532);
        surfaceSubtle = const Color(0xFF1E1E42);
        break;
      default: // 'midnight'
        midnightTop = const Color(0xFF0C1424);
        midnightBottom = const Color(0xFF060A12);
        surfaceSolid = const Color(0xFF0E1729);
        surfaceSubtle = const Color(0xFF131F36);
        break;
    }

    switch (accent) {
      case 'emerald':
        goldWarm = const Color(0xFF4ADE80);
        goldLight = const Color(0xFF86EFAC);
        goldPill = const Color(0x1F4ADE80);
        break;
      case 'white':
        goldWarm = const Color(0xFFFFFFFF);
        goldLight = const Color(0xFFF3F4F6);
        goldPill = const Color(0x1FFFFFFF);
        break;
      case 'blue':
        goldWarm = const Color(0xFF60A5FA);
        goldLight = const Color(0xFF93C5FD);
        goldPill = const Color(0x1F60A5FA);
        break;
      case 'rose':
        goldWarm = const Color(0xFFF472B6);
        goldLight = const Color(0xFFFBCFE8);
        goldPill = const Color(0x1FF472B6);
        break;
      default: // 'gold'
        goldWarm = const Color(0xFFE8C582);
        goldLight = const Color(0xFFF4DC9F);
        goldPill = const Color(0x1FE8C582);
        break;
    }
  }

  static const List<String> availableFonts = [
    'System Default',
    'Inter',
    'Outfit',
    'Playfair Display',
    'Cinzel',
    'Plus Jakarta Sans',
    'Space Mono',
  ];

  static const Map<String, ({String family, List<String> fallback})>
      _offlineFontStacks = {
    'Inter': (
      family: 'sans-serif',
      fallback: ['Roboto', 'Helvetica Neue', 'Arial'],
    ),
    'Outfit': (
      family: 'sans-serif-medium',
      fallback: ['Roboto', 'Avenir Next', 'sans-serif'],
    ),
    'Playfair Display': (
      family: 'serif',
      fallback: ['Georgia', 'Times New Roman', 'Noto Serif'],
    ),
    'Cinzel': (
      family: 'serif',
      fallback: ['Palatino', 'Georgia', 'Noto Serif'],
    ),
    'Plus Jakarta Sans': (
      family: 'sans-serif-light',
      fallback: ['Roboto', 'SF Pro Text', 'sans-serif'],
    ),
    'Space Mono': (
      family: 'monospace',
      fallback: ['Roboto Mono', 'Courier New', 'Menlo'],
    ),
  };

  static TextStyle fontTextStyle(String font, {TextStyle? baseStyle}) {
    final base = baseStyle ?? const TextStyle();
    final stack = _offlineFontStacks[font];
    if (stack == null) return base;
    return base.copyWith(
      fontFamily: stack.family,
      fontFamilyFallback: stack.fallback,
    );
  }

  static ThemeData darkTheme([String font = 'System Default']) {
    final cacheKey = '$_currentTheme|$_currentAccent|$font';
    final cached = _themeCache[cacheKey];
    if (cached != null) return cached;

    final stack = _offlineFontStacks[font];
    final textTheme = stack == null
        ? null
        : ThemeData.dark().textTheme.apply(
              fontFamily: stack.family,
              fontFamilyFallback: stack.fallback,
            );

    final themeData = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: midnightBottom,
      primaryColor: goldWarm,
      textTheme: textTheme,
      colorScheme: ColorScheme.dark(
        primary: goldWarm,
        secondary: goldLight,
        surface: surfaceSolid,
        onSurface: textPrimary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return goldWarm;
          return textSecondary.withValues(alpha: 0.72);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return goldPill;
          return surfaceSubtle;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return goldWarm.withValues(alpha: 0.65);
          }
          return textSecondary.withValues(alpha: 0.28);
        }),
        trackOutlineWidth: WidgetStateProperty.all(1.0),
      ),
    );
    _themeCache[cacheKey] = themeData;
    return themeData;
  }
}
