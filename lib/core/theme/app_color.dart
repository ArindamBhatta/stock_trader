import 'package:flutter/material.dart';

/// Raw palette. Widgets do not use these directly; they read the theme
/// (`context.colors`, `context.marketColors`) so light and dark both work.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF1F6FEB);
  static const Color primaryDark = Color(0xFF4C8DFF);

  // Market
  static const Color gain = Color(0xFF16A34A);
  static const Color loss = Color(0xFFE5383B);
  static const Color gainDark = Color(0xFF34D399);
  static const Color lossDark = Color(0xFFFF6B6B);

  // Light neutrals
  static const Color background = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF3F5F9);
  static const Color surfaceSubtle = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE6E9EF);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textTertiary = Color(0xFF94A3B8);

  // Dark neutrals
  static const Color backgroundDark = Color(0xFF0B1220);
  static const Color surfaceMutedDark = Color(0xFF1A2333);
  static const Color surfaceSubtleDark = Color(0xFF121A29);
  static const Color borderDark = Color(0xFF243044);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFF94A3B8);

  static const Color error = Color(0xFFDC2626);
  static const Color errorDark = Color(0xFFF87171);

  /// Background tints for stock avatars (letters, not logos).
  static const List<Color> avatarPalette = [
    Color(0xFF1F6FEB),
    Color(0xFF7C3AED),
    Color(0xFF0E9F6E),
    Color(0xFFE8590C),
    Color(0xFFD6336C),
    Color(0xFF0C8599),
    Color(0xFFB7791F),
    Color(0xFF4263EB),
    Color(0xFFC2255C),
    Color(0xFF2B8A3E),
  ];
}
