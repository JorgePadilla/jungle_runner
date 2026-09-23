import 'package:flutter/material.dart';

import 'game_config.dart';

/// Visual-only skin metadata shared by Flutter previews and Flame gameplay.
///
/// Premium skins intentionally reuse existing sprite sheets and apply color
/// filters at render time. This lets us add a high-price economy tier without
/// adding 24 new animation PNGs immediately.
class SkinVisuals {
  SkinVisuals._();

  static ColorFilter? colorFilterFor(String skinId) {
    switch (skinId) {
      case 'ninja':
        return _ninjaColorFilter;
      case 'jade':
        return _jadeColorFilter;
      case 'lava':
        return _lavaColorFilter;
      case 'cyber':
        return _cyberColorFilter;
      case 'king':
        return _kingColorFilter;
      default:
        return null;
    }
  }

  static Color accentColorFor(String skinId) {
    switch (skinId) {
      case 'golden':
        return const Color(0xFFFFD700);
      case 'dark':
        return const Color(0xFF6C5CE7);
      case 'rainbow':
        return const Color(0xFFFF6B81);
      case 'ninja':
        return const Color(0xFF2ED573);
      case 'jade':
        return const Color(0xFF00E676);
      case 'lava':
        return const Color(0xFFFF5A1F);
      case 'cyber':
        return const Color(0xFF00E5FF);
      case 'king':
        return const Color(0xFFFFD700);
      default:
        return const Color(0xFF00D4AA);
    }
  }

  static bool isTintedSkin(String skinId) => colorFilterFor(skinId) != null;

  static bool isPremiumSkin(String skinId) => GameConfig.isPremiumSkin(skinId);

  // Shadow-purple tint used for Ninja Frog so it differs from the default art.
  static const ColorFilter _ninjaColorFilter = ColorFilter.matrix([
    0.45, 0.00, 0.10, 0, 20,
    0.00, 0.35, 0.20, 0, 8,
    0.15, 0.10, 0.65, 0, 45,
    0.00, 0.00, 0.00, 1, 0,
  ]);

  // Green/gold jade recolor for the starter frog silhouette.
  static const ColorFilter _jadeColorFilter = ColorFilter.matrix([
    0.30, 0.25, 0.05, 0, 10,
    0.15, 0.95, 0.10, 0, 18,
    0.05, 0.25, 0.35, 0, 8,
    0.00, 0.00, 0.00, 1, 0,
  ]);

  // Hot orange/red recolor for the golden runner base.
  static const ColorFilter _lavaColorFilter = ColorFilter.matrix([
    1.15, 0.20, 0.00, 0, 35,
    0.18, 0.45, 0.00, 0, -5,
    0.00, 0.05, 0.18, 0, -10,
    0.00, 0.00, 0.00, 1, 0,
  ]);

  // Cyan/magenta neon recolor for a futuristic premium look.
  static const ColorFilter _cyberColorFilter = ColorFilter.matrix([
    0.25, 0.05, 0.80, 0, 30,
    0.00, 0.95, 0.60, 0, 25,
    0.65, 0.20, 1.15, 0, 45,
    0.00, 0.00, 0.00, 1, 0,
  ]);

  // Regal gold/purple treatment for the top-tier skin.
  static const ColorFilter _kingColorFilter = ColorFilter.matrix([
    1.05, 0.35, 0.05, 0, 35,
    0.30, 0.45, 0.05, 0, 12,
    0.20, 0.00, 0.55, 0, 20,
    0.00, 0.00, 0.00, 1, 0,
  ]);
}
