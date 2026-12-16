import 'package:material_ui/material_ui.dart';

import 'backdrop.dart';

/// BappaApp's palette, built on the logo's orange (#FF5722). Gold is the
/// one accent beside it; surfaces are clean warm whites by day and warm
/// charcoal by night, so the orange always leads.
abstract final class Palette {
  /// The logo colour.
  static const brand = Color(0xFFFF5722);
  static const saffron = brand;
  static const marigold = Color(0xFFFFB020);
  static const kumkum = Color(0xFFE64A19);
  static const maroon = Color(0xFFA8300E);
  static const plum = Color(0xFF2A1D17);
  static const night = Color(0xFF110D0B);
  static const sandal = Color(0xFFF2E2D5);

  /// The page background: warm sand, so white cards stand out on it.
  static const cream = Color(0xFFFAF0E6);
  static const ink = Color(0xFF1F1410);
}

abstract final class Gradients {
  /// The brand gradient: a lighter orange into the logo orange.
  static const sunrise = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF8A4C), Palette.brand, Palette.kumkum],
  );

  /// Deeper: the logo orange into burnt orange into charcoal.
  static const dusk = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Palette.brand, Palette.maroon, Palette.plum],
  );

  /// Deep kumkum: the logo orange darkened into burnt red. Rich enough for
  /// gold beads and text, and set apart from the bright orange cards.
  static const kumkum = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD9411A), Color(0xFFA8300E), Color(0xFF6E1A08)],
  );

  /// Night sky for full-screen moments such as jap.
  static const night = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Palette.plum, Palette.night],
  );

  static const rose = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF6F61), Color(0xFFC2185B)],
  );

  static const gold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFB020), Color(0xFFE65100)],
  );

  static const teal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF26A69A), Color(0xFF00695C)],
  );

  /// The gradient a config document names, e.g. "teal"; [fallback] if unknown.
  static LinearGradient named(
    String name, {
    LinearGradient fallback = sunrise,
  }) => switch (name) {
    'sunrise' => sunrise,
    'dusk' => dusk,
    'kumkum' => kumkum,
    'night' => night,
    'rose' => rose,
    'gold' => gold,
    'teal' => teal,
    _ => fallback,
  };

  /// A gradient picked steadily from [key], so each item keeps its colour.
  static LinearGradient forKey(String key) {
    const all = [sunrise, dusk, rose, gold, teal];
    return all[key.codeUnits.fold(0, (a, b) => a + b) % all.length];
  }
}

/// Text in the UI uses Mukta, which covers Latin and Devanagari in one
/// design. Headings and lyrics use Tiro, a traditional book face.
const uiFont = 'Mukta';
const displayFont = 'Tiro';

/// BappaApp's one theme: the logo orange on warm white, like the logo
/// itself. Deliberately light only, so every screen and card looks the same
/// on every phone.
ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    // A touch deeper than the logo so white text on buttons stays readable.
    primary: Color(0xFFE8461A),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFFFE3D8),
    onPrimaryContainer: Color(0xFF5A1600),
    secondary: Color(0xFFB25E00),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFFFDCC8),
    onSecondaryContainer: Color(0xFF5A1600),
    tertiary: Color(0xFFC2185B),
    onTertiary: Colors.white,
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    surface: Palette.cream,
    onSurface: Palette.ink,
    onSurfaceVariant: Color(0xFF6B5A52),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Colors.white,
    surfaceContainer: Color(0xFFF5E6D9),
    surfaceContainerHigh: Palette.sandal,
    surfaceContainerHighest: Color(0xFFECD9C9),
    outline: Color(0xFF9C8A82),
    outlineVariant: Color(0xFFE8D6C8),
    inverseSurface: Color(0xFF2A1D17),
    onInverseSurface: Color(0xFFFFF1EA),
    inversePrimary: Color(0xFFFFB59C),
    shadow: Colors.black,
    scrim: Colors.black,
    surfaceTint: Colors.transparent,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    fontFamily: uiFont,
    // Pages are see-through: AuroraBackdrop paints the canvas behind each
    // one (see pageTransitionsTheme). Dark pages still set their own colour.
    scaffoldBackgroundColor: Colors.transparent,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final e in const PageTransitionsTheme().builders.entries)
          e.key: BackdropPageTransitions(e.value),
      },
    ),
  );
  final text = base.textTheme;
  TextStyle? display(TextStyle? s, {double? size}) => s?.copyWith(
    fontFamily: displayFont,
    fontSize: size,
    height: 1.25,
    color: scheme.onSurface,
  );

  final radius = BorderRadius.circular(24);
  return base.copyWith(
    textTheme: text.copyWith(
      displayLarge: display(text.displayLarge),
      displayMedium: display(text.displayMedium),
      displaySmall: display(text.displaySmall),
      headlineLarge: display(text.headlineLarge),
      headlineMedium: display(text.headlineMedium),
      headlineSmall: display(text.headlineSmall),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: text.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: displayFont,
        fontSize: 24,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      // A little of the glow shows through, like frosted glass.
      color: Colors.white.withValues(alpha: 0.86),
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: radius),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide(color: scheme.outlineVariant),
      selectedColor: scheme.primary,
      checkmarkColor: scheme.onPrimary,
      labelStyle: TextStyle(fontFamily: uiFont, color: scheme.onSurface),
      secondaryLabelStyle: TextStyle(
        fontFamily: uiFont,
        color: scheme.onPrimary,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        textStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.5)),
        textStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: uiFont,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      shape: const StadiumBorder(),
      extendedTextStyle: const TextStyle(
        fontFamily: uiFont,
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      // White fields on the sand background.
      fillColor: scheme.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error, width: 1.2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primary.withValues(alpha: 0.14),
      indicatorShape: const StadiumBorder(),
      labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: uiFont,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentTextStyle: const TextStyle(fontFamily: uiFont, fontSize: 15),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    popupMenuTheme: PopupMenuThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.5),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
  );
}
