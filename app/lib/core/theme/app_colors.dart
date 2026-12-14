import 'package:flutter/material.dart';

/// Color tokens from the "Command Center App" Claude Design canvas.
/// Screens never use a hex value directly; they read these or the theme.
abstract final class AppColors {
  static const Color background = Color(0xFF07090D);
  static const Color surface = Color(0xFF0F131A);
  static const Color surfaceRaised = Color(0xFF161B24);
  static const Color navigationBackground = Color(0xFF0B0E13);
  static const Color outline = Color(0xFF222936);
  static const Color outlineStrong = Color(0xFF2C3442);
  static const Color divider = Color(0xFF1A202A);

  static const Color textPrimary = Color(0xFFE8ECF2);
  static const Color textSecondary = Color(0xFF9AA4B5);
  static const Color textFaint = Color(0xFF7E889A);

  /// Teal: the orb and everything that is working.
  static const Color accent = Color(0xFF5EE6D0);
  static const Color onAccent = Color(0xFF04201C);

  /// Amber: anything waiting on the owner.
  static const Color attention = Color(0xFFF5B544);

  static const Color danger = Color(0xFFC9353B);
  static const Color onDanger = Color(0xFFFFFFFF);
  static const Color stopped = Color(0xFF5B6575);
  static const Color userBubble = Color(0xFF133A3A);

  /// The call orb's lights (kept from the original Voice Orb design).
  static const Color orbCoral = Color(0xFFFF8A65);
  static const Color orbViolet = Color(0xFF7C6CFF);
  static const Color orbTeal = Color(0xFF4FD1C5);
  static const Color orbBlue = Color(0xFF6FA8FF);
  static const Color orbCore = Color(0xFF17142A);
}
