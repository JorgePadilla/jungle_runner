import 'dart:async';

import 'package:flame/camera.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'components/player.dart';
import 'components/ground.dart';
import 'components/parallax_bg.dart';
import 'components/coin.dart';
import 'components/powerup.dart';
import 'components/particles.dart';
import 'components/obstacle.dart';
import 'managers/obstacle_manager.dart';
import 'managers/difficulty_manager.dart';
import 'managers/audio_manager.dart';
import 'effects/screen_shake.dart';
import 'config/game_config.dart';
import '../services/storage_service.dart';
import '../services/play_games_service.dart';
import '../utils/constants.dart';
import '../models/game_run_mode.dart';
import '../models/daily_challenge.dart';

enum GameState { playing, paused, gameOver }

/// Main game class that handles game logic and state
class JungleRunnerGame extends FlameGame
    with HasKeyboardHandlerComponents, HasCollisionDetection {

  /// How this run was started (normal vs daily challenge).
  final GameRunMode runMode;

  JungleRunnerGame({this.runMode = const GameRunMode.normal()});

  /// Fill any sub-pixel viewport gaps with sky's top color instead of black
  @override
  Color backgroundColor() => const Color(0xFF191E50);

  // Game components
  late Player _player;
  late Ground _ground;
  late ParallaxBackground _background;
  late ObstacleManager _obstacleManager;
  late DifficultyManager _difficultyManager;
  late ScreenShakeEffect _screenShake;

  // Initialization flag
  bool _isLoaded = false;

  // Game state
  GameState _gameState = GameState.playing;
  int _coinsCollected = 0;
  bool _hapticsEnabled = true;
  int _currentRunCoins = 0;
  // Coins from this run already added to storage by an earlier death, so a
  // revive followed by another death only banks the newly collected coins.
  int _coinsBanked = 0;
  // Seconds actually spent running this run (excludes pauses/game over).
  double _runTime = 0;
  // True once this run has been revived; later deaths update the run's
  // records instead of logging a brand-new run.
  bool _isContinuedRun = false;
  int _highScore = 0;
  bool _highScoreBroken = false;
  String _selectedSkin = 'default';

  // Per-run stats for missions
  int _runShieldsUsed = 0;
  int _runMagnetsUsed = 0;
  int _runSlides = 0;
  int _runJumps = 0;

  // Power-up timers
  double _shieldTimer = 0;
  double _magnetTimer = 0;

  // Input handling
  double _lastTapTime = 0;

  // Near-miss tracking: obstacles whose trailing edge has passed the player
  final Set<Obstacle> _passedObstacles = {};
  int _nearMissCount = 0;

  // Particle effects
  double _dustParticleTimer = 0;
  static const double dustSpawnInterval = 0.1;

  // Callbacks for UI updates
  Function(int score, int coins)? onScoreChanged;
  Function()? onGameOver;
  Function()? onPause;
  Function()? onHighScoreBroken;

  /// Called on game over with per-run stats.
  /// (distance, coinsCollected, shieldsUsed, magnetsUsed, slides, jumps)
  Function(int distance, int coins, int shields, int magnets, int slides, int jumps)? onGameOverStats;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Set up fixed-resolution viewport so the 400x720 game world
    // scales properly to any device screen (portrait mode).
    camera.viewport = FixedResolutionViewport(
      resolution: Vector2(GameConfig.worldWidth, GameConfig.worldHeight),
    );

    // Initialize audio manager
    await AudioManager.instance.init();

    // Load player skin preference
    final storageService = await StorageService.getInstance();
    _selectedSkin = await storageService.getSelectedSkin();
    _coinsCollected = await storageService.getTotalCoins();
    _hapticsEnabled = await storageService.getHapticsEnabled();
    _highScore = await storageService.getHighScore();

    // Initialize game components
    await _initializeGame();

    // Start background music
    await AudioManager.instance.startBackgroundMusic();
  }

  Future<void> _initializeGame() async {
    // Create parallax background
    _background = ParallaxBackground();
    add(_background);

    // Create ground
    _ground = Ground();
    add(_ground);

    // Create player
    _player = Player(groundY: _ground.groundY);
    _player.setSkin(_selectedSkin);
    add(_player);

    // Create obstacle manager. Daily challenge runs use a deterministic seed
    // so every player gets the same route for a given calendar date.
    _obstacleManager = ObstacleManager(seed: runMode.seed);
    add(_obstacleManager);

    // Create difficulty manager
    _difficultyManager = DifficultyManager(
      onSpeedChanged: (speed) {
        _background.updateSpeed(speed);
        _ground.updateSpeed(speed);
        _obstacleManager.updateSpeed(speed);
      },
      onObstacleIntervalChanged: (interval) {
        _obstacleManager.updateSpawnInterval(interval);
      },
    );
    add(_difficultyManager);

    // Create screen shake effect
    _screenShake = ScreenShakeEffect();
    add(_screenShake);

    _isLoaded = true;
  }

  @override
  void render(Canvas canvas) {
    if (!_isLoaded) {
      super.render(canvas);
      return;
    }
    // Apply screen shake offset
    if (_screenShake.isShaking) {
      canvas.save();
      canvas.translate(_screenShake.shakeOffset.x, _screenShake.shakeOffset.y);
      super.render(canvas);
      canvas.restore();
    } else {
      super.render(canvas);
    }
  }

  @override
  void update(double dt) {
    if (!_isLoaded || _gameState != GameState.playing) return;

    super.update(dt);
    _runTime += dt;

    // Update power-up timers
    _updatePowerUpTimers(dt);

    // Check collisions
    _checkCollisions();

    // Apply magnet effect
    if (_player.hasMagnet) {
      _obstacleManager.applyMagnetEffect(
        _player.position,
        _player.magnetRange,
      );
    }

    // Spawn dust particles when player is running
    _updateDustParticles(dt);

    // Update UI
    onScoreChanged?.call(
      _difficultyManager.score,
      _coinsCollected + _currentRunCoins,
    );

    // Check for high score break
    if (!_highScoreBroken && _difficultyManager.score > _highScore && _difficultyManager.score > 0) {
      _highScoreBroken = true;
      _onHighScoreBroken();
    }
  }

  void _onHighScoreBroken() {
    // Visual feedback for breaking high score
    _vibrate(() => HapticFeedback.mediumImpact());
    onHighScoreBroken?.call();
  }

  void _updatePowerUpTimers(double dt) {
    if (_shieldTimer > 0) {
      _shieldTimer -= dt;
      if (_shieldTimer <= 0 && _player.hasShield) {
        // Shield expired - handled by player component
      }
    }

    if (_magnetTimer > 0) {
      _magnetTimer -= dt;
      if (_magnetTimer <= 0 && _player.hasMagnet) {
        // Magnet expired - handled by player component
      }
    }
  }

  void _updateDustParticles(double dt) {
    // Only spawn dust when player is running (on ground)
    if (_player.state == PlayerState.running) {
      _dustParticleTimer += dt;

      if (_dustParticleTimer >= dustSpawnInterval) {
        _dustParticleTimer = 0;

        // Spawn dust particles at player's feet
        final dustPosition = Vector2(
          _player.position.x - 10, // Behind the player
          _player.position.y + _player.size.y / 2, // At player's feet
        );

        final dustParticles = ParticleSpawner.spawnRunDust(dustPosition);
        for (final particle in dustParticles) {
          add(particle);
        }
      }
    }
  }

  void _checkCollisions() {
    final playerBounds = _player.bounds;

    // Check obstacle collisions (skip during transition invincibility)
    if (!_player.isInvincible &&
        _obstacleManager.checkObstacleCollision(playerBounds, _player.hasShield)) {
      _gameOver();
      return;
    }

    // Check coin collisions
    final collectedCoins = _obstacleManager.checkCoinCollisions(playerBounds);
    for (final coin in collectedCoins) {
      _collectCoin(coin);
    }

    // Check power-up collisions
    final collectedPowerUps = _obstacleManager.checkPowerUpCollisions(playerBounds);
    for (final powerUp in collectedPowerUps) {
      _collectPowerUp(powerUp);
    }

    _checkNearMisses(playerBounds);
  }

  /// Reward the player for clearing an obstacle closely (near-miss bonus).
  /// Fires when an obstacle's trailing edge passes the player's leading edge
  /// and the vertical clearance at that moment was tight but safe.
  void _checkNearMisses(Rect playerBounds) {
    for (final obstacle in _obstacleManager.obstacles) {
      if (_passedObstacles.contains(obstacle)) continue;

      // Trailing edge of obstacle passed player's leading edge?
      final obstacleRight = obstacle.position.x + obstacle.size.x;
      final playerLeft = playerBounds.left;
      if (obstacleRight < playerLeft) {
        _passedObstacles.add(obstacle);
        continue;
      }

      // Overlapping horizontally right now — measure clearance once the
      // obstacle starts passing. Only evaluate when trailing edge is within
      // the player's horizontal span (the moment of truth).
      if (obstacleRight >= playerLeft && obstacle.position.x <= playerBounds.right) {
        // Skip obstacles already flagged as passed
        if (_passedObstacles.contains(obstacle)) continue;
        // Mark so we only score it when fully behind
        continue;
      }

      // Fully passed — compute how close we were during pass using
      // current vertical gap between hitboxes.
      _passedObstacles.add(obstacle);

      // Vertical gap between player and obstacle bounds.
      final oB = obstacle.bounds;
      double gap;
      if (playerBounds.top >= oB.bottom) {
        gap = playerBounds.top - oB.bottom; // player above obstacle
      } else if (playerBounds.bottom <= oB.top) {
        gap = oB.top - playerBounds.bottom; // player below obstacle (slide)
      } else {
        gap = double.infinity; // overlapping vertically = shouldn't happen post-collision
      }

      if (!gap.isFinite) continue;
      const nearMissThreshold = GameConfig.nearMissGap;
      if (gap <= nearMissThreshold) {
        _registerNearMiss(Vector2(playerBounds.left, playerBounds.center.dy));
      }
    }
  }

  void _registerNearMiss(Vector2 position) {
    _nearMissCount++;
    _difficultyManager.addBonusScore(GameConfig.nearMissBonus);
    AudioManager.instance.playNearMiss();
    _vibrate(() => HapticFeedback.lightImpact());

    // "Daredevil" achievement on first near-miss
    if (_nearMissCount == 1) {
      unawaited(PlayGamesService.instance
          .unlockAchievement(GameConstants.achievementNearMiss));
    }

    final particles = <NearMissParticle>[
      NearMissParticle(position: position),
      NearMissParticle(position: position + Vector2(8, -6)),
      NearMissParticle(position: position + Vector2(-4, -12)),
    ];
    for (final p in particles) {
      add(p);
    }
  }

  void _collectCoin(Coin coin) {
    _currentRunCoins += coin.coinValue;
    _vibrate(() => HapticFeedback.lightImpact());

    // Play coin collection sound
    AudioManager.instance.playCoinCollect();

    // Spawn coin collection particles
    final coinParticles = ParticleSpawner.spawnCoinCollect(coin.position);
    for (final particle in coinParticles) {
      add(particle);
    }
  }

  void _collectPowerUp(PowerUp powerUp) {
    _vibrate(() => HapticFeedback.mediumImpact());

    // Play power-up collection sound
    AudioManager.instance.playPowerUp();

    // Spawn power-up particles
    final isShield = powerUp.type == PowerUpType.shield;
    final powerUpParticles = ParticleSpawner.spawnPowerUpBurst(powerUp.position, isShield);
    for (final particle in powerUpParticles) {
      add(particle);
    }

    switch (powerUp.type) {
      case PowerUpType.shield:
        _player.activateShield(powerUp.getDuration());
        _shieldTimer = powerUp.getDuration();
        _runShieldsUsed++;
        break;

      case PowerUpType.magnet:
        _player.activateMagnet(powerUp.getDuration());
        _magnetTimer = powerUp.getDuration();
        _runMagnetsUsed++;
        break;
    }
  }

  Future<void> _gameOver() async {
    _gameState = GameState.gameOver;
    _vibrate(() => HapticFeedback.heavyImpact());

    // Snapshot the completed run once. Use this same value for local stats,
    // missions, Game Over UI, and remote leaderboard submission so all surfaces
    // agree on the final run distance.
    final finalScore = _difficultyManager.score;
    final finalCoins = _currentRunCoins;
    final finalShields = _runShieldsUsed;
    final finalMagnets = _runMagnetsUsed;
    final finalSlides = _runSlides;
    final finalJumps = _runJumps;

    // Pause the engine to freeze the game state
    pauseEngine();

    // Stop any gameplay audio immediately. This silences lingering music/SFX
    // before the Game Over overlay appears; the death sting is played after.
    AudioManager.instance.stopGameplayAudio();

    // Play death sound
    AudioManager.instance.playDeath();

    // Double-stop music after a brief delay (Flame audio can be unreliable)
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_gameState == GameState.gameOver) {
        AudioManager.instance.stopBackgroundMusic();
      }
    });

    // Trigger screen shake
    _screenShake.triggerShake(8.0, 0.5);

    // Spawn death explosion particles
    final deathParticles = ParticleSpawner.spawnDeathExplosion(_player.position);
    for (final particle in deathParticles) {
      add(particle);
    }

    // Save local stats before showing Game Over UI / allowing navigation away.
    // This guarantees the Dashboard sees the completed run immediately after
    // the player returns to the menu, instead of racing an async write.
    await _saveGameData(
      score: finalScore,
      coins: finalCoins,
      shields: finalShields,
      magnets: finalMagnets,
      slides: finalSlides,
      jumps: finalJumps,
    );

    // Record daily challenge result locally (offline, no server).
    if (runMode.isDailyChallenge && runMode.challengeId != null) {
      final storageService = await StorageService.getInstance();
      final yesterdayId = DailyChallenge.forDate(
        DateTime.now().subtract(const Duration(days: 1)),
      ).id;
      await storageService.recordDailyChallengeCompleted(
        runMode.challengeId!,
        finalScore,
        yesterdayId,
        countAttempt: !_isContinuedRun,
      );
    }

    // Submit remote leaderboard score once, after local persistence succeeds.
    // Do not block the restart/menu loop on Play Games network/service latency.
    unawaited(PlayGamesService.instance.submitScore(finalScore));

    // Fire achievement unlocks (no-op with empty IDs / when not signed in).
    unawaited(_checkAchievements(finalScore));

    // Pause the engine after a short delay (let shake/particles play out)
    Future.delayed(const Duration(milliseconds: 600), () {
      if (_gameState == GameState.gameOver) {
        pauseEngine();
      }
    });

    // Notify UI only after local stats/history are persisted.
    onGameOverStats?.call(
      finalScore,
      finalCoins,
      finalShields,
      finalMagnets,
      finalSlides,
      finalJumps,
    );
    onGameOver?.call();
  }

  Future<void> _saveGameData({
    required int score,
    required int coins,
    required int shields,
    required int magnets,
    required int slides,
    required int jumps,
  }) async {
    final storageService = await StorageService.getInstance();

    // Add coins from current run (minus any banked before a revive)
    await storageService.addCoins(coins - _coinsBanked);
    _coinsBanked = coins;

    // Update high score
    final highScore = await storageService.getHighScore();
    if (score > highScore) {
      await storageService.setHighScore(score);
    }
    // Keep the in-memory best current so "NEW BEST!" on the next run (after
    // PLAY AGAIN) compares against this run, not the value from app launch.
    if (score > _highScore) _highScore = score;

    // Save run to history / lifetime Dashboard stats
    await storageService.addRunToHistory(
      score: score,
      coins: coins,
      shields: shields,
      magnets: magnets,
      slides: slides,
      jumps: jumps,
      replaceLatest: _isContinuedRun,
    );

    // Increment death count for ads
    await storageService.incrementDeathCount();
  }

  // --- Public input handlers (called from game_screen Listener) ---

  /// Fire achievement unlocks after a run completes.
  /// Empty achievement IDs no-op inside the service, so this is safe to run
  /// before the Play Console achievements are created.
  Future<void> _checkAchievements(int score) async {
    final pg = PlayGamesService.instance;

    await pg.unlockAchievement(GameConstants.achievementFirstRun);
    if (score >= 500) {
      await pg.unlockAchievement(GameConstants.achievementDistance500);
    }
    if (score >= 2000) {
      await pg.unlockAchievement(GameConstants.achievementDistance2000);
    }
    if (_coinsCollected >= 1000) {
      await pg.unlockAchievement(GameConstants.achievementCoins1000);
    }
  }

  /// Handle a tap (jump / double-jump)
  void handleTap() {
    if (!_isLoaded || _gameState != GameState.playing) return;

    final currentTime = DateTime.now().millisecondsSinceEpoch / 1000.0;

    if (currentTime - _lastTapTime < 0.3) {
      AudioManager.instance.playDoubleJump();
    } else {
      AudioManager.instance.playJump();
    }
    _player.requestJump();
    _vibrate(() => HapticFeedback.selectionClick());
    _runJumps++;
    _lastTapTime = currentTime;
  }

  /// Finger lift after a jump — enables variable jump height (jump-cut).
  void handleTapRelease() {
    _player.onTapReleased();
  }

  /// Handle swipe-down (slide)
  void handleSlide() {
    if (_gameState == GameState.playing) {
      if (_player.state == PlayerState.running && _player.state != PlayerState.sliding) {
        AudioManager.instance.playSlide();
      }
      _player.slide();
      _runSlides++;
    }
  }

  // Game control methods
  void pauseGame() {
    if (_gameState == GameState.playing) {
      _gameState = GameState.paused;
      pauseEngine();
      onPause?.call();
    }
  }

  void resumeGame() {
    if (_gameState == GameState.paused) {
      _gameState = GameState.playing;
      resumeEngine();
    }
  }

  void resetGame() {
    _gameState = GameState.playing;
    // The last run's coins (plus any 2X bonus) are already in storage;
    // refresh the cached total so the HUD doesn't show a stale balance.
    _coinsCollected += _currentRunCoins;
    unawaited(_refreshStoredCoins());
    _currentRunCoins = 0;
    _coinsBanked = 0;
    _runTime = 0;
    _isContinuedRun = false;
    _highScoreBroken = false;
    _shieldTimer = 0;
    _magnetTimer = 0;
    _dustParticleTimer = 0;
    _runShieldsUsed = 0;
    _runMagnetsUsed = 0;
    _runSlides = 0;
    _runJumps = 0;
    _passedObstacles.clear();
    _nearMissCount = 0;

    // Reset screen shake
    _screenShake.reset();

    // Reset difficulty
    _difficultyManager.reset();

    // Clear obstacles
    _obstacleManager.clearAll();

    // Reset player
    _player.setState(PlayerState.running);
    _player.position = Vector2(
      100,
      _ground.groundY - GameConfig.playerHeight,
    );

    // Resume engine and restart music
    resumeEngine();
    AudioManager.instance.startBackgroundMusic();
  }

  void continueGame(double continueFromDistance) {
    _isContinuedRun = true;
    // Set distance in difficulty manager
    _difficultyManager.setDistance(continueFromDistance);

    // Reset game state but maintain progress
    _gameState = GameState.playing;
    _shieldTimer = 0;
    _magnetTimer = 0;

    // Clear current obstacles but don't reset difficulty
    _obstacleManager.clearAll();

    // Reset player position
    _player.setState(PlayerState.running);
    _player.position = Vector2(
      100,
      _ground.groundY - GameConfig.playerHeight,
    );

    // Resume engine and restart music
    resumeEngine();
    AudioManager.instance.startBackgroundMusic();
  }

  Future<void> _refreshStoredCoins() async {
    final storageService = await StorageService.getInstance();
    _coinsCollected = await storageService.getTotalCoins();
  }

  // Getters for game state (safe before onLoad completes)
  GameState get gameState => _gameState;
  int get currentScore => _isLoaded ? _difficultyManager.score : 0;
  int get currentRunCoins => _currentRunCoins;
  int get totalCoins => _coinsCollected + _currentRunCoins;
  double get distanceTraveled => _isLoaded ? _difficultyManager.distanceTraveled : 0;
  bool get hasShield => _isLoaded ? _player.hasShield : false;
  bool get hasMagnet => _isLoaded ? _player.hasMagnet : false;
  double get shieldTimeRemaining => _shieldTimer;
  double get magnetTimeRemaining => _magnetTimer;
  String get difficultyLevel => _isLoaded ? _difficultyManager.getDifficultyDescription() : 'Easy';
  int get runShieldsUsed => _runShieldsUsed;
  int get runMagnetsUsed => _runMagnetsUsed;
  int get runSlides => _runSlides;
  int get runJumps => _runJumps;
  double get runTime => _runTime;
  bool get highScoreBroken => _highScoreBroken;

  // Legacy swipe handler (kept for compatibility)
  void handleSwipe(String direction) {
    if (direction == 'down') {
      handleSlide();
      _vibrate(() => HapticFeedback.selectionClick());
    }
  }

  void _vibrate(Future<void> Function() feedback) {
    if (_hapticsEnabled) {
      feedback();
    }
  }

  // Update skin
  Future<void> updatePlayerSkin(String skinId) async {
    _selectedSkin = skinId;
    _player.setSkin(skinId);

    final storageService = await StorageService.getInstance();
    await storageService.setSelectedSkin(skinId);
  }
}
