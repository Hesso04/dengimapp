import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/system_config_provider.dart';
import '../theme/app_colors.dart';

/// Yeni kullanıcılar uygulamada biraz gezindikten sonra mağazada değerlendirme isteyen akıllı servis.
class AppReviewService {
  static final AppReviewService _instance = AppReviewService._internal();
  factory AppReviewService() => _instance;
  AppReviewService._internal();

  static const _kOpenCount = 'review_open_count';
  static const _kInteractions = 'review_interactions';
  static const _kLastShownMs = 'review_last_shown_ms';
  static const _kDone = 'review_done';
  static const _kNever = 'review_never';

  static const int _minInteractions = 4;
  static const int _minOpens = 2;
  static const Duration _cooldown = Duration(days: 14);

  bool _dialogShowingThisSession = false;

  Future<void> recordAppOpen() async {
    final prefs = await SharedPreferences.getInstance();
    final opens = (prefs.getInt(_kOpenCount) ?? 0) + 1;
    await prefs.setInt(_kOpenCount, opens);
  }

  Future<void> recordInteraction(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final interactions = (prefs.getInt(_kInteractions) ?? 0) + 1;
    await prefs.setInt(_kInteractions, interactions);
    if (context.mounted) {
      await maybePromptReview(context);
    }
  }

  Future<void> maybePromptReview(BuildContext context) async {
    if (_dialogShowingThisSession) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kDone) == true || prefs.getBool(_kNever) == true) return;

    final lastShownMs = prefs.getInt(_kLastShownMs) ?? 0;
    if (lastShownMs > 0) {
      final elapsed = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastShownMs));
      if (elapsed < _cooldown) return;
    }

    final opens = prefs.getInt(_kOpenCount) ?? 0;
    final interactions = prefs.getInt(_kInteractions) ?? 0;
    if (interactions < _minInteractions && opens < _minOpens) return;

    if (!context.mounted) return;
    _dialogShowingThisSession = true;
    await prefs.setInt(_kLastShownMs, DateTime.now().millisecondsSinceEpoch);

    await showReviewDialog(context);
  }

  Future<void> showReviewDialog(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.cardDark : Colors.white;
    final fg = isDark ? Colors.white : AppColors.black;
    final muted = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final config = context.read<SystemConfigProvider>();
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final storeUrl = isIos ? config.appStoreUrl : config.playStoreUrl;
    final storeName = isIos ? 'App Store' : 'Play Store';

    int selectedStars = 5;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: bg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: border),
            ),
            titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
            contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            title: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: border),
                  ),
                  child: Icon(Icons.star_rounded, color: fg, size: 28),
                ),
                const SizedBox(height: 14),
                Text(
                  'Dengim\'i Beğendin mi?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: fg,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Deneyimini puanlayarak uygulamayı geliştirmemize yardımcı olabilirsin.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: muted,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final star = index + 1;
                    final active = star <= selectedStars;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setDialogState(() => selectedStars = star);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: AnimatedScale(
                          scale: active ? 1.12 : 0.96,
                          duration: const Duration(milliseconds: 140),
                          child: Icon(
                            active ? Icons.star_rounded : Icons.star_outline_rounded,
                            size: 36,
                            color: active ? fg : muted.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(_kDone, true);
                    if (dialogCtx.mounted) Navigator.pop(dialogCtx);

                    if (selectedStars >= 4) {
                      final uri = Uri.parse(
                        storeUrl.isNotEmpty
                            ? storeUrl
                            : 'https://play.google.com/store/apps/details?id=dengim.kim',
                      );
                      try {
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        }
                      } catch (_) {}
                    } else if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Geri bildirimin için teşekkürler! Ayarlar → Yardım ve Destek üzerinden bize yazabilirsin.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: fg,
                    foregroundColor: bg,
                    minimumSize: const Size(double.infinity, 48),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    selectedStars >= 4 ? '$storeName\'da Değerlendir' : 'Geri Bildirim Gönder',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogCtx),
                      child: Text(
                        'Daha Sonra',
                        style: GoogleFonts.outfit(color: muted, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text('•', style: TextStyle(color: muted.withValues(alpha: 0.4))),
                    TextButton(
                      onPressed: () async {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setBool(_kNever, true);
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                      },
                      child: Text(
                        'Tekrar Gösterme',
                        style: GoogleFonts.outfit(color: muted, fontSize: 12.5, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
