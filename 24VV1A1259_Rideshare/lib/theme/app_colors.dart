import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF246BFD);
  static const primaryDark = Color(0xFF142B4A);
  static const accent = Color(0xFFFF685D);
  static const ink = Color(0xFF263445);
  static const sky = Color(0xFFDCEBFF);
  static const cream = Color(0xFFFFF8ED);
  static const mint = Color(0xFF75DDB5);
  static const lavender = Color(0xFFB8A7FF);
  static const yellow = Color(0xFFFFD166);
  static const error = Color(0xFFD9534F);
  static const success = Color(0xFF27865C);
  static const warning = Color(0xFFF2B544);
  static const info = primary;
  static const background = cream;
  static const backgroundDeep = sky;
  static const surface = Color(0xFFFFFFFF);
  static const textDark = ink;
  static const textMuted = Color(0xFF728096);
  static const divider = Color(0xFFE8EDF4);
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

abstract final class AppRadii {
  static const control = 14.0;
  static const card = 20.0;
  static const banner = 24.0;
}
