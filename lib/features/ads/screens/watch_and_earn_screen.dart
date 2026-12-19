import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/credit_provider.dart';
import '../../../core/providers/subscription_provider.dart';
import '../../../core/providers/user_provider.dart';
import '../../../core/services/credit_service.dart';
import '../../../core/widgets/promo_code_dialog.dart';
import '../../main/main_scaffold.dart';
import '../services/ad_service.dart';

/// İzle & Kazan ve Kredi Yönetim Ekranı
class WatchAndEarnScreen extends StatefulWidget {
  const WatchAndEarnScreen({super.key});

  @override
  State<WatchAndEarnScreen> createState() => _WatchAndEarnScreenState();
}

class _WatchAndEarnScreenState extends State<WatchAndEarnScreen> {
  bool _isAdLoading = false;
  bool _isSpending = false;

  void _watchAd() {
    final creditProvider = context.read<CreditProvider>();
    if (!creditProvider.canWatchAd) {
      final maxAds = CreditService.maxDailyAdWatches;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'GÜNLÜK REKLAM LİMİTİNE ULAŞILDI ($maxAds/$maxAds). YARIN TEKRAR GELİN! 🎬',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w800, color: Colors.white),
          ),
          backgroundColor: Colors.black,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isAdLoading = true);
    final tier = context.read<SubscriptionProvider>().currentTier;

    AdService().showRewardedAd(
      tier: tier,
      onAdUnavailable: () {
        if (!mounted) return;
        setState(() => _isAdLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reklam şu an yüklenemedi, lütfen biraz sonra tekrar deneyin.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      onReward: (amount) async {
        final success = await creditProvider.rewardAdWatch();
        if (mounted) {
          setState(() => _isAdLoading = false);
          if (success) {
            _showRewardDialog(CreditService.rewardWatchAd);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ödül işlenirken bir hata oluştu veya günlük limit doldu.'),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      },
    );

    Future.delayed(const Duration(seconds: 6), () {
      if (mounted && _isAdLoading) {
        setState(() => _isAdLoading = false);
      }
    });
  }

  void _showRewardDialog(int amount) {
    HapticFeedback.heavyImpact();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBg = isDark ? AppColors.cardDark : Colors.white;
    final titleColor = isDark ? Colors.white : AppColors.black;
    final mutedColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: dialogBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: titleColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.bolt_rounded, color: dialogBg, size: 36),
              ),
              const SizedBox(height: 18),
              Text(
                'Tebrikler',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '+$amount kredi hesabına tanımlandı.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: mutedColor,
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogCtx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: titleColor,
                  foregroundColor: dialogBg,
                  minimumSize: const Size(double.infinity, 48),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  'Tamam',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleSpendCredit(
    String action,
    int cost,
    Future<bool> Function() actionFn, {
    VoidCallback? onSuccess,
  }) async {
    if (_isSpending) return;
    final creditProvider = context.read<CreditProvider>();
    if (creditProvider.balance < cost) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Yetersiz bakiye! Bu işlem için $cost Kredi gerekiyor.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _isSpending = true;
    try {
      final success = await actionFn();
      if (!mounted) return;
      if (success) {
        HapticFeedback.mediumImpact();
        await context.read<UserProvider>().loadCurrentUser();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🚀 $action işlemi başarıyla gerçekleştirildi! (-$cost Kredi)'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        onSuccess?.call();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('İşlem tamamlanamadı, lütfen tekrar deneyin.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _isSpending = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF090A0C) : const Color(0xFFF7F8FA);
    final cardColor = isDark ? const Color(0xFF14161B) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'İZLE & KAZAN (KREDİ SİSTEMİ)',
          style: GoogleFonts.outfit(
            color: textColor,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
      ),
      body: Consumer<CreditProvider>(
        builder: (context, creditProvider, child) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Balance Header Card
                _buildBalanceCard(creditProvider, isDark, cardColor, textColor),
                const SizedBox(height: 20),

                // 2. Daily Watch Counter Card
                _buildWatchProgressCard(creditProvider, isDark, cardColor, textColor),
                const SizedBox(height: 20),

                // 3. Watch Ad Main Action Button
                _buildWatchAdButton(creditProvider, isDark),
                const SizedBox(height: 24),

                // 4. Daily Login Streak Card
                _buildDailyStreakCard(creditProvider, isDark, cardColor, textColor),
                const SizedBox(height: 20),

                // 4.5 Promo Code Card
                _buildPromoCodeShortcutCard(isDark, cardColor, textColor),
                const SizedBox(height: 28),

                // 5. Spend Credits Section
                Text(
                  'KREDİLERİNİ KULLAN',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white70 : const Color(0xFF333333),
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 12),

                _buildSpendOptionsList(creditProvider, isDark, cardColor, textColor),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBalanceCard(CreditProvider creditProvider, bool isDark, Color cardColor, Color textColor) {
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final mutedColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: textColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.bolt_rounded, color: cardColor, size: 28),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${creditProvider.balance}',
                    style: GoogleFonts.outfit(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Mevcut kredi bakiyesi',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: mutedColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (creditProvider.streak > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Icon(Icons.local_fire_department_rounded, color: textColor, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${creditProvider.streak} gün',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWatchProgressCard(CreditProvider creditProvider, bool isDark, Color cardColor, Color textColor) {
    final watched = creditProvider.todayAdWatches;
    final maxWatches = CreditService.maxDailyAdWatches;
    final progress = (watched / maxWatches).clamp(0.0, 1.0);
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final mutedColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Günlük reklam hakkı',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: textColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$watched / $maxWatches',
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: cardColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
              color: textColor,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Her reklam +${CreditService.rewardWatchAd} kredi',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: mutedColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Kalan: ${creditProvider.remainingAdWatches}',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWatchAdButton(CreditProvider creditProvider, bool isDark) {
    final canWatch = creditProvider.canWatchAd;
    final bg = canWatch
        ? (isDark ? Colors.white : AppColors.black)
        : (isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7));
    final fg = canWatch
        ? (isDark ? AppColors.black : Colors.white)
        : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary);

    return GestureDetector(
      onTap: canWatch && !_isAdLoading ? _watchAd : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isAdLoading)
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(color: fg, strokeWidth: 2.2),
              )
            else ...[
              Icon(Icons.play_circle_outline_rounded, color: fg, size: 22),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  canWatch
                      ? 'Reklam İzle (+${CreditService.rewardWatchAd} Kredi)'
                      : 'Günlük limit doldu (${CreditService.maxDailyAdWatches}/${CreditService.maxDailyAdWatches})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDailyStreakCard(CreditProvider creditProvider, bool isDark, Color cardColor, Color textColor) {
    final claimed = creditProvider.dailyRewardClaimed;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined, color: textColor, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Günlük giriş ödülü',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  '+${CreditService.rewardDailyLogin} kredi/gün',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: claimed
                ? null
                : () async {
                    HapticFeedback.heavyImpact();
                    final success = await creditProvider.claimDailyReward();
                    if (!mounted) return;
                    if (success) {
                      _showRewardDialog(CreditService.rewardDailyLogin);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Günlük ödül şu an alınamadı. Daha sonra tekrar deneyin.'),
                          backgroundColor: AppColors.error,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: textColor,
              disabledBackgroundColor: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
              foregroundColor: cardColor,
              minimumSize: const Size(double.infinity, 46),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              claimed
                  ? 'Bugünkü ödül alındı'
                  : 'Bugünkü ödülü al (+${CreditService.rewardDailyLogin} Kredi)',
              style: GoogleFonts.outfit(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: claimed
                    ? (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary)
                    : cardColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpendOptionsList(CreditProvider creditProvider, bool isDark, Color cardColor, Color textColor) {
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final mutedColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    final spendItems = <Map<String, dynamic>>[
      {
        'title': 'Profil Öne Çıkar (30 Dk)',
        'subtitle': 'Profilini en üst sıraya taşı',
        'cost': CreditService.costBoost,
        'buttonLabel': '${CreditService.costBoost} Kredi',
        'icon': Icons.bolt_rounded,
        'action': () => creditProvider.spendBoost(),
        'onSuccess': null,
      },
      {
        'title': 'Seni Beğenenleri Gör',
        'subtitle': 'Beğenenleri 24 saat boyunca aç',
        'cost': CreditService.costSeeWhoLikedYou,
        'buttonLabel': '${CreditService.costSeeWhoLikedYou} Kredi',
        'icon': Icons.visibility_outlined,
        'action': () => creditProvider.spendSeeWhoLiked(),
        'onSuccess': () {
          if (!mounted) return;
          Navigator.pop(context);
          MainScaffold.navigateToTabByName(context, 'likes');
        },
      },
      {
        'title': 'Süper Beğeni',
        'subtitle': 'Keşfet kartlarındaki yıldız butonunu kullan',
        'cost': CreditService.costSuperLike,
        'buttonLabel': 'Keşfet (${CreditService.costSuperLike})',
        'icon': Icons.star_outline_rounded,
        'routeDiscover': true,
      },
      {
        'title': 'Geçilen Profili Geri Al',
        'subtitle': 'Keşfet ekranındaki geri al butonunu kullan',
        'cost': CreditService.costUndoSwipe,
        'buttonLabel': 'Keşfet (${CreditService.costUndoSwipe})',
        'icon': Icons.undo_rounded,
        'routeDiscover': true,
      },
    ];

    return Column(
      children: List.generate(spendItems.length, (index) {
        final item = spendItems[index];
        final cost = item['cost'] as int;
        final icon = item['icon'] as IconData;
        final routeDiscover = item['routeDiscover'] == true;
        final actionFn = item['action'] as Future<bool> Function()?;
        final onSuccess = item['onSuccess'] as VoidCallback?;
        final buttonLabel = item['buttonLabel'] as String;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: textColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item['title'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item['subtitle'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        color: mutedColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: routeDiscover
                    ? () {
                        Navigator.pop(context);
                        MainScaffold.navigateToTabByName(context, 'discover');
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${item['title']} özelliğini Keşfet ekranından kullanabilirsin.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    : () => _handleSpendCredit(
                          item['title'] as String,
                          cost,
                          actionFn!,
                          onSuccess: onSuccess,
                        ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: textColor,
                  foregroundColor: cardColor,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  buttonLabel,
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildPromoCodeShortcutCard(bool isDark, Color cardColor, Color textColor) {
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final mutedColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: surfaceColor,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.confirmation_number_outlined, color: textColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Promosyon kodu gir',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Kampanya kodun varsa hemen kullan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    color: mutedColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => PromoCodeDialog.show(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: textColor,
              foregroundColor: cardColor,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              'Kodu Gir',
              style: GoogleFonts.outfit(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
