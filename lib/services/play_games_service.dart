import 'dart:async';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:games_services/games_services.dart';
import '../utils/constants.dart';

class PlayGamesService {
  static final PlayGamesService _instance = PlayGamesService._internal();
  static PlayGamesService get instance => _instance;
  
  PlayGamesService._internal();

  PlayerData? _player;
  StreamSubscription? _playerSubscription;
  bool _isInitialized = false;

  /// Initialize the service and attempt silent sign-in
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      debugPrint('[PlayGames] Initializing Play Games Services...');
      
      // Listen to player state changes
      _playerSubscription = GameAuth.player.listen(
        (PlayerData? player) {
          _player = player;
          debugPrint('[PlayGames] Player state changed: ${player?.displayName ?? 'NOT SIGNED IN'}');
        },
        onError: (error) {
          debugPrint('[PlayGames] Player stream error: $error');
        },
      );

      // Attempt silent sign-in
      debugPrint('[PlayGames] Attempting sign-in...');
      final result = await GameAuth.signIn();
      debugPrint('[PlayGames] Sign-in result: $result');
      _isInitialized = true;
      debugPrint('[PlayGames] Initialized successfully. isSignedIn=$isSignedIn, player=${_player?.displayName}');
    } catch (e, stack) {
      debugPrint('[PlayGames] Initialization FAILED: $e');
      debugPrint('[PlayGames] Stack: $stack');
      // Don't throw - game should work without Play Games
      _isInitialized = true; // Mark as initialized even if sign-in failed
    }
  }

  /// Submit a score to the leaderboard
  Future<void> submitScore(int score) async {
    try {
      // Lazily initialize if startup deferred sign-in or it hasn't run yet,
      // so a fast first run still has a chance to submit.
      if (!_isInitialized) {
        await init();
      }

      if (!isSignedIn) {
        debugPrint('[PlayGames] Not signed in, skipping score submission');
        return;
      }

      await Leaderboards.submitScore(
        score: Score(
          androidLeaderboardID: GameConstants.androidLeaderboardId,
          value: score,
        ),
      );
      debugPrint('[PlayGames] Score submitted: $score');
    } catch (e) {
      debugPrint('[PlayGames] Failed to submit score: $e');
    }
  }

  /// Show the native leaderboard UI
  /// Returns a status string for UI feedback
  Future<String?> showLeaderboard() async {
    try {
      debugPrint('[PlayGames] showLeaderboard() called. isInitialized=$_isInitialized, isSignedIn=$isSignedIn');
      
      if (!_isInitialized) {
        debugPrint('[PlayGames] Not initialized, calling init...');
        await init();
      }

      // If not signed in, try signing in first
      if (!isSignedIn) {
        debugPrint('[PlayGames] Not signed in, attempting sign-in...');
        try {
          final result = await GameAuth.signIn();
          debugPrint('[PlayGames] Sign-in result: $result');
          // Wait briefly for the stream to update
          await Future.delayed(const Duration(milliseconds: 500));
          debugPrint('[PlayGames] After sign-in wait, isSignedIn=$isSignedIn, player=${_player?.displayName}');
        } catch (e) {
          debugPrint('[PlayGames] Sign-in attempt FAILED: $e');
          return 'Sign in to Google Play Games to view leaderboards';
        }
      }

      if (!isSignedIn) {
        debugPrint('[PlayGames] Still not signed in after attempt');
        return 'Could not sign in to Google Play Games';
      }

      debugPrint('[PlayGames] Opening leaderboard with ID: ${GameConstants.androidLeaderboardId}');
      await Leaderboards.showLeaderboards(
        androidLeaderboardID: GameConstants.androidLeaderboardId,
      );
      debugPrint('[PlayGames] Leaderboard opened successfully');
      return null; // success
    } catch (e) {
      debugPrint('[PlayGames] Failed to show leaderboard: $e');
      return 'Could not open leaderboard: $e';
    }
  }

  /// Check if player is currently signed in
  bool get isSignedIn => _player != null;

  // ── Achievements ──────────────────────────────────────────────
  // IDs must match Google Play Console → Play Games Services → Achievements.
  // Placeholders until Jorge creates the achievements in Play Console;
  // unlock calls silently no-op when the ID doesn't exist.

  /// Unlock an achievement by its Play Games ID (if signed in).
  Future<void> unlockAchievement(String androidId) async {
    if (androidId.isEmpty) return;
    try {
      if (!_isInitialized) await init();
      if (!isSignedIn) return;

      await Achievements.unlock(
        achievement: Achievement(androidID: androidId),
      );
      debugPrint('[PlayGames] Achievement unlocked: $androidId');
    } catch (e) {
      debugPrint('[PlayGames] Failed to unlock $androidId: $e');
    }
  }

  /// Show the native achievements screen. Returns error string or null on success.
  Future<String?> showAchievements() async {
    try {
      if (!_isInitialized) await init();
      if (!isSignedIn) {
        try {
          await GameAuth.signIn();
          await Future.delayed(const Duration(milliseconds: 500));
        } catch (_) {
          return 'Sign in to Google Play Games to view achievements';
        }
      }
      await Achievements.showAchievements();
      return null;
    } catch (e) {
      return 'Could not open achievements: $e';
    }
  }

  /// Get the player's display name if signed in
  String? get playerName => _player?.displayName;

  /// Dispose of resources
  void dispose() {
    _playerSubscription?.cancel();
    _playerSubscription = null;
    _player = null;
    _isInitialized = false;
  }
}