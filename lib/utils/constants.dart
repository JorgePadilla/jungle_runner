import 'package:flutter/material.dart';

/// Global constants for the game
class GameConstants {
  // Screen dimensions (will be updated at runtime)
  static double screenWidth = 400;
  static double screenHeight = 800;

  // ── Legacy Colors (keep for backward compat) ──────────────────────
  static const Color primaryGreen = Color(0xFF228B22);
  static const Color darkGreen = Color(0xFF006400);
  static const Color lightGreen = Color(0xFF90EE90);
  static const Color brown = Color(0xFF8B4513);
  static const Color gold = Color(0xFFFFD700);
  static const Color skyBlue = Color(0xFF87CEEB);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color red = Color(0xFFFF0000);
  static const Color purple = Color(0xFF800080);
  static const Color blue = Color(0xFF1E88E5);

  // ── Semantic Color Palette ────────────────────────────────────────
  // Premium obsidian/champagne/teal system.
  static const Color surface = Color(0xFF101018);        // deep obsidian
  static const Color surfaceLight = Color(0xFF1C1C28);
  static const Color onSurface = Color(0xFFF2EFE9);      // champagne-tinted white
  static const Color onSurfaceDim = Color(0xFFA8A4B3);
  static const Color accent = Color(0xFF00D4AA);         // teal
  static const Color accentLight = Color(0xFF33FFCC);
  static const Color champagne = Color(0xFFE6C079);      // premium gold
  static const Color champagneDeep = Color(0xFFD4AF37);
  static const Color danger = Color(0xFFFF4757);
  static const Color dangerLight = Color(0xFFFF6B81);
  static const Color success = Color(0xFF2ED573);
  static const Color successLight = Color(0xFF7BED9F);
  static const Color warning = Color(0xFFE6C079);        // champagne instead of raw yellow
  static const Color warningDark = Color(0xFFC9A227);
  static const Color coinGold = Color(0xFFFFD700);
  static const Color coinGoldDark = Color(0xFFCC9900);
  static const Color cardBg = Color(0xFF16161F);          // obsidian cards
  static const Color cardBgLight = Color(0xFF1F1F2B);
  static const Color shimmer = Color(0xFF2A2A3C);

  // ── UI Constants (legacy) ─────────────────────────────────────────
  static const double buttonHeight = 60;
  static const double buttonRadius = 15;
  static const double padding = 16;
  static const double hudMargin = 16;
  static const double pauseButtonSize = 48;

  // ── Spacing ───────────────────────────────────────────────────────
  static const double spacingXs = 4;
  static const double spacingSm = 8;
  static const double spacingMd = 16;
  static const double spacingLg = 24;
  static const double spacingXl = 32;
  static const double spacingXxl = 48;

  // ── Border Radius ─────────────────────────────────────────────────
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusFull = 999;

  // ── Animation Durations ───────────────────────────────────────────
  static const Duration durationFast = Duration(milliseconds: 150);
  static const Duration durationMedium = Duration(milliseconds: 300);
  static const Duration durationSlow = Duration(milliseconds: 500);
  static const Duration durationEntrance = Duration(milliseconds: 600);
  static const Duration durationPageTransition = Duration(milliseconds: 400);

