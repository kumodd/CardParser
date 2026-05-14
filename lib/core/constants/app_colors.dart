import 'package:flutter/material.dart';

/// App-wide color palette — dark navy + gold banking aesthetic.
class AppColors {
  AppColors._();

  // Backgrounds
  static const Color background = Color(0xFF0A0E1A);
  static const Color surface = Color(0xFF131929);
  static const Color surfaceElevated = Color(0xFF1C2438);
  static const Color cardBg = Color(0xFF1A2235);

  // Primary — gold
  static const Color primary = Color(0xFFD4AF37);
  static const Color primaryLight = Color(0xFFF5D76E);
  static const Color primaryDark = Color(0xFF9E8020);

  // Text
  static const Color textPrimary = Color(0xFFEEF0F4);
  static const Color textSecondary = Color(0xFF7A8099);
  static const Color textHint = Color(0xFF4A526B);

  // Semantic
  static const Color success = Color(0xFF2ECC71);
  static const Color error = Color(0xFFE74C3C);
  static const Color warning = Color(0xFFF39C12);

  // Overlay
  static const Color scanOverlay = Color(0xAA000000);
  static const Color scanFrame = Color(0xFFD4AF37);

  // Gradients
  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFD4AF37), Color(0xFFF5D76E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1A2235), Color(0xFF0D1220)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFF0A0E1A), Color(0xFF0F1628)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
