import 'package:flutter/material.dart';

/// Colors for the app chrome and for the neck itself.
///
/// The neck colors live here rather than in the painter so that the controls
/// and the fretboard stay in step.
abstract final class FretboardColors {
  static const Color background = Color(0xFF0A0D12);
  static const Color surface = Color(0xFF141A22);
  static const Color surfaceRaised = Color(0xFF1D2530);
  static const Color border = Color(0xFF2A3440);

  static const Color textPrimary = Color(0xFFEDF2F7);
  static const Color textSecondary = Color(0xFF93A1B1);
  static const Color textMuted = Color(0xFF5E6B7A);

  /// Highlight color for notes in the selected scale or chord.
  static const Color accent = Color(0xFF2DD4E8);
  static const Color accentDark = Color(0xFF07252C);

  /// Roots are gold so they read as different at a glance, not just brighter.
  static const Color root = Color(0xFFF6B93B);
  static const Color rootDark = Color(0xFF2A1C02);

  /// Inverted bass notes, distinct from both the root and the other chord tones.
  static const Color bass = Color(0xFFFB7185);
  static const Color bassDark = Color(0xFF3B0A14);

  static const Color neckDark = Color(0xFF3B2416);
  static const Color neckMid = Color(0xFF6A4526);
  static const Color neckLight = Color(0xFF7E5531);

  static const Color fretWire = Color(0xFFB9BFC7);
  static const Color nut = Color(0xFFE8DFCB);
  static const Color inlay = Color(0xFFD7D2C6);
  static const Color stringColor = Color(0xFFD4DAE3);

  /// Freehand marks on the neck.
  static const Color sketch = Color(0xFF22C55E);
}

ThemeData buildFretboardTheme() {
  final ColorScheme scheme =
      ColorScheme.fromSeed(
        seedColor: FretboardColors.accent,
        brightness: Brightness.dark,
      ).copyWith(
        surface: FretboardColors.background,
        primary: FretboardColors.accent,
        onPrimary: FretboardColors.accentDark,
        secondary: FretboardColors.root,
        outline: FretboardColors.border,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: FretboardColors.background,
    fontFamily: 'Roboto',
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: FretboardColors.textPrimary,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(
        color: FretboardColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: TextStyle(color: FretboardColors.textSecondary),
      labelLarge: TextStyle(
        color: FretboardColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: TextStyle(
        color: FretboardColors.textMuted,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    ),
    dividerColor: FretboardColors.border,
    popupMenuTheme: const PopupMenuThemeData(
      color: FretboardColors.surfaceRaised,
      surfaceTintColor: Colors.transparent,
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll<Color>(
          FretboardColors.surfaceRaised,
        ),
        surfaceTintColor: const WidgetStatePropertyAll<Color>(
          Colors.transparent,
        ),
      ),
    ),
  );
}
