import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Singleton audio manager for handling all game sounds and music
class AudioManager {
  // Singleton instance
  static final AudioManager instance = AudioManager._();
  AudioManager._();
  
  bool _soundEnabled = true;
  bool _musicEnabled = true;
  
  // Audio file paths
  static const String _jumpSound = 'sfx/jump.wav';
  static const String _coinSound = 'sfx/coin.wav';
  static const String _deathSound = 'sfx/death.wav';
  static const String _powerUpSound = 'sfx/powerup.wav';
  static const String _buttonSound = 'sfx/button.wav';
  static const String _slideSound = 'sfx/slide.wav';
  static const String _doubleJumpSound = 'sfx/double_jump.wav';
  static const String _nearMissSound = 'sfx/near_miss.wav';
  static const String _milestoneSound = 'sfx/milestone.wav';
  static const String _missionSound = 'sfx/mission.wav';
  static const String _reviveSound = 'sfx/revive.wav';
  static const String _gameMusic = 'music/jungle_theme.mp3';
  static const String _menuMusic = 'music/jungle_groove.mp3';
  
  // Cache for preloaded sounds
  final Set<String> _preloadedSounds = {};
  bool _isInitialized = false;
  bool _isMusicPlaying = false;
  String? _currentTrack;

  // Guards async BGM starts against stale completions. FlameAudio.bgm.play()
  // returns a Future; if Game Over stops music while an earlier play request is
  // still resolving, that stale request must not mark music as playing again.
  int _musicRequestToken = 0;

  // Track active one-shot SFX players so Game Over can stop any lingering
  // gameplay sounds before showing the results overlay.
  final Set<AudioPlayer> _activeSfxPlayers = {};
  int _sfxRequestToken = 0;

  /// Initialize audio manager and preload sounds
  Future<void> init() async {
    if (_isInitialized) return;
    
    try {
      // Preload sound effects
      await _preloadSound(_jumpSound);
      await _preloadSound(_coinSound);
      await _preloadSound(_deathSound);
      await _preloadSound(_powerUpSound);
      await _preloadSound(_buttonSound);
      await _preloadSound(_slideSound);
      await _preloadSound(_doubleJumpSound);
      await _preloadSound(_nearMissSound);
      await _preloadSound(_milestoneSound);
      await _preloadSound(_missionSound);
      await _preloadSound(_reviveSound);
      
      _isInitialized = true;
      debugPrint('AudioManager: Successfully initialized');
    } catch (e) {
      debugPrint('AudioManager: Failed to initialize some sounds: $e');
      _isInitialized = true; // Still mark as initialized to prevent infinite retries
    }
  }
  
  /// Preload a sound file
  Future<void> _preloadSound(String path) async {
    try {
      await FlameAudio.audioCache.load(path);
      _preloadedSounds.add(path);
      debugPrint('AudioManager: Preloaded $path');
    } catch (e) {
      debugPrint('AudioManager: Warning - Failed to preload $path: $e');
    }
  }
  
  /// Play sound effect with error handling
  void _playSound(String path) {
    if (!_soundEnabled || !_isInitialized) return;

    final requestToken = _sfxRequestToken;

    unawaited(
      FlameAudio.play(path, volume: 0.7).then((player) {
        if (requestToken != _sfxRequestToken) {
          unawaited(_stopAndDisposePlayer(player));
          return;
        }

        _activeSfxPlayers.add(player);
        late final StreamSubscription<void> completionSubscription;
        completionSubscription = player.onPlayerComplete.listen(
          (_) {
            _activeSfxPlayers.remove(player);
            unawaited(completionSubscription.cancel());
            unawaited(_disposePlayer(player));
          },
          onDone: () {
            _activeSfxPlayers.remove(player);
            unawaited(completionSubscription.cancel());
          },
          onError: (Object error) {
            _activeSfxPlayers.remove(player);
            unawaited(completionSubscription.cancel());
            debugPrint('AudioManager: Warning - SFX completion failed: $error');
          },
        );
      }).catchError((Object error) {
        debugPrint('AudioManager: Warning - Failed to play $path: $error');
      }),
    );
  }

  /// Play jump sound
  void playJump() {
    _playSound(_jumpSound);
  }

  /// Play coin collection sound
  void playCoinCollect() {
    _playSound(_coinSound);
  }

  /// Play death sound
  void playDeath() {
    _playSound(_deathSound);
  }

  /// Play power-up collection sound
  void playPowerUp() {
    _playSound(_powerUpSound);
  }

  /// Play button tap sound
  void playButtonTap() {
    _playSound(_buttonSound);
  }

  /// Play slide whoosh
  void playSlide() {
    _playSound(_slideSound);
  }

  /// Play double-jump chirp
  void playDoubleJump() {
    _playSound(_doubleJumpSound);
  }

  /// Play near-miss swish
  void playNearMiss() {
    _playSound(_nearMissSound);
  }

  /// Play milestone arpeggio
  void playMilestone() {
    _playSound(_milestoneSound);
  }

  /// Play mission-complete jingle
  void playMissionComplete() {
    _playSound(_missionSound);
  }

  /// Play revive shimmer
  void playRevive() {
    _playSound(_reviveSound);
  }

