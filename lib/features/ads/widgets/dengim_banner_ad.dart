import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import '../services/ad_service.dart';
import '../../../core/providers/subscription_provider.dart';
import '../../../core/providers/system_config_provider.dart';
import '../../../core/services/feature_flag_service.dart';

class DengimBannerAd extends StatefulWidget {
  const DengimBannerAd({super.key});

  @override
  State<DengimBannerAd> createState() => _DengimBannerAdState();
}

class _DengimBannerAdState extends State<DengimBannerAd> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _loadAttempted = false;

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  void _ensureAdLoaded(String tier, bool adsEnabled) {
    if (kIsWeb || _loadAttempted) return;
    if (!adsEnabled || !FeatureFlagService().shouldShowAds(tier)) return;

    _loadAttempted = true;
    _bannerAd?.dispose();
    _bannerAd = BannerAd(
      adUnitId: AdService().bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          debugPrint('BannerAd failed to load: $error');
        },
      ),
    )..load();
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return const SizedBox.shrink();

    final tier = context.watch<SubscriptionProvider>().currentTier;
    final adsEnabled = context.watch<SystemConfigProvider>().isAdsEnabled;

    // Gold / Platinum veya reklamlar kapalıysa anında gizle ve mevcut reklamı temizle
    if (!adsEnabled || !FeatureFlagService().shouldShowAds(tier)) {
      if (_bannerAd != null) {
        _bannerAd?.dispose();
        _bannerAd = null;
        _isLoaded = false;
        _loadAttempted = false;
      }
      return const SizedBox.shrink();
    }

    if (!_loadAttempted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ensureAdLoaded(tier, adsEnabled);
      });
    }

    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return Container(
      alignment: Alignment.center,
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
