// Defines SocialU light and dark themes plus shared semantic colors.
import 'package:flutter/material.dart';

/// Central light/dark palettes used by MaterialApp and themed views.
class AppTheme {
  // Primary is used by selected navigation items, action buttons, switches,
  // message bubbles, selected calendar days, and "Add" user buttons.
  static const Color _primary = Color(0xFF4A7BFF);

  // Secondary is used by secondary call-to-action buttons, such as Register.
  static const Color _secondary = Color(0xFFD4B8FF);

  /// Material color definitions for pages rendered in light mode.
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: _primary,
      brightness: Brightness.light,
    ).copyWith(primary: _primary, secondary: _secondary);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      // Default page background for every Scaffold that does not override it.
      scaffoldBackgroundColor: const Color(0xFFF5F7FB),

      // Used by Card widgets and as the base panel color in theme helpers.
      cardColor: Colors.white,

      // AppBars inherit these colors, including Create Event and Register.
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF5F7FB),
        foregroundColor: Color(0xFF172033),
        elevation: 0,
        centerTitle: false,
      ),

      // Controls MainScreen's bottom tab bar background and selected tab colors.
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: _primary,
        unselectedItemColor: Color(0xFF6B7280),
        type: BottomNavigationBarType.fixed,
      ),

      // Used by login, create-event, search, comment, and message text fields.
      inputDecorationTheme: _inputDecorationTheme(
        fillColor: Colors.white,
        borderColor: const Color(0xFFD7DCE8),
        focusedBorderColor: _primary,
        labelColor: const Color(0xFF6B7280),
      ),

      // FilledButton styling covers primary form actions like Log in/Register.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE0E5F2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // ElevatedButton styling covers event creation, user add, and join buttons.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE0E5F2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // Profile menu rows and other ListTiles inherit these icon/text colors.
      listTileTheme: const ListTileThemeData(
        iconColor: Color(0xFF172033),
        textColor: Color(0xFF172033),
      ),
    );
  }

  /// Material color definitions for pages rendered in dark mode.
  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: _primary,
      brightness: Brightness.dark,
    ).copyWith(primary: _primary, secondary: _secondary);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      // Keeps the app's original dark page background.
      scaffoldBackgroundColor: const Color(0xFF2B2B2B),

      // Used by Card widgets and as the base dark panel color in theme helpers.
      cardColor: const Color(0xFF3A3A3A),

      // AppBars inherit these colors in dark mode.
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF202020),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),

      // Controls MainScreen's dark bottom tab bar.
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xFF202020),
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white54,
        type: BottomNavigationBarType.fixed,
      ),

      // Dark text fields for login, create-event, search, comments, and messages.
      inputDecorationTheme: _inputDecorationTheme(
        fillColor: const Color(0xFF3A3A3A),
        borderColor: Colors.white24,
        focusedBorderColor: Colors.blueAccent,
        labelColor: Colors.white70,
      ),

      // FilledButton styling covers primary form actions in dark mode.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.white12,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // ElevatedButton styling covers event creation, user add, and join buttons.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.white12,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // Profile menu rows and other ListTiles inherit these icon/text colors.
      listTileTheme: const ListTileThemeData(
        iconColor: Colors.white,
        textColor: Colors.white,
      ),
    );
  }

  /// Produces identical form geometry with palette-specific input colors.
  static InputDecorationTheme _inputDecorationTheme({
    required Color fillColor,
    required Color borderColor,
    required Color focusedBorderColor,
    required Color labelColor,
  }) {
    // Shared TextField styling so forms and search boxes stay consistent.
    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      labelStyle: TextStyle(color: labelColor),
      hintStyle: TextStyle(color: labelColor),
      prefixIconColor: labelColor,
      suffixIconColor: labelColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: focusedBorderColor, width: 1.4),
      ),
    );
  }
}

/// Shared semantic colors for views that previously hardcoded dark values.
extension SocialUTheme on BuildContext {
  /// Whether the currently inherited Material theme is dark.
  bool get isDarkTheme => Theme.of(this).brightness == Brightness.dark;

  /// Main panels and cards, such as messages and user search rows.
  Color get appSurface => isDarkTheme ? const Color(0xFF343434) : Colors.white;

  /// Secondary panels, such as event cards, calendar cells, and input fills.
  Color get appSurfaceAlt =>
      isDarkTheme ? const Color(0xFF3A3A3A) : const Color(0xFFE9ECF5);

  /// Deep framed surfaces, such as the event detail container.
  Color get appDeepSurface =>
      isDarkTheme ? const Color(0xFF181818) : const Color(0xFFFFFFFF);

  /// Subtitles, hints, timestamps, empty states, and secondary labels.
  Color get appMutedText => Theme.of(this).colorScheme.onSurfaceVariant;

  /// Thin dividers and card borders.
  Color get appSubtleBorder =>
      isDarkTheme ? Colors.white12 : const Color(0x1F172033);

  /// More visible borders, such as event card outlines.
  Color get appStrongBorder =>
      isDarkTheme ? Colors.white24 : const Color(0x33172033);

  /// Avatar fallback circles in messages, participants, and user search.
  Color get appAvatarBackground =>
      isDarkTheme ? Colors.white12 : const Color(0xFFE0E5F2);
}
