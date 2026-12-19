import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';

enum TierBadgeSize { micro, compact, regular }

/// Gold ve Platinum üyeler için sade, yüksek kontrastlı monokrom rozet.
/// Free kullanıcılar için hiçbir şey göstermez (`SizedBox.shrink()`).
class TierBadge extends StatelessWidget {
  final String? tier;
  final bool isPremium;
  final TierBadgeSize size;
  final bool onPhoto;

  const TierBadge({
    super.key,
    this.tier,
    this.isPremium = false,
    this.size = TierBadgeSize.compact,
    this.onPhoto = false,
  });

  static String resolveEffectiveTier({String? tier, bool isPremium = false}) {
    final normalized = (tier ?? '').trim().toLowerCase();
    if (normalized == 'platinum') return 'platinum';
    if (normalized == 'gold') return 'gold';
    if (isPremium) return 'gold';
    return 'free';
  }

  static bool hasBadge({String? tier, bool isPremium = false}) {
    return resolveEffectiveTier(tier: tier, isPremium: isPremium) != 'free';
  }

  @override
  Widget build(BuildContext context) {
    final effective = resolveEffectiveTier(tier: tier, isPremium: isPremium);
    if (effective == 'free') return const SizedBox.shrink();

    final isPlatinum = effective == 'platinum';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color bg;
    final Color fg;
    final Border? border;

    if (onPhoto) {
      if (isPlatinum) {
        bg = Colors.white;
        fg = AppColors.black;
        border = Border.all(color: Colors.white, width: 0.8);
      } else {
        bg = Colors.black.withValues(alpha: 0.72);
        fg = Colors.white;
        border = Border.all(color: Colors.white54, width: 0.8);
      }
    } else if (isPlatinum) {
      bg = isDark ? Colors.white : AppColors.black;
      fg = isDark ? AppColors.black : Colors.white;
      border = null;
    } else {
      bg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
      fg = isDark ? Colors.white : AppColors.black;
      border = Border.all(
        color: isDark ? Colors.white38 : AppColors.textSecondary.withValues(alpha: 0.6),
        width: 0.9,
      );
    }

    final IconData icon = isPlatinum ? Icons.workspace_premium_rounded : Icons.star_rounded;

    if (size == TierBadgeSize.micro) {
      return Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: border,
        ),
        child: Icon(icon, size: 11, color: fg),
      );
    }

    final isRegular = size == TierBadgeSize.regular;
    final double iconSize = isRegular ? 13 : 11.5;
    final double fontSize = isRegular ? 10 : 9;
    final EdgeInsets padding = isRegular
        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5)
        : const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: border,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: fg),
          const SizedBox(width: 3),
          Text(
            isPlatinum ? 'PLATINUM' : 'GOLD',
            style: GoogleFonts.outfit(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.5,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}
