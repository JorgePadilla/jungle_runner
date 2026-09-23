import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../game/config/game_config.dart';

/// Service to handle persistent storage using SharedPreferences
class StorageService {
  static StorageService? _instance;
  static SharedPreferences? _prefs;

  StorageService._internal();

  static Future<StorageService> getInstance() async {
    if (_instance == null) {
      _instance = StorageService._internal();
      _prefs = await SharedPreferences.getInstance();
    }
    return _instance!;
  }

  // High Score
  Future<int> getHighScore() async {
    return _prefs?.getInt(StorageKeys.highScore) ?? 0;
  }

  Future<void> setHighScore(int score) async {
    await _prefs?.setInt(StorageKeys.highScore, score);
  }

  // Total Coins
  Future<int> getTotalCoins() async {
    return _prefs?.getInt(StorageKeys.totalCoins) ?? 0;
  }

  Future<void> setTotalCoins(int coins) async {
    await _prefs?.setInt(StorageKeys.totalCoins, coins);
  }

  Future<void> addCoins(int coins) async {
    final current = await getTotalCoins();
    await setTotalCoins(current + coins);
  }

  Future<bool> spendCoins(int amount) async {
    final current = await getTotalCoins();
    if (current >= amount) {
      await setTotalCoins(current - amount);
      return true;
    }
    return false;
  }

  // Processed purchases (prevents double-awarding consumable IAPs)
  Future<List<String>> getProcessedPurchaseIds() async {
    return _prefs?.getStringList(StorageKeys.processedPurchaseIds) ?? [];
  }

  Future<void> setProcessedPurchaseIds(List<String> purchaseIds) async {
    await _prefs?.setStringList(StorageKeys.processedPurchaseIds, purchaseIds);
  }

  // Unlocked Skins
  Future<List<String>> getUnlockedSkins() async {
    final skins = _prefs?.getStringList(StorageKeys.unlockedSkins);
    return skins ?? ['default']; // Default skin is always unlocked
  }

  Future<void> unlockSkin(String skinId) async {
    final unlockedSkins = await getUnlockedSkins();
    if (!unlockedSkins.contains(skinId)) {
      unlockedSkins.add(skinId);
      await _prefs?.setStringList(StorageKeys.unlockedSkins, unlockedSkins);
    }
  }

  // Selected Skin
  Future<String> getSelectedSkin() async {
    return _prefs?.getString(StorageKeys.selectedSkin) ?? 'default';
  }

  Future<void> setSelectedSkin(String skinId) async {
    await _prefs?.setString(StorageKeys.selectedSkin, skinId);
  }

  // Death Count (for ad frequency)
  Future<int> getDeathCount() async {
    return _prefs?.getInt(StorageKeys.deathCount) ?? 0;
  }

  Future<void> incrementDeathCount() async {
    final current = await getDeathCount();
    await _prefs?.setInt(StorageKeys.deathCount, current + 1);
  }

  Future<void> resetDeathCount() async {
    await _prefs?.setInt(StorageKeys.deathCount, 0);
  }

  // Daily Reward
  Future<DateTime?> getLastDailyReward() async {
    final timestamp = _prefs?.getInt(StorageKeys.lastDailyReward);
    if (timestamp != null) {
      return DateTime.fromMillisecondsSinceEpoch(timestamp);
    }
    return null;
  }

  Future<void> setLastDailyReward(DateTime date) async {
    await _prefs?.setInt(
      StorageKeys.lastDailyReward,
      date.millisecondsSinceEpoch,
    );
  }

  Future<bool> canClaimDailyReward() async {
    final lastReward = await getLastDailyReward();
    if (lastReward == null) return true;

    final now = DateTime.now();
    final difference = now.difference(lastReward);
    return difference.inHours >= 24;
  }

  Future<int> getDailyRewardStreak() async {
    final lastReward = await getLastDailyReward();
    if (lastReward == null) return 0;

    final now = DateTime.now();
    final daysSinceLastReward = now.difference(lastReward).inDays;

    if (daysSinceLastReward == 1) {
      // Continue streak
      return _prefs?.getInt('daily_streak') ?? 0;
    } else if (daysSinceLastReward == 0) {
      // Same day
      return _prefs?.getInt('daily_streak') ?? 0;
    } else {
      // Streak broken
      return 0;
    }
  }

