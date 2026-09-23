/// Game configuration with all tunable parameters
class GameConfig {
  // World settings (portrait-friendly 400x720 virtual resolution)
  static const double worldWidth = 400;
  static const double worldHeight = 720;
  static const double groundHeight = 80;
  
  // Distance conversion (pixels → meters)
  static const double pixelsPerMeter = 50.0;
  
  // Player settings
  static const double playerWidth = 40;
  static const double playerHeight = 60;
  static const double playerSpeed = 150; // Initial scroll speed in px/s
  static const double baseScrollSpeed = 1.0; // Multiplier (speed comes from difficulty manager)
  static const double jumpVelocity = 460;
  // Double jump is STRONGER than the base jump — it's the recovery tool.
  // Apex ≈ 78px vs log height 50px, so a late double jump still clears.
  static const double doubleJumpVelocity = 500;
  // Asymmetric gravity for crisp game-feel: heavier pull while falling.
  static const double gravityUp = 1600;   // rising: lighter, controllable
  static const double gravityDown = 2600; // falling: snappy descent
  // Apex hang: near the top of the arc gravity eases off, giving a brief
  // floaty window that makes clearing obstacles feel fair and readable.
  static const double apexHangThreshold = 90;      // |vy| below this while rising
  static const double apexHangGravityScale = 0.55; // gravity multiplier in hang zone
  // Jump-cut: gentle. Quick taps (< min hold) get the FULL jump — a runner
  // lives on taps, so accidental micro-hops must not exist.
  static const double jumpCutMultiplier = 0.7;
  static const double jumpCutMinHoldTime = 0.12; // seconds of hold before a cut may apply
  static const double slideHeight = 30;
  static const double slideDuration = 0.8; // seconds
  
  // Parallax background
  static const List<double> parallaxSpeeds = [
    0.1,  // Sky (slowest)
    0.2,  // Far mountains
    0.4,  // Mid trees
    0.7,  // Near trees
    1.0,  // Ground (full speed)
  ];
  
  // Obstacle settings
  static const double obstacleSpawnInterval = 2.0; // seconds
  static const double openingGracePeriod = 4.0; // seconds before the first obstacle timer starts
  static const int openingJumpOnlyObstacles = 3; // teach jump before introducing slide hazards
  static const double minObstacleSpacing = 150;
  static const double maxObstacleSpacing = 300;
  static const double obstacleWidth = 50;
  static const double logHeight = 50;
  static const double vineHeight = 40;
  
  // Collectibles
  static const double coinSize = 20;
  static const double coinSpawnChance = 0.7; // 70% chance per obstacle
  static const int openingCoinLineCount = 4; // first-run reward feedback before hazards arrive
  static const int coinValue = 10;
  static const double coinSpacing = 30;
  
  // Power-ups
  static const double powerUpSize = 30;
  static const double powerUpSpawnChance = 0.1; // 10% chance per obstacle
  static const double shieldDuration = 5.0; // seconds
  static const double magnetDuration = 5.0; // seconds
  static const double magnetRange = 100;
  
  // Difficulty progression
  static const double speedIncreaseRate = 3; // speed increase per 100m (gentler)
  static const double maxSpeed = 350;
  static const double obstacleFrequencyIncrease = 0.95; // multiply interval by this every 200m
  static const double minObstacleInterval = 1.0;
  
  // Scoring
  static const double scoreMultiplier = 1.0; // score = distance_in_meters * multiplier

  // Near-miss rewards
  static const double nearMissGap = 18; // max px clearance to count as near-miss
  static const int nearMissBonus = 25; // bonus points per near-miss
  
  // Game mechanics
  static const double despawnDistance = 200; // Distance behind player to remove objects
  static const double spawnDistance = 400; // Distance ahead to spawn objects (one screen width)
  
  // Audio
  static const double masterVolume = 0.7;
  static const double sfxVolume = 0.8;
  static const double musicVolume = 0.5;
  
  // UI
  static const double hudMargin = 20;
  static const double pauseButtonSize = 50;
  
  // Ads
  static const int interstitialAdInterval = 3; // Show ad every 3rd death
  
  // Shop
  static const Map<String, int> skinPrices = {
    'default': 0,
    'golden': 500,
    'dark': 300,
    'rainbow': 1000,
    'ninja': 750,
    'jade': 15000,
    'lava': 25000,
    'cyber': 40000,
    'king': 75000,
  };

  // Premium skins are aspirational coin sinks. They intentionally reuse base
  // sprite sheets with premium recolors so the economy tier can ship without
  // waiting on a new character art pipeline.
  static const List<String> premiumSkinIds = ['jade', 'lava', 'cyber', 'king'];

  static const Map<String, String> skinBaseAssets = {
    'jade': 'default',
    'lava': 'golden',
    'cyber': 'rainbow',
    'king': 'ninja',
  };

  static String baseSkinFor(String skinId) => skinBaseAssets[skinId] ?? skinId;

  static bool isPremiumSkin(String skinId) => premiumSkinIds.contains(skinId);

  // Upgrades
  static const int maxUpgradeLevel = 5;

  static const Map<int, int> shieldUpgradePrices = {
    2: 500,
    3: 1500,
    4: 4000,
    5: 10000,
  };

  static const Map<int, double> shieldDurations = {
    1: 5.0,
    2: 7.0,
    3: 10.0,
    4: 14.0,
    5: 20.0,
  };

  static const Map<int, int> magnetUpgradePrices = {
    2: 600,
    3: 1800,
    4: 5000,
    5: 12000,
  };

  static const Map<int, double> magnetDurations = {
    1: 8.0,
    2: 10.0,
    3: 13.0,
    4: 18.0,
    5: 25.0,
  };

  // Boosters
  static const int doubleCoinsPrice = 25000;
  
  static const Map<String, String> skinNames = {
    'default': 'Jungle Frog',
    'golden': 'Virtual Guy',
    'dark': 'Mask Dude',
    'rainbow': 'Pink Man',
    'ninja': 'Ninja Frog',
    'jade': 'Jade Frog',
    'lava': 'Lava Runner',
    'cyber': 'Cyber Frog',
    'king': 'Jungle King',
  };
  
  // Daily rewards
  static const List<int> dailyRewards = [50, 75, 100, 150, 200, 300, 500];
}