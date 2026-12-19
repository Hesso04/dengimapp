import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../../core/services/feature_flag_service.dart';
import '../../../core/utils/log_service.dart';

class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  RewardedAd? _rewardedAd;
  RewardedAd? _seeLikesAd;
  RewardedAd? _messageCreditAd;
  RewardedAd? _seeVisitorsAd;
  InterstitialAd? _interstitialAd;

  // Production AdMob Unit IDs
  static const String _prodBannerId = 'ca-app-pub-6698554585648483/9090704729';
  static const String _prodSeeLikesId = 'ca-app-pub-6698554585648483/8136715701';
  static const String _prodMessageCreditId = 'ca-app-pub-6698554585648483/8899133037';
  static const String _prodSeeVisitorsId = 'ca-app-pub-6698554585648483/4090373496';

  // Test Ad Unit IDs (debug mode only)
  static const String _testBannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedId = 'ca-app-pub-3940256099942544/5224354917';

  String get bannerAdUnitId {
    if (kIsWeb) return '';
    if (kDebugMode) return _testBannerId;
    return Platform.isAndroid ? _prodBannerId : _testBannerId;
  }

  String get seeLikesRewardedAdUnitId {
    if (kIsWeb) return '';
    if (kDebugMode) return _testRewardedId;
    return Platform.isAndroid ? _prodSeeLikesId : _testRewardedId;
  }

  String get messageCreditRewardedAdUnitId {
    if (kIsWeb) return '';
    if (kDebugMode) return _testRewardedId;
    return Platform.isAndroid ? _prodMessageCreditId : _testRewardedId;
  }

  String get seeVisitorsRewardedAdUnitId {
    if (kIsWeb) return '';
    if (kDebugMode) return _testRewardedId;
    return Platform.isAndroid ? _prodSeeVisitorsId : _testRewardedId;
  }

  Future<void> init() async {
    if (kIsWeb) return;
    await MobileAds.instance.initialize();
    _loadRewardedAd();
    if (kDebugMode) {
      _loadInterstitialAd();
    }
  }

  void _loadRewardedAd() {
    if (kIsWeb) return;
    RewardedAd.load(
      adUnitId: messageCreditRewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (error) {
          _rewardedAd = null;
          LogService.w("Rewarded ad load failed: ${error.message}");
        },
      ),
    );
  }

  void showRewardedAd({
    required String tier,
    required Function(int) onReward,
    VoidCallback? onAdUnavailable,
  }) {
    if (!FeatureFlagService().shouldShowAds(tier)) {
      onReward(5);
      return;
    }

    if (_rewardedAd == null) {
      if (kIsWeb) {
        onAdUnavailable?.call();
        return;
      }
      RewardedAd.load(
        adUnitId: messageCreditRewardedAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            bool earned = false;
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) {
                ad.dispose();
                _loadRewardedAd();
                if (!earned) onAdUnavailable?.call();
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                ad.dispose();
                _loadRewardedAd();
                onAdUnavailable?.call();
              },
            );
            ad.show(
              onUserEarnedReward: (ad, reward) {
                earned = true;
                onReward(reward.amount.toInt() > 0 ? reward.amount.toInt() : 5);
              },
            );
          },
          onAdFailedToLoad: (error) {
            LogService.w("On-demand rewarded ad load failed: ${error.message}");
            onAdUnavailable?.call();
          },
        ),
      );
      return;
    }

    bool earned = false;
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadRewardedAd();
        if (!earned) {
          onAdUnavailable?.call();
        }
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadRewardedAd();
        onAdUnavailable?.call();
      },
    );

    _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        earned = true;
        onReward(reward.amount.toInt() > 0 ? reward.amount.toInt() : 5);
      },
    );
    _rewardedAd = null;
  }

  void showRewardedAdForMessageCredit({
    required String tier,
    required Function() onReward,
    VoidCallback? onAdUnavailable,
  }) {
    if (!FeatureFlagService().shouldShowAds(tier)) {
      onReward();
      return;
    }

    RewardedAd.load(
      adUnitId: messageCreditRewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _messageCreditAd = ad;
          _messageCreditAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) => ad.dispose(),
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              onAdUnavailable?.call();
            },
          );
          _messageCreditAd!.show(onUserEarnedReward: (ad, reward) => onReward());
        },
        onAdFailedToLoad: (error) {
          LogService.w("Message credit ad failed to load: ${error.message}");
          onAdUnavailable?.call();
        },
      ),
    );
  }

  void showRewardedAdForSeeLikes({
    required String tier,
    required Function() onReward,
    VoidCallback? onAdUnavailable,
  }) {
    if (!FeatureFlagService().shouldShowAds(tier)) {
      onReward();
      return;
    }

    RewardedAd.load(
      adUnitId: seeLikesRewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _seeLikesAd = ad;
          _seeLikesAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) => ad.dispose(),
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              onAdUnavailable?.call();
            },
          );
          _seeLikesAd!.show(onUserEarnedReward: (ad, reward) => onReward());
        },
        onAdFailedToLoad: (error) {
          LogService.w("See likes ad failed to load: ${error.message}");
          onAdUnavailable?.call();
        },
      ),
    );
  }

  void showRewardedAdForSeeVisitors({
    required String tier,
    required Function() onReward,
    VoidCallback? onAdUnavailable,
  }) {
    if (!FeatureFlagService().shouldShowAds(tier)) {
      onReward();
      return;
    }

    RewardedAd.load(
      adUnitId: seeVisitorsRewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _seeVisitorsAd = ad;
          _seeVisitorsAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) => ad.dispose(),
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              onAdUnavailable?.call();
            },
          );
          _seeVisitorsAd!.show(onUserEarnedReward: (ad, reward) => onReward());
        },
        onAdFailedToLoad: (error) {
          LogService.w("See visitors ad failed to load: ${error.message}");
          onAdUnavailable?.call();
        },
      ),
    );
  }

  void _loadInterstitialAd() {
    if (kIsWeb || !kDebugMode) return;
    InterstitialAd.load(
      adUnitId: _testInterstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (error) => _interstitialAd = null,
      ),
    );
  }

  void showInterstitialAd({required String tier}) {
    if (!kDebugMode) return;
    if (!FeatureFlagService().shouldShowAds(tier)) return;
    if (_interstitialAd == null) {
      _loadInterstitialAd();
      return;
    }

    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitialAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadInterstitialAd();
      },
    );

    _interstitialAd!.show();
    _interstitialAd = null;
  }
}
