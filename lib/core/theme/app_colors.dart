import 'package:flutter/material.dart';

class AppColors {
  // Primary — Claude's warm terracotta/coral
  static const Color primary = Color(0xFFCC785C);      // Terracotta
  static const Color primaryLight = Color(0xFFE8A98A);  // Soft coral
  static const Color primaryDark = Color(0xFFB05C3A);   // Deep terracotta

  // Backgrounds — warm creams
  static const Color background = Color(0xFFFAF7F4);    // Warm off-white
  static const Color surface = Color(0xFFFFFFFF);        // Pure white
  static const Color surfaceWarm = Color(0xFFF5EDE6);   // Warm cream card

  // Text — warm browns instead of cold slate
  static const Color textPrimary = Color(0xFF2D1F1A);   // Deep warm brown
  static const Color textSecondary = Color(0xFF8C6B5C); // Muted terracotta-brown

  // Category accent colors — all warm-toned
  static const Color accentAmber = Color(0xFFD4845A);   // Warm amber
  static const Color accentSage = Color(0xFF7D9B76);    // Muted sage green
  static const Color accentDustBlue = Color(0xFF7A8FA6); // Dusty blue
  static const Color accentRose = Color(0xFFBC6B6B);    // Muted rose
  static const Color accentGold = Color(0xFFC4904A);    // Warm gold
  static const Color accentMauve = Color(0xFF9B7E8E);   // Dusty mauve

  // Status
  static const Color error = Color(0xFFBC4A4A);         // Deep warm red
  static const Color success = Color(0xFF6A9B76);       // Muted green

  // Borders & Dividers
  static const Color border = Color(0xFFEDE0D7);        // Soft warm border

  // Legacy aliases used across widgets
  static const Color accentGreen = accentSage;
  static const Color accentBlue = accentDustBlue;
  static const Color accentOrange = accentAmber;
  static const Color accentPink = accentRose;
  static const Color accentPurple = accentMauve;
  static const Color accentTeal = Color(0xFF6A9E98);    // Warm teal
}
