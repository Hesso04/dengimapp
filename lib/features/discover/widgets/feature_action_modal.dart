import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/credit_provider.dart';
import '../../../core/providers/subscription_provider.dart';
import '../../../core/services/credit_service.dart';
import '../../payment/premium_offer_screen.dart';
import '../../ads/services/ad_service.dart';

enum DiscoverFeatureType {
  superLike,
  rewind,
  boost,
}

class FeatureActionModal extends StatefulWidget {
  final DiscoverFeatureType featureType;
  final VoidCallback onActivated;

  const FeatureActionModal({
    super.key,
    required this.featureType,
    required this.onActivated,
  });

  static Future<void> show({
    required BuildContext context,
    required DiscoverFeatureType featureType,
    required VoidCallback onActivated,
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => FeatureActionModal(
        featureType: featureType,
        onActivated: onActivated,
      ),
    );
  }

  @override
  State<FeatureActionModal> createState() => _FeatureActionModalState();
}

class _FeatureActionModalState extends State<FeatureActionModal> {
  bool _isAdLoading = false;
  bool _isSpending = false;

  String get _featureTitle {
    switch (widget.featureType) {
      case DiscoverFeatureType.superLike:
        return 'SÜPER BEĞENİ';
      case DiscoverFeatureType.rewind:
        return 'GERİ AL (REWIND)';
      case DiscoverFeatureType.boost:
        return 'PROFİL BOOST';
    }
  }

  String get _featureDescription {
    switch (widget.featureType) {
      case DiscoverFeatureType.superLike:
        return 'Profilinizi doğrudan öncelikli olarak gösterir ve eşleşme şansınızı 3 katına çıkarır!';
      case DiscoverFeatureType.rewind:
        return 'Son kaydırdığınız profili geri getirin ve kararınızı değiştirin!';
      case DiscoverFeatureType.boost:
        return 'Profilinizi 30 dakika boyunca bölgenizdeki en üst sıraya taşıyın!';
    }
  }

  IconData get _featureIcon {
    switch (widget.featureType) {
      case DiscoverFeatureType.superLike:
        return Icons.star_rounded;
      case DiscoverFeatureType.rewind:
        return Icons.undo_rounded;
      case DiscoverFeatureType.boost:
        return Icons.bolt_rounded;
    }
  }

  int get _creditCost {
    switch (widget.featureType) {
      case DiscoverFeatureType.superLike:
        return CreditService.costSuperLike;
      case DiscoverFeatureType.rewind:
        return CreditService.costUndoSwipe;
      case DiscoverFeatureType.boost:
        return CreditService.costBoost;
    }
  }

  String get _canonicalAction {
    switch (widget.featureType) {
      case DiscoverFeatureType.superLike:
        return 'super_like';
      case DiscoverFeatureType.rewind:
        return 'undo';
      case DiscoverFeatureType.boost:
        return 'boost';
    }
  }

  Future<void> _useWithCredits() async {
    if (_isSpending) return;
    final creditProvider = context.read<CreditProvider>();
    if (creditProvider.balance < _creditCost) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Yetersiz bakiye! Bu işlem için $_creditCost kredi gerekiyor. (Mevcut: ${creditProvider.balance})',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: Colors.white),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _isSpending = true;
    try {
      final success = await creditProvider.spendCredits(_creditCost, _canonicalAction);
      if (!mounted) return;
      if (success) {
        HapticFeedback.mediumImpact();
        Navigator.pop(context);
        widget.onActivated();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$_featureTitle aktif edildi (-$_creditCost kredi).', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: Colors.white)),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('İşlem tamamlanamadı, lütfen tekrar deneyin.', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: Colors.white)),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _isSpending = false;
    }
  }

  void _useWithAd() {
    setState(() => _isAdLoading = true);
    final tier = context.read<SubscriptionProvider>().currentTier;

    AdService().showRewardedAd(
      tier: tier,
      onAdUnavailable: () {
        if (!mounted) return;
        setState(() => _isAdLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reklam şu an yüklenemedi, biraz sonra tekrar deneyin.', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: Colors.white)),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      onReward: (amount) async {
        if (mounted) {
          setState(() => _isAdLoading = false);
          Navigator.pop(context);
          widget.onActivated();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$_featureTitle ücretsiz aktif edildi.', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: Colors.white)),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
    );

    Future.delayed(const Duration(seconds: 6), () {
      if (mounted && _isAdLoading) {
        setState(() => _isAdLoading = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF161618) : Colors.white;
    final rowColor = isDark ? const Color(0xFF202024) : const Color(0xFFF4F4F5);
    final borderColor = isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7);
    final textColor = isDark ? const Color(0xFFFAFAFA) : const Color(0xFF111113);
    final subtitleColor = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B);
    final ctaBg = isDark ? Colors.white : const Color(0xFF18181B);
    final ctaFg = isDark ? const Color(0xFF111113) : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: rowColor,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor),
            ),
            child: Icon(_featureIcon, color: textColor, size: 28),
          ),
          const SizedBox(height: 14),

          Text(
            _featureTitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _featureDescription,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: subtitleColor,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),

          _buildOptionRow(
            rowColor: rowColor,
            borderColor: borderColor,
            icon: Icons.toll_rounded,
            title: 'Kredi ile kullan',
            subtitle: '$_creditCost kredi harcayarak tek seferlik aç',
            buttonLabel: '-$_creditCost Kredi',
            textColor: textColor,
            subtitleColor: subtitleColor,
            ctaBg: ctaBg,
            ctaFg: ctaFg,
            filled: true,
            onPressed: _useWithCredits,
          ),
          const SizedBox(height: 10),
          _buildOptionRow(
            rowColor: rowColor,
            borderColor: borderColor,
            icon: Icons.play_circle_outline_rounded,
            title: 'Reklam izle ve aç',
            subtitle: 'Kısa video reklam izleyerek ücretsiz kullan',
            buttonLabel: 'İzle',
            isLoading: _isAdLoading,
            textColor: textColor,
            subtitleColor: subtitleColor,
            ctaBg: ctaBg,
            ctaFg: ctaFg,
            filled: false,
            onPressed: _isAdLoading ? null : _useWithAd,
          ),
          const SizedBox(height: 10),
          _buildOptionRow(
            rowColor: rowColor,
            borderColor: borderColor,
            icon: Icons.workspace_premium_outlined,
            title: 'Premium ile sınırsız',
            subtitle: 'Tüm özelliklere kesintisiz eriş',
            buttonLabel: 'Paketler',
            textColor: textColor,
            subtitleColor: subtitleColor,
            ctaBg: ctaBg,
            ctaFg: ctaFg,
            filled: false,
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumOfferScreen()));
            },
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Vazgeç', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: subtitleColor)),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionRow({
    required Color rowColor,
    required Color borderColor,
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required Color textColor,
    required Color subtitleColor,
    required Color ctaBg,
    required Color ctaFg,
    required bool filled,
    bool isLoading = false,
    VoidCallback? onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: rowColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: textColor, fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle, style: GoogleFonts.outfit(color: subtitleColor, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: filled ? ctaBg : Colors.transparent,
              foregroundColor: filled ? ctaFg : textColor,
              elevation: 0,
              side: filled ? null : BorderSide(color: borderColor),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: isLoading
                ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: textColor, strokeWidth: 2))
                : Text(buttonLabel, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