  // ── Legacy Text Styles ────────────────────────────────────────────
  static const TextStyle titleStyle = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: white,
    shadows: [
      Shadow(offset: Offset(2, 2), blurRadius: 4, color: black),
    ],
  );

  static const TextStyle buttonStyle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: white,
  );

  static const TextStyle scoreStyle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: white,
    shadows: [
      Shadow(offset: Offset(1, 1), blurRadius: 2, color: black),
    ],
  );

  static const TextStyle hudStyle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: white,
    shadows: [
      Shadow(offset: Offset(1, 1), blurRadius: 2, color: black),
    ],
  );

  // ── Text Style Hierarchy ──────────────────────────────────────────
  static const TextStyle displayLarge = TextStyle(
    fontSize: 40,
    fontWeight: FontWeight.w900,
    color: onSurface,
    letterSpacing: 2.0,
    shadows: [
      Shadow(offset: Offset(0, 2), blurRadius: 8, color: Color(0x80000000)),
    ],
  );

  static const TextStyle displayMedium = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: onSurface,
    letterSpacing: 1.5,
    shadows: [
      Shadow(offset: Offset(0, 2), blurRadius: 6, color: Color(0x60000000)),
    ],
  );

  static const TextStyle headlineMedium = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: onSurface,
    letterSpacing: 0.5,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: onSurface,
    height: 1.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: onSurfaceDim,
    height: 1.4,
  );

  static const TextStyle labelLarge = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: onSurface,
    letterSpacing: 1.2,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: onSurfaceDim,
    letterSpacing: 0.8,
  );

  // ── Gradients ─────────────────────────────────────────────────────
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF0D0D14), // obsidian night sky
      Color(0xFF161622),
      Color(0xFF101018),
    ],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accent, Color(0xFF00B894)],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [champagne, Color(0xFFC9A227)], // champagne → deep brass
  );

  static const LinearGradient dangerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF4757), Color(0xFFFF6348)],
  );

  // ── Google Play Games Services ────────────────────────────────────
  static const String androidLeaderboardId = 'CgkI5uy33KUPEAIQAA';

  // Achievement IDs — placeholders: create these in Play Console and replace.
  static const String achievementFirstRun = '';        // "First Swing" — play 1 run
  static const String achievementDistance500 = '';     // "Jungle Explorer" — run 500m
  static const String achievementDistance2000 = '';    // "Canopy Master" — run 2000m
  static const String achievementCoins1000 = '';       // "Coin Collector" — 1000 lifetime coins
  static const String achievementFirstSkin = '';       // "Fashion Frog" — buy any skin
  static const String achievementNearMiss = '';        // "Daredevil" — first near-miss
}

/// Ad Unit IDs (Jungle Runner)
///
/// The app uses official Google TEST ids in debug builds and your real
/// Jungle Runner PRODUCTION ids in release builds (see [AdService], which
/// switches on `kReleaseMode`).
class AdConstants {
  // ── OFFICIAL GOOGLE TEST ad unit IDs (used in debug builds) ─────────
  // Keep debug builds on these sample IDs to avoid invalid traffic against
  // your real AdMob account while testing on emulators/devices.
  static const String testBannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
  static const String testRewardedId = 'ca-app-pub-3940256099942544/5224354917';

  // ── PRODUCTION Android ad unit IDs (used in release builds) ─────────
  static const String prodBannerIdAndroid =
      'ca-app-pub-1170851332113980/6190263855';
  static const String prodInterstitialIdAndroid =
      'ca-app-pub-1170851332113980/4354438009';
  static const String prodRewardedIdAndroid =
      'ca-app-pub-1170851332113980/5513177241';

  // ── iOS production ad unit IDs ─────────────────────────────────────
  // No Jungle Runner iOS AdMob units have been provided yet. These fallback
  // to official Google test IDs so a future iOS release cannot accidentally
  // ship Android ad unit IDs.
  static const String prodBannerIdIOS = testBannerId;
  static const String prodInterstitialIdIOS = testInterstitialId;
  static const String prodRewardedIdIOS = testRewardedId;
}

/// Google Play Billing product ids and local reward mapping.
///
/// Start with one consumable coin pack. Future store items (larger coin packs,
/// direct-sell skins, bundles, remove-ads) should be added here so the billing
/// service stays reusable and product ids remain centralized.
class PurchaseConstants {
  static const String smallCoinPackId = 'coins_small_5000';

  static const Set<String> productIds = {
    smallCoinPackId,
  };

  static const Map<String, int> coinPackRewards = {
    smallCoinPackId: 5000,
  };
}

/// Storage keys for SharedPreferences
class StorageKeys {
  static const String highScore = 'high_score';
  static const String totalCoins = 'total_coins';
  static const String unlockedSkins = 'unlocked_skins';
  static const String selectedSkin = 'selected_skin';
  static const String deathCount = 'death_count';
  static const String lastDailyReward = 'last_daily_reward';
  static const String soundEnabled = 'sound_enabled';
  static const String hapticsEnabled = 'haptics_enabled';
  static const String activeMissions = 'active_missions';
  static const String shieldLevel = 'shield_level';
  static const String magnetLevel = 'magnet_level';
  static const String doubleCoins = 'double_coins_purchased';
  static const String completedMissionsCount = 'completed_missions_count';
  static const String processedPurchaseIds = 'processed_purchase_ids';

  // Daily Challenge (fully offline; computed from local calendar date)
  static const String dailyChallengeBestPrefix = 'daily_challenge_best_';
  static const String dailyChallengeAttemptsPrefix = 'daily_challenge_attempts_';
  static const String dailyChallengeLastPlayed = 'daily_challenge_last_played';
  static const String dailyChallengeStreak = 'daily_challenge_streak';
}