  Future<void> claimDailyReward() async {
    final streak = await getDailyRewardStreak();
    final rewardIndex = streak % GameConfig.dailyRewards.length;
    final reward = GameConfig.dailyRewards[rewardIndex];

    await addCoins(reward);
    await setLastDailyReward(DateTime.now());
    await _prefs?.setInt('daily_streak', streak + 1);
  }

  // Sound Settings
  Future<bool> getSoundEnabled() async {
    return _prefs?.getBool(StorageKeys.soundEnabled) ?? true;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    await _prefs?.setBool(StorageKeys.soundEnabled, enabled);
  }

  // Haptic Settings
  Future<bool> getHapticsEnabled() async {
    return _prefs?.getBool(StorageKeys.hapticsEnabled) ?? true;
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    await _prefs?.setBool(StorageKeys.hapticsEnabled, enabled);
  }

  // Power-up Levels
  Future<int> getShieldLevel() async {
    return _prefs?.getInt(StorageKeys.shieldLevel) ?? 1;
  }

  Future<void> setShieldLevel(int level) async {
    await _prefs?.setInt(StorageKeys.shieldLevel, level);
  }

  Future<int> getMagnetLevel() async {
    return _prefs?.getInt(StorageKeys.magnetLevel) ?? 1;
  }

  Future<void> setMagnetLevel(int level) async {
    await _prefs?.setInt(StorageKeys.magnetLevel, level);
  }

  // Boosters
  Future<bool> isDoubleCoinsPurchased() async {
    return _prefs?.getBool(StorageKeys.doubleCoins) ?? false;
  }

  Future<void> setDoubleCoinsPurchased(bool purchased) async {
    await _prefs?.setBool(StorageKeys.doubleCoins, purchased);
  }

  // Tutorial Settings
  Future<bool> hasSeenTutorial() async {
    return _prefs?.getBool('has_seen_tutorial') ?? false;
  }

  Future<void> setTutorialSeen(bool seen) async {
    await _prefs?.setBool('has_seen_tutorial', seen);
  }

  // === Score History ===

  /// Save a completed run to history
  Future<void> addRunToHistory({
    required int score,
    required int coins,
    required int shields,
    required int magnets,
    required int slides,
    required int jumps,
    bool replaceLatest = false,
  }) async {
    final history = _prefs?.getStringList('run_history') ?? [];
    final now = DateTime.now().millisecondsSinceEpoch;

    // A revived run that ends again replaces its earlier entry, and its
    // earlier values are backed out of the lifetime totals so the run is
    // counted exactly once.
    var runsDelta = 1;
    var prev = const [0, 0, 0, 0, 0, 0, 0];
    if (replaceLatest && history.isNotEmpty) {
      final parts = history.removeAt(0).split('|');
      prev = List.generate(
        7,
        (i) => i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0,
      );
      runsDelta = 0;
    }

    // Store as "timestamp|score|coins|shields|magnets|slides|jumps"
    history.insert(0, '$now|$score|$coins|$shields|$magnets|$slides|$jumps');
    // Keep last 100 runs
    if (history.length > 100) history.removeRange(100, history.length);
    await _prefs?.setStringList('run_history', history);

    // Update lifetime stats
    final totalRuns = (_prefs?.getInt('total_runs') ?? 0) + runsDelta;
    final totalDistance =
        (_prefs?.getInt('total_distance') ?? 0) + score - prev[1];
    final totalCoinsEarned =
        (_prefs?.getInt('total_coins_earned') ?? 0) + coins - prev[2];
    final totalJumps = (_prefs?.getInt('total_jumps') ?? 0) + jumps - prev[6];
    final totalSlides =
        (_prefs?.getInt('total_slides') ?? 0) + slides - prev[5];
    await _prefs?.setInt('total_runs', totalRuns);
    await _prefs?.setInt('total_distance', totalDistance);
    await _prefs?.setInt('total_coins_earned', totalCoinsEarned);
    await _prefs?.setInt('total_jumps', totalJumps);
    await _prefs?.setInt('total_slides', totalSlides);
  }

