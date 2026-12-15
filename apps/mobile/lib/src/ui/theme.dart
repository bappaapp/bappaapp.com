import 'package:material_ui/material_ui.dart';

/// BappaApp's palette: the colours of a temple at dusk. Saffron and marigold
/// for warmth, kumkum and maroon for depth, sandal and cream for paper.
abstract final class Palette {
  static const saffron = Color(0xFFF57C00);
  static const marigold = Color(0xFFFFB300);
  static const kumkum = Color(0xFFD84315);
  static const maroon = Color(0xFF7B1E3A);
  static const plum = Color(0xFF3A0D2A);
  static const night = Color(0xFF170B12);
  static const sandal = Color(0xFFF6E7D3);
  static const cream = Color(0xFFFFF8EF);
  static const ink = Color(0xFF2B1A12);
}

abstract final class Gradients {
  /// Morning sky: marigold into saffron into kumkum.
  static const sunrise = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Palette.marigold, Palette.saffron, Palette.kumkum],
  );

  /// Evening aarti: kumkum into maroon into plum.
  static const dusk = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Palette.kumkum, Palette.maroon, Palette.plum],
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
    colors: [Color(0xFFEC407A), Palette.maroon],
  );

  static const violet = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF9575CD), Color(0xFF4527A0)],
  );

  static const teal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF26A69A), Color(0xFF00695C)],
  );

  /// A gradient picked steadily from [key], so each item keeps its colour.
  static LinearGradient forKey(String key) {
    const all = [sunrise, dusk, rose, violet, teal];
    return all[key.codeUnits.fold(0, (a, b) => a + b) % all.length];
  }
}

/// Text in the UI uses Mukta, which covers Latin and Devanagari in one
/// design. Headings and lyrics use Tiro, a traditional book face.
const uiFont = 'Mukta';
const displayFont = 'Tiro';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Palette.saffron,
        brightness: brightness,
      ).copyWith(
        primary: dark ? Palette.marigold : Palette.kumkum,
        secondary: dark ? const Color(0xFFFFCC80) : Palette.maroon,
        surface: dark ? Palette.night : Palette.cream,
        surfaceContainerLowest: dark ? const Color(0xFF120910) : Colors.white,
        surfaceContainerLow: dark ? const Color(0xFF22121B) : Colors.white,
        surfaceContainer: dark
            ? const Color(0xFF2A1722)
            : const Color(0xFFFBEFE0),
        surfaceContainerHigh: dark ? const Color(0xFF331D29) : Palette.sandal,
        surfaceContainerHighest: dark
            ? const Color(0xFF3D2331)
            : const Color(0xFFEFDCC4),
      );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: uiFont,
    scaffoldBackgroundColor: scheme.surface,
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
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: dark ? 0.25 : 0.5),
        ),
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
      fillColor: scheme.surfaceContainer,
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
      indicatorColor: scheme.primary.withValues(alpha: dark ? 0.25 : 0.14),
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
