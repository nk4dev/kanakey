import 'package:flutter/material.dart';

/// Dark Spatial Palette & ergonomics constants for Meta Quest 3S 2D Panel.
class KanaKeyColors {
  KanaKeyColors._();

  static const Color outerBackdrop = Color(0xFF0A0021);
  static const Color panelBackground = Color(0xFF0A0021);
  static const Color inputCard = Color(0xFF1A103C);
  static const Color inputBorder = Color(0xFF312266);

  static const Color standardKeyCap = Color(0xFF1A103C);
  static const Color functionKeyCap = Color(0xFF130B2E);
  static const Color keyBorder = Color(0xFF35276B);

  static const Color skyBlue = Color(0xFF7C4DFF);
  static const Color skyBlueSurface = Color(0x387C4DFF);

  static const Color committedText = Color(0xFFF1F5F9);
  static const Color hiraganaText = Color(0xFFB39DDB);
  static const Color romajiText = Color(0xFFFCD34D);
  static const Color mutedText = Color(0xFF9E94C2);
}

class KanaKeyMetrics {
  KanaKeyMetrics._();

  static const double minTargetHeight = 48.0;
  static const double keyHeight = 52.0;
  static const double keyGap = 7.0;
  static const double candidateBarHeight = 52.0;
  static const double candidateChipHeight = 48.0;
  static const double actionButtonHeight = 54.0;
}