  /// Get run history as list of maps
  Future<List<Map<String, dynamic>>> getRunHistory({int limit = 50}) async {
    final history = _prefs?.getStringList('run_history') ?? [];
    final runs = <Map<String, dynamic>>[];
    for (final entry in history.take(limit)) {
      final parts = entry.split('|');
      if (parts.length >= 3) {
        runs.add({
          'date': DateTime.fromMillisecondsSinceEpoch(int.parse(parts[0])),
          'score': int.parse(parts[1]),
          'coins': int.parse(parts[2]),
          'shields': parts.length > 3 ? int.parse(parts[3]) : 0,
          'magnets': parts.length > 4 ? int.parse(parts[4]) : 0,
          'slides': parts.length > 5 ? int.parse(parts[5]) : 0,
          'jumps': parts.length > 6 ? int.parse(parts[6]) : 0,
        });
      }
    }
    return runs;
  }

  /// Get lifetime stats
  Future<Map<String, int>> getLifetimeStats() async {
    return {
      'totalRuns': _prefs?.getInt('total_runs') ?? 0,
      'totalDistance': _prefs?.getInt('total_distance') ?? 0,
      'totalCoinsEarned': _prefs?.getInt('total_coins_earned') ?? 0,
      'totalJumps': _prefs?.getInt('total_jumps') ?? 0,
      'totalSlides': _prefs?.getInt('total_slides') ?? 0,
      'highScore': _prefs?.getInt(StorageKeys.highScore) ?? 0,
    };
  }

  // === Daily Challenge (offline) ===

  Future<int> getDailyChallengeBest(String challengeId) async {
    return _prefs?.getInt(
          '${StorageKeys.dailyChallengeBestPrefix}$challengeId',
        ) ??
        0;
  }

  Future<void> setDailyChallengeBest(String challengeId, int score) async {
    await _prefs?.setInt(
      '${StorageKeys.dailyChallengeBestPrefix}$challengeId',
      score,
    );
  }

  Future<int> getDailyChallengeAttempts(String challengeId) async {
    return _prefs?.getInt(
          '${StorageKeys.dailyChallengeAttemptsPrefix}$challengeId',
        ) ??
        0;
  }

  Future<void> incrementDailyChallengeAttempts(String challengeId) async {
    final current = await getDailyChallengeAttempts(challengeId);
    await _prefs?.setInt(
      '${StorageKeys.dailyChallengeAttemptsPrefix}$challengeId',
      current + 1,
    );
  }

  Future<int> getDailyChallengeStreak() async {
    return _prefs?.getInt(StorageKeys.dailyChallengeStreak) ?? 0;
  }

  /// Records a completed daily challenge run. Updates daily best, attempt count,
  /// and the streak. [yesterdayId] is the previous day's challenge id, passed in
  /// by the caller to avoid coupling this service to the DailyChallenge model.
  Future<void> recordDailyChallengeCompleted(
    String challengeId,
    int score,
    String yesterdayId, {
    bool countAttempt = true,
  }) async {
    final currentBest = await getDailyChallengeBest(challengeId);
    if (score > currentBest) {
      await setDailyChallengeBest(challengeId, score);
    }

    if (countAttempt) await incrementDailyChallengeAttempts(challengeId);

    final lastPlayed = _prefs?.getString(StorageKeys.dailyChallengeLastPlayed);
    if (lastPlayed != challengeId) {
      final oldStreak = await getDailyChallengeStreak();
      final newStreak = lastPlayed == yesterdayId ? oldStreak + 1 : 1;
      await _prefs?.setInt(StorageKeys.dailyChallengeStreak, newStreak);
      await _prefs?.setString(
        StorageKeys.dailyChallengeLastPlayed,
        challengeId,
      );
    }
  }

  // Clear all data (for testing)
  Future<void> clearAll() async {
    await _prefs?.clear();
  }
}
