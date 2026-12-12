// Stub file for web - AdService
// google_mobile_ads is not supported on web (Web test simulation)

import 'package:flutter/foundation.dart';
import '../../../core/utils/log_service.dart';

class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  Future<void> init() async {
    LogService.i("AdService: Web platform - ads disabled.");
  }

  void showRewardedAd({
    required String tier,
    required Function(int) onReward,
    VoidCallback? onAdUnavailable,
  }) {
    if (kDebugMode) {
      LogService.w("Ads simulated on web (debug mode).");
      onReward(1);
    } else {
      LogService.w("Rewarded ads not supported on web.");
      onAdUnavailable?.call();
    }
  }

  void showRewardedAdForMessageCredit({
    required String tier,
    required Function() onReward,
    VoidCallback? onAdUnavailable,
  }) {
    if (kDebugMode) {
      LogService.w("Message credit ad simulated on web (debug mode).");
      onReward();
    } else {
      onAdUnavailable?.call();
    }
  }

  void showRewardedAdForSeeLikes({
    required String tier,
    required Function() onReward,
    VoidCallback? onAdUnavailable,
  }) {
    if (kDebugMode) {
      LogService.w("See likes ad simulated on web (debug mode).");
      onReward();
    } else {
      onAdUnavailable?.call();
    }
  }

  void showRewardedAdForSeeVisitors({
    required String tier,
    required Function() onReward,
    VoidCallback? onAdUnavailable,
  }) {
    if (kDebugMode) {
      LogService.w("See visitors ad simulated on web (debug mode).");
      onReward();
    } else {
      onAdUnavailable?.call();
    }
  }

  void showInterstitialAd({required String tier}) {
    LogService.w("Ads simulated on web.");
  }

  String get bannerAdUnitId => "ca-app-pub-6698554585648483/9090704729";
  String get seeLikesRewardedAdUnitId => "ca-app-pub-6698554585648483/8136715701";
  String get messageCreditRewardedAdUnitId => "ca-app-pub-6698554585648483/8899133037";
  String get seeVisitorsRewardedAdUnitId => "ca-app-pub-6698554585648483/4090373496";
}
