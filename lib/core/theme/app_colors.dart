import 'package:flutter/material.dart';

/// Central colour palette so every screen and chart looks consistent.
class AppColors {
  AppColors._();

  static const Color primary = Colors.deepOrange;
  static const Color primaryLight = Colors.orange;
  static const Color background = Color(0xffFFF7F0);
  static const Color surface = Colors.white;
  static const Color textDark = Color(0xff1F1F1F);
  static const Color textMuted = Color(0xff7A7A7A);
  static const Color grid = Color(0xffF0E2D6);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryLight, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xff2B2B2B), Color(0xff111111)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Colours used for categorical charts (muscle split donut etc).
  static const List<Color> chartPalette = [
    Color(0xffFF6B2C),
    Color(0xffFFA62B),
    Color(0xff2EC4B6),
    Color(0xff3D7DD8),
    Color(0xff9B5DE5),
    Color(0xffF15BB5),
    Color(0xff6BCB77),
    Color(0xff8D99AE),
  ];

  static Color bmiColor(double bmi) {
    if (bmi < 18.5) return const Color(0xff3D7DD8);
    if (bmi < 25) return const Color(0xff2EB872);
    if (bmi < 30) return const Color(0xffFFA62B);
    return const Color(0xffE5383B);
  }
}