  /// Play a specific music track (stops current if different)
  Future<void> _playTrack(String track, {double volume = 0.3}) async {
    if (!_musicEnabled) return;

    // If already playing this track, don't restart.
    if (_isMusicPlaying && _currentTrack == track) return;

    final requestToken = ++_musicRequestToken;

    // Stop current track before switching.
    if (_isMusicPlaying) {
      try {
        FlameAudio.bgm.stop();
      } catch (_) {}
      _isMusicPlaying = false;
      _currentTrack = null;
    }

    try {
      await FlameAudio.bgm.play(track, volume: volume);

      // A newer start/stop request happened while this async play was waiting.
      // Stop immediately so stale startup cannot leak music onto Game Over.
      if (requestToken != _musicRequestToken || !_musicEnabled) {
        FlameAudio.bgm.stop();
        debugPrint('AudioManager: Ignored stale music start for $track');
        return;
      }

      _isMusicPlaying = true;
      _currentTrack = track;
      debugPrint('AudioManager: Playing $track');
    } catch (e) {
      debugPrint('AudioManager: Warning - Failed to play $track: $e');
    }
  }

  /// Start gameplay background music
  Future<void> startBackgroundMusic() async {
    await _playTrack(_gameMusic, volume: 0.3);
  }

  /// Start menu background music (lighter groove)
  Future<void> startMenuMusic() async {
    await _playTrack(_menuMusic, volume: 0.25);
  }

  /// Stop background music and invalidate any in-flight async start.
  void stopBackgroundMusic() {
    _musicRequestToken++;
    _isMusicPlaying = false;
    _currentTrack = null;

    try {
      FlameAudio.bgm.stop();
      debugPrint('AudioManager: Stopped background music');
    } catch (e) {
      debugPrint('AudioManager: Warning - Failed to stop background music: $e');
    }
  }

  /// Stop all active one-shot sound effects and invalidate in-flight starts.
  void stopSoundEffects() {
    _sfxRequestToken++;

    for (final player in List<AudioPlayer>.from(_activeSfxPlayers)) {
      unawaited(_stopAndDisposePlayer(player));
    }
    _activeSfxPlayers.clear();
    debugPrint('AudioManager: Stopped sound effects');
  }

  Future<void> _stopAndDisposePlayer(AudioPlayer player) async {
    try {
      await player.stop();
    } catch (e) {
      debugPrint('AudioManager: Warning - Failed to stop SFX player: $e');
    }
    await _disposePlayer(player);
  }

  Future<void> _disposePlayer(AudioPlayer player) async {
    try {
      await player.dispose();
    } catch (e) {
      debugPrint('AudioManager: Warning - Failed to dispose SFX player: $e');
    }
  }

  /// Stop every gameplay audio source controlled by this manager.
  void stopGameplayAudio() {
    stopBackgroundMusic();
    stopSoundEffects();
  }

  /// Pause background music
  void pauseBackgroundMusic() {
    try {
      FlameAudio.bgm.pause();
      debugPrint('AudioManager: Paused background music');
    } catch (e) {
      debugPrint('AudioManager: Warning - Failed to pause background music: $e');
    }
  }

  /// Resume background music
  void resumeBackgroundMusic() {
    if (_musicEnabled && _isMusicPlaying) {
      try {
        FlameAudio.bgm.resume();
        debugPrint('AudioManager: Resumed background music');
      } catch (e) {
        debugPrint('AudioManager: Warning - Failed to resume background music: $e');
      }
    }
  }

  /// Toggle sound effects on/off
  void toggleSound(bool enabled) {
    _soundEnabled = enabled;
    debugPrint('AudioManager: Sound effects ${enabled ? 'enabled' : 'disabled'}');
  }

  /// Toggle music on/off
  void toggleMusic(bool enabled) {
    _musicEnabled = enabled;
    
    if (enabled && !_isMusicPlaying) {
      startBackgroundMusic();
    } else if (!enabled && _isMusicPlaying) {
      stopBackgroundMusic();
    }
    
    debugPrint('AudioManager: Music ${enabled ? 'enabled' : 'disabled'}');
  }
  
  /// Set sound effects volume
  void setSoundVolume(double volume) {
    // Note: FlameAudio doesn't have a global volume control for SFX
    // Individual play calls can have volume set
    debugPrint('AudioManager: Sound volume set to ${(volume * 100).round()}%');
  }
  
  /// Set music volume
  void setMusicVolume(double volume) {
    try {
      if (_isMusicPlaying && _currentTrack != null) {
        // Stop and restart with new volume
        FlameAudio.bgm.stop();
        FlameAudio.bgm.play(_currentTrack!, volume: volume);
      }
      debugPrint('AudioManager: Music volume set to ${(volume * 100).round()}%');
    } catch (e) {
      debugPrint('AudioManager: Warning - Failed to set music volume: $e');
    }
  }

  /// Dispose audio resources
  void dispose() {
    try {
      stopBackgroundMusic();
      FlameAudio.audioCache.clearAll();
      _preloadedSounds.clear();
      _isInitialized = false;
      _isMusicPlaying = false;
      debugPrint('AudioManager: Disposed all resources');
    } catch (e) {
      debugPrint('AudioManager: Warning - Error during dispose: $e');
    }
  }
  
  // Getters
  bool get soundEnabled => _soundEnabled;
  bool get musicEnabled => _musicEnabled;
  bool get isInitialized => _isInitialized;
  bool get isMusicPlaying => _isMusicPlaying;
}