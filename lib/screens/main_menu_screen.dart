import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../utils/constants.dart';
import '../utils/page_transitions.dart';
import '../models/daily_challenge.dart';
import '../models/game_run_mode.dart';
import '../services/storage_service.dart';
import '../services/ad_service.dart';
import '../services/mission_service.dart';
import '../game/managers/audio_manager.dart';
import '../game/config/game_config.dart';
import '../widgets/glass_card.dart';
import '../widgets/animated_button.dart';
import '../widgets/character_preview.dart';
import 'game_screen.dart';
import 'shop_screen.dart';
import 'settings_screen.dart';
import 'daily_reward_screen.dart';
import 'missions_overlay.dart';
import 'dashboard_screen.dart';

/// Main menu screen with play button, shop, and daily rewards
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with TickerProviderStateMixin {
  late StorageService _storageService;
  late AnimationController _animationController;
  late AnimationController _characterController;
  late Animation<double> _titleAnimation;
  late Animation<Offset> _buttonAnimation;
  late Animation<double> _characterBounceAnimation;

  BannerAd? _bannerAd;
  int _totalCoins = 0;
  int _highScore = 0;
  bool _canClaimDailyReward = false;
  bool _hasMissionClaimable = false;
  bool _isLoading = true;
  bool _soundEnabled = true;
  bool _isNavigating = false;
  bool _isDialogOpen = false;
  String _selectedCharacter = 'default';
  DailyChallenge? _todayChallenge;
  int _dailyBest = 0;
  int _dailyAttempts = 0;
  int _dailyStreak = 0;
  int _yesterdayBest = 0;

  @override
  void initState() {
    super.initState();
    _initializeServices();
    _setupAnimations();
    _loadBannerAd();
    // Force stop any lingering audio, then start menu music
    AudioManager.instance.stopBackgroundMusic();
    AudioManager.instance.startMenuMusic();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: GameConstants.durationEntrance,
      vsync: this,
    );

    _titleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    _buttonAnimation =
        Tween<Offset>(begin: const Offset(0.0, 1.0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: const Interval(0.3, 1.0, curve: Curves.easeOutCubic),
          ),
        );

    // Character bouncing animation
    _characterController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _characterBounceAnimation = Tween<double>(begin: 0.0, end: -15.0).animate(
      CurvedAnimation(parent: _characterController, curve: Curves.elasticOut),
    );

    _animationController.forward();
    _characterController.repeat(reverse: true);
  }

  Future<void> _initializeServices() async {
    _storageService = await StorageService.getInstance();
    await _loadGameData();

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      // Auto-show daily reward dialog if available
      if (_canClaimDailyReward) {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) _openDailyRewardDialog();
        });
      }
    }
  }

  Future<void> _loadGameData() async {
    _totalCoins = await _storageService.getTotalCoins();
    _highScore = await _storageService.getHighScore();
    _canClaimDailyReward = await _storageService.canClaimDailyReward();
    _soundEnabled = await _storageService.getSoundEnabled();
    _selectedCharacter = await _storageService.getSelectedSkin();
    _todayChallenge = DailyChallenge.forDate(DateTime.now());
    _dailyBest = await _storageService.getDailyChallengeBest(
      _todayChallenge!.id,
    );
    _dailyAttempts = await _storageService.getDailyChallengeAttempts(
      _todayChallenge!.id,
    );
    _dailyStreak = await _storageService.getDailyChallengeStreak();
    // Ghost rival: best score from yesterday's challenge to beat today.
    final yesterday = DailyChallenge.forDate(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    _yesterdayBest = await _storageService.getDailyChallengeBest(yesterday.id);
    final missionService = await MissionService.getInstance();
    _hasMissionClaimable = await missionService.hasClaimableMission();
  }

  void _loadBannerAd() {
    _bannerAd = AdService.instance.createBannerAd();
    _bannerAd!.load();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _characterController.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    GameConstants.screenWidth = MediaQuery.of(context).size.width;
    GameConstants.screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: GameConstants.backgroundGradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header with coins, high score, sound toggle, and settings
              _buildHeader(),

              // Main content
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: GameConstants.accent,
                        ),
                      )
                    : _buildMainContent(),
              ),

              // Banner ad
              _buildBannerAd(),
            ],
          ),
        ),
      ),
    );
  }

  /// Single horizontal gutter shared by the header and every content block so
  /// all left/right edges line up.
  static const double _gutter = GameConstants.spacingLg;

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _gutter,
        GameConstants.spacingMd,
        _gutter,
        GameConstants.spacingSm,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left side: Coins and high score
          Row(
            children: [
              // Coins display
              GlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: GameConstants.spacingMd,
                  vertical: GameConstants.spacingSm,
                ),
                borderRadius: GameConstants.radiusFull,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.monetization_on,
                      color: GameConstants.coinGold,
                      size: 20,
                    ),
                    const SizedBox(width: GameConstants.spacingSm),
                    Text(
                      _totalCoins.toString(),
                      style: GameConstants.labelLarge.copyWith(
                        color: GameConstants.onSurface,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: GameConstants.spacingSm),

              // High score display
              GlassCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: GameConstants.spacingMd,
                  vertical: GameConstants.spacingSm,
                ),
                borderRadius: GameConstants.radiusFull,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.emoji_events,
                      color: GameConstants.warning,
                      size: 20,
                    ),
                    const SizedBox(width: GameConstants.spacingSm),
                    Text(
                      _highScore.toString(),
                      style: GameConstants.labelLarge.copyWith(
                        color: GameConstants.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Right side: Sound toggle and settings
          Row(
            children: [
              // Sound toggle
              GestureDetector(
                onTap: _toggleSound,
                child: GlassCard(
                  padding: const EdgeInsets.all(GameConstants.spacingSm),
                  borderRadius: GameConstants.radiusFull,
                  child: Icon(
                    _soundEnabled ? Icons.volume_up : Icons.volume_off,
                    color: _soundEnabled
                        ? GameConstants.accent
                        : GameConstants.onSurfaceDim,
                    size: 24,
                  ),
                ),
              ),

              const SizedBox(width: GameConstants.spacingSm),

              // Settings gear
              GestureDetector(
                onTap: _navigateToSettings,
                child: GlassCard(
                  padding: const EdgeInsets.all(GameConstants.spacingSm),
                  borderRadius: GameConstants.radiusFull,
                  child: const Icon(
                    Icons.settings,
                    color: GameConstants.onSurface,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        _gutter,
        GameConstants.spacingSm,
        _gutter,
        GameConstants.spacingLg,
      ),
      child: Column(
        children: [
          // Game title
          AnimatedBuilder(
            animation: _titleAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _titleAnimation.value,
                child: Column(
                  children: [
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [
                          GameConstants.champagne,
                          GameConstants.onSurface,
                          GameConstants.champagneDeep,
                        ],
                      ).createShader(bounds),
                      child: Text(
                        'JUNGLE RUNNER',
                        style: GameConstants.displayLarge,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: GameConstants.spacingXs),
                    Text(
                      'Run, Jump, Survive!',
                      style: GameConstants.bodyLarge.copyWith(
                        color: GameConstants.onSurfaceDim,
                        letterSpacing: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: GameConstants.spacingMd),

          // Character preview area
          _buildCharacterPreview(),

          const SizedBox(height: GameConstants.spacingMd),

          // Primary action + retention card + compact secondary actions
          SlideTransition(
            position: _buttonAnimation,
            child: Column(
              children: [
                AnimatedButton(
                  label: 'PLAY',
                  icon: Icons.play_arrow,
                  gradient: GameConstants.accentGradient,
                  height: 58,
                  width: double.infinity,
                  fontSize: 17,
                  borderRadius: GameConstants.radiusLg,
                  onTap: _navigateToGame,
                ),

                const SizedBox(height: GameConstants.spacingMd),

                _buildDailyChallengeCard(),

                const SizedBox(height: GameConstants.spacingMd),

                _buildActionGrid(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionGrid() {
    return GridView.count(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 2.5,
      children: [
        _buildActionTile(
          label: 'Shop',
          subtitle: 'Skins & coins',
          icon: Icons.store,
          color: GameConstants.coinGold,
          onTap: _navigateToShop,
        ),
        _buildActionTile(
          label: 'Rewards',
          subtitle: _canClaimDailyReward ? 'Claim bonus!' : 'Daily bonus',
          icon: Icons.card_giftcard,
          color: GameConstants.warning,
          showBadge: _canClaimDailyReward,
          onTap: _openDailyRewardDialog,
        ),
        _buildActionTile(
          label: 'Missions',
          subtitle: _hasMissionClaimable ? 'Rewards ready' : 'Daily goals',
          icon: Icons.flag,
          color: GameConstants.accent,
          showBadge: _hasMissionClaimable,
          onTap: _openMissionsDialog,
        ),
        _buildActionTile(
          label: 'Stats',
          subtitle: 'Run history',
          icon: Icons.leaderboard,
          color: GameConstants.purple,
          onTap: _navigateToDashboard,
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required String label,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool showBadge = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: GameConstants.spacingSm,
        ),
        borderRadius: GameConstants.radiusLg,
        glowBorder: showBadge,
        glowColor: color,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(GameConstants.radiusMd),
                    border: Border.all(
                      color: color.withValues(alpha: 0.38),
                      width: 1,
                    ),
                  ),
                  child: Icon(icon, color: color, size: 21),
                ),
                const SizedBox(width: GameConstants.spacingSm),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label.toUpperCase(),
                        style: GameConstants.labelSmall.copyWith(
                          color: GameConstants.onSurface,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: GameConstants.labelSmall.copyWith(
                          color: GameConstants.onSurfaceDim,
                          fontSize: 9,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (showBadge)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: GameConstants.danger,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: GameConstants.surface,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyChallengeCard() {
    final challenge = _todayChallenge;
    if (challenge == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: _navigateToDailyChallenge,
      child: GlassCard(
        padding: const EdgeInsets.symmetric(
          horizontal: GameConstants.spacingMd,
          vertical: 12,
        ),
        glowBorder: true,
        glowColor: GameConstants.warning,
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: GameConstants.goldGradient,
                borderRadius: BorderRadius.circular(GameConstants.radiusMd),
              ),
              child: const Icon(
                Icons.calendar_today,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: GameConstants.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DAILY CHALLENGE',
                    style: GameConstants.labelLarge.copyWith(
                      color: GameConstants.warning,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    challenge.title,
                    style: GameConstants.bodyMedium.copyWith(
                      color: GameConstants.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _yesterdayBest > 0
                        ? 'Beat yesterday: ${_yesterdayBest}m! • Best today ${_dailyBest}m • Streak $_dailyStreak'
                        : 'Best ${_dailyBest}m • Tries $_dailyAttempts • Streak $_dailyStreak',
                    style: GameConstants.labelSmall.copyWith(
                      color: GameConstants.onSurfaceDim,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.play_arrow,
              color: GameConstants.warning,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterPreview() {
    final skinName = GameConfig.skinNames[_selectedCharacter] ?? 'Ninja Frog';

    return GlassCard(
      padding: const EdgeInsets.all(GameConstants.spacingMd),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Text(
              skinName,
              style: GameConstants.headlineMedium.copyWith(
                color: GameConstants.onSurface,
              ),
            ),
            const SizedBox(height: GameConstants.spacingSm),

            // Bouncing character sprite
            AnimatedBuilder(
              animation: _characterBounceAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _characterBounceAnimation.value),
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: GameConstants.accentGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: GameConstants.accent.withValues(alpha: 0.3),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Center(
                      child: CharacterPreview(
                        skinId: _selectedCharacter,
                        size: 44,
                        animationType: 'run',
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: GameConstants.spacingSm),

            GestureDetector(
              onTap: _navigateToShop,
              child: Text(
                'Tap to change character',
                style: GameConstants.bodyMedium.copyWith(
                  color: GameConstants.accent,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Reserved height for the bottom banner slot (dp).
  ///
  /// A standard AdMob banner is 50dp, but on high-density emulators the test
  /// creative can render slightly taller. Reserve a stable 96dp slot so the
  /// menu content above always lays out clear of the ad. The menu buttons are
  /// compacted (see [_buildMainContent]) so the Daily Reward button is fully
  /// visible above this slot instead of sitting under the ad.
  static const double _bannerSlotHeight = 96.0;

  Widget _buildBannerAd() {
    // Reserve a stable slot height so layout never shifts and content above is
    // never covered. Clamp the loaded ad's reported height into the slot.
    final double slotHeight = _bannerSlotHeight;

    return Container(
      width: double.infinity,
      height: slotHeight,
      alignment: Alignment.center,
      child: _bannerAd == null
          ? const SizedBox.shrink()
          : SizedBox(
              width: _bannerAd!.size.width.toDouble(),
              height: _bannerAd!.size.height.toDouble(),
              child: AdWidget(ad: _bannerAd!),
            ),
    );
  }

  void _navigateToGame() {
    _navigateToGameScreen(const GameRunMode.normal());
  }

  void _navigateToDailyChallenge() {
    final challenge = _todayChallenge ?? DailyChallenge.forDate(DateTime.now());
    _navigateToGameScreen(
      GameRunMode.dailyChallenge(
        seed: challenge.seed,
        challengeId: challenge.id,
        title: challenge.title,
      ),
    );
  }

  void _navigateToGameScreen(GameRunMode runMode) {
    if (_isNavigating) return;
    _isNavigating = true;

    Navigator.of(
      context,
    ).push(SlideLeftTransition(page: GameScreen(runMode: runMode))).then((_) {
      _isNavigating = false;
      // Resume menu music when returning from game
      AudioManager.instance.startMenuMusic();
      // Refresh data when returning from game
      _loadGameData().then((_) {
        if (mounted) {
          setState(() {});
        }
      });
    });
  }

  void _navigateToShop() {
    if (_isNavigating) return;
    _isNavigating = true;

    Navigator.of(
      context,
    ).push(SlideLeftTransition(page: const ShopScreen())).then((_) {
      _isNavigating = false;
      // Refresh coins when returning from shop
      _loadGameData().then((_) {
        if (mounted) {
          setState(() {});
        }
      });
    });
  }

  void _navigateToSettings() {
    if (_isNavigating) return;
    _isNavigating = true;

    Navigator.of(
      context,
    ).push(SlideUpTransition(page: const SettingsScreen())).then((_) {
      _isNavigating = false;
      // Refresh data when returning from settings
      _loadGameData().then((_) {
        if (mounted) {
          setState(() {});
        }
      });
    });
  }

  void _navigateToDashboard() {
    if (_isNavigating) return;
    _isNavigating = true;

    Navigator.of(
      context,
    ).push(SlideLeftTransition(page: const DashboardScreen())).then((_) {
      _isNavigating = false;
    });
  }

  void _toggleSound() async {
    setState(() {
      _soundEnabled = !_soundEnabled;
    });

    await _storageService.setSoundEnabled(_soundEnabled);

    // Show feedback
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _soundEnabled ? 'Sound enabled' : 'Sound disabled',
            style: GameConstants.bodyMedium.copyWith(color: Colors.white),
          ),
          backgroundColor: GameConstants.accent,
          duration: GameConstants.durationMedium,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(GameConstants.spacingLg),
        ),
      );
    }
  }

  Future<void> _openDailyRewardDialog() async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    try {
      final claimed = await showDailyRewardDialog(context);
      if (claimed) {
        await _loadGameData();
        if (mounted) setState(() {});
      }
    } finally {
      _isDialogOpen = false;
    }
  }

  Future<void> _openMissionsDialog() async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    try {
      final claimed = await showMissionsDialog(context);
      if (claimed) {
        await _loadGameData();
        if (mounted) setState(() {});
      }
    } finally {
      _isDialogOpen = false;
    }
  }
}
