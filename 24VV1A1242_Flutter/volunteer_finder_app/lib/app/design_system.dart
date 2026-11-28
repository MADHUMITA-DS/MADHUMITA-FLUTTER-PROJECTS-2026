import 'package:flutter/material.dart';

/// Central design tokens for the Volunteer Finder design system.
///
/// All screens, widgets and the global theme source their colors, spacing,
/// radii, shadows and typography from here so the app stays visually
/// consistent everywhere.
class AppColors {
  AppColors._();

  // ---- Brand (deep teal / emerald) ----
  static const Color brand = Color(0xFF0D9488);
  static const Color brandDeep = Color(0xFF0F766E);
  static const Color brandDark = Color(0xFF134E4A);
  static const Color brandMist = Color(0xFFCCFBF1);
  static const Color brandMistStrong = Color(0xFF99F6E4);

  // ---- Accents ----
  static const Color accent = Color(0xFF10B981);
  static const Color accentDeep = Color(0xFF059669);
  static const Color accentMist = Color(0xFFD1FAE5);
  static const Color secondary = Color(0xFF0EA5E9);
  static const Color secondaryDeep = Color(0xFF0369A1);
  static const Color secondaryMist = Color(0xFFE0F2FE);
  static const Color sunshine = Color(0xFFFBBF24);
  static const Color sunshineDeep = Color(0xFFB45309);
  static const Color sunshineMist = Color(0xFFFEF3C7);

  // ---- Neutrals (warm) ----
  static const Color background = Color(0xFFF8FAF9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color charcoal = Color(0xFF1F2937);
  static const Color textMuted = Color(0xFF5C6470);
  static const Color textSubtle = Color(0xFF9AA3AF);
  static const Color border = Color(0xFFE7E9EB);
  static const Color borderStrong = Color(0xFFD4D8DC);

  // ---- Semantic ----
  static const Color success = Color(0xFF16A34A);
  static const Color successDeep = Color(0xFF15803D);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);

  // ---- Gradients ----
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandDeep, accent],
  );

  static const LinearGradient authBackground = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE4F6F2), Color(0xFFEBF3FF), Color(0xFFF5F1FF)],
  );

  static const LinearGradient skyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [secondary, Color(0xFF2DD4BF)],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF10B981)],
  );
}

class AppRadii {
  AppRadii._();

  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;
}

class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 40;
}

class AppText {
  AppText._();

  static const double display = 36;
  static const double h1 = 30;
  static const double h2 = 24;
  static const double h3 = 20;
  static const double title = 16;
  static const double body = 14;
  static const double caption = 12;
}

/// Small palette used to tint avatar placeholders and accent surfaces.
class AppAvatarPalette {
  AppAvatarPalette._();

  static const List<Color> colors = [
    Color(0xFF0D9488),
    Color(0xFF2563EB),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFFEA580C),
    Color(0xFF16A34A),
    Color(0xFF0891B2),
    Color(0xFFC026D3),
  ];
}

class AppShadows {
  AppShadows._();

  static List<BoxShadow> soft(BuildContext context, {double opacity = 0.07}) {
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: opacity),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ];
  }

  static List<BoxShadow> card(BuildContext context) {
    return [
      BoxShadow(
        color: const Color(0xFF134E4A).withValues(alpha: 0.06),
        blurRadius: 16,
        offset: const Offset(0, 4),
      ),
      BoxShadow(
        color: const Color(0xFF134E4A).withValues(alpha: 0.04),
        blurRadius: 4,
        offset: const Offset(0, 1),
      ),
    ];
  }

  static List<BoxShadow> elevated(BuildContext context, Color color) {
    return [
      BoxShadow(
        color: color.withValues(alpha: 0.32),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ];
  }
}