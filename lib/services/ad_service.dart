import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart' show debugPrint, kReleaseMode;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../utils/constants.dart';

/// Service to handle AdMob integration
class AdService {
  static AdService? _instance;
  AdService._internal();
  
  static AdService get instance {
    _instance ??= AdService._internal();
    return _instance!;
  }
  
  bool _isInitialized = false;
  BannerAd? _bannerAd;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  
  bool _isInterstitialLoaded = false;
  bool _isRewardedLoaded = false;
  
  /// Initialize the Mobile Ads SDK
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    await MobileAds.instance.initialize();
    _isInitialized = true;
    
    // Pre-load ads
    _loadInterstitialAd();
    _loadRewardedAd();
  }
  
  /// Get platform-specific banner ad unit ID.
  /// Debug builds use configured TEST ids; release builds use PROD ids.
  String get _bannerAdUnitId {
    if (Platform.isAndroid) {
      return kReleaseMode
          ? AdConstants.prodBannerIdAndroid
          : AdConstants.testBannerId;
    } else if (Platform.isIOS) {
      return kReleaseMode
          ? AdConstants.prodBannerIdIOS
          : AdConstants.testBannerId;
    } else {
      throw UnsupportedError('Unsupported platform');
    }
  }
  
  /// Get platform-specific interstitial ad unit ID.
  /// Debug builds use configured TEST ids; release builds use PROD ids.
  String get _interstitialAdUnitId {
    if (Platform.isAndroid) {
      return kReleaseMode
          ? AdConstants.prodInterstitialIdAndroid
          : AdConstants.testInterstitialId;
    } else if (Platform.isIOS) {
      return kReleaseMode
          ? AdConstants.prodInterstitialIdIOS
          : AdConstants.testInterstitialId;
    } else {
      throw UnsupportedError('Unsupported platform');
    }
  }
  
  /// Get platform-specific rewarded ad unit ID.
  /// Debug builds use configured TEST ids; release builds use PROD ids.
  String get _rewardedAdUnitId {
    if (Platform.isAndroid) {
      return kReleaseMode
          ? AdConstants.prodRewardedIdAndroid
          : AdConstants.testRewardedId;
    } else if (Platform.isIOS) {
      return kReleaseMode
          ? AdConstants.prodRewardedIdIOS
          : AdConstants.testRewardedId;
    } else {
      throw UnsupportedError('Unsupported platform');
    }
  }
  
  /// Create and load banner ad
  BannerAd createBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          debugPrint('Banner ad loaded successfully');
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner ad failed to load: $error');
          ad.dispose();
        },
        onAdOpened: (ad) {
          debugPrint('Banner ad opened');
        },
        onAdClosed: (ad) {
          debugPrint('Banner ad closed');
        },
      ),
    );
    
    return _bannerAd!;
  }
  
  /// Load interstitial ad
  void _loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialLoaded = true;
          debugPrint('Interstitial ad loaded successfully');
          
          _interstitialAd!.setImmersiveMode(true);
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial ad failed to load: $error');
          _isInterstitialLoaded = false;
          _interstitialAd = null;
          
          // Retry loading after a delay
          Future.delayed(const Duration(seconds: 30), _loadInterstitialAd);
        },
      ),
    );
  }
  
  /// Show interstitial ad
  Future<void> showInterstitialAd({VoidCallback? onAdClosed}) async {
    if (!_isInterstitialLoaded || _interstitialAd == null) {
      debugPrint('Interstitial ad not ready');
      onAdClosed?.call();
      return;
    }
    
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        debugPrint('Interstitial ad showed full screen content');
      },
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('Interstitial ad dismissed');
        ad.dispose();
        _isInterstitialLoaded = false;
        _interstitialAd = null;
        
        // Load next ad
        _loadInterstitialAd();
        
        onAdClosed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial ad failed to show: $error');
        ad.dispose();
        _isInterstitialLoaded = false;
        _interstitialAd = null;
        
        // Load next ad
        _loadInterstitialAd();
        
        onAdClosed?.call();
      },
    );
    
    _interstitialAd!.show();
  }
  
  /// Load rewarded ad
  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isRewardedLoaded = true;
          debugPrint('Rewarded ad loaded successfully');
          
          _rewardedAd!.setImmersiveMode(true);
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded ad failed to load: $error');
          _isRewardedLoaded = false;
          _rewardedAd = null;
          
          // Retry loading after a delay
          Future.delayed(const Duration(seconds: 30), _loadRewardedAd);
        },
      ),
    );
  }
  
  /// Show rewarded ad.
  ///
  /// AdMob can fire `onUserEarnedReward` before the full-screen ad is
  /// dismissed. Deliver the app-level reward callback only after dismissal so
  /// gameplay actions such as CONTINUE cannot resume behind the still-visible
  /// ad activity.
  Future<void> showRewardedAd({
    required Function(RewardItem reward) onRewarded,
    VoidCallback? onAdClosed,
  }) async {
    if (!_isRewardedLoaded || _rewardedAd == null) {
      debugPrint('Rewarded ad not ready');
      onAdClosed?.call();
      return;
    }

    RewardItem? pendingReward;

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        debugPrint('Rewarded ad showed full screen content');
      },
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('Rewarded ad dismissed');
        final earnedReward = pendingReward;
        ad.dispose();
        _isRewardedLoaded = false;
        _rewardedAd = null;

        // Load next ad
        _loadRewardedAd();

        if (earnedReward != null) {
          onRewarded(earnedReward);
        }
        onAdClosed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Rewarded ad failed to show: $error');
        ad.dispose();
        _isRewardedLoaded = false;
        _rewardedAd = null;

        // Load next ad
        _loadRewardedAd();

        onAdClosed?.call();
      },
    );

    _rewardedAd!.show(onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
      debugPrint('Rewarded ad reward earned; waiting for dismissal');
      pendingReward = reward;
    });
  }
  
  /// Check if interstitial ad is ready
  bool get isInterstitialReady => _isInterstitialLoaded && _interstitialAd != null;
  
  /// Check if rewarded ad is ready
  bool get isRewardedReady => _isRewardedLoaded && _rewardedAd != null;
  
  /// Dispose all ads
  void dispose() {
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    
    _bannerAd = null;
    _interstitialAd = null;
    _rewardedAd = null;
    
    _isInterstitialLoaded = false;
    _isRewardedLoaded = false;
  }
}