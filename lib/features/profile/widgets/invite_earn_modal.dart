import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/models/user_profile.dart';

class InviteEarnModal extends StatefulWidget {
  final UserProfile user;
  const InviteEarnModal({super.key, required this.user});

  static void show(BuildContext context, UserProfile user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => InviteEarnModal(user: user),
    );
  }

  @override
  State<InviteEarnModal> createState() => _InviteEarnModalState();
}

class _InviteEarnModalState extends State<InviteEarnModal> {
  late final String _code;

  @override
  void initState() {
    super.initState();
    _code = widget.user.referralCode.trim().isNotEmpty
        ? widget.user.referralCode.trim().toUpperCase()
        : UserProfile.generateReferralCode(widget.user.uid);
    _ensureReferralCodePersisted();
  }

  /// Paylaşılan kodun her zaman Firestore'da kayıtlı olmasını garanti eder.
  Future<void> _ensureReferralCodePersisted() async {
    if (widget.user.uid.isEmpty) return;
    try {
      final docRef = FirebaseFirestore.instance.collection('users').doc(widget.user.uid);
      final snap = await docRef.get();
      if (!snap.exists) return;
      final existing = snap.data()?['referralCode']?.toString().trim() ?? '';
      if (existing.isEmpty) {
        await docRef.update({'referralCode': _code});
      }
    } catch (_) {}
  }

  void _shareReferralCode() {
    final String shareText =
        'Dengim uygulamasında bana katıl! Kayıt olurken davet kodumu kullan ve +10 kredi kazan: $_code\nİndir: https://play.google.com/store/apps/details?id=dengim.kim';
    Share.share(shareText);
  }

  void _copyToClipboard(BuildContext context) {
    Clipboard.setData(ClipboardData(text: _code));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Referans kodu panoya kopyalandı.',
          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF18181B),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.cardDark : Colors.white;
    final textColor = isDark ? Colors.white : AppColors.black;
    final mutedColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;

    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        24 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surfaceColor,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.card_giftcard_rounded, size: 38, color: textColor),
          ),
          const SizedBox(height: 16),
          Text(
            'Davet Et & Kredi Kazan',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Arkadaşlarını Dengim\'e davet et. Her katılan arkadaşın için +15 kredi kazan, arkadaşın da +10 hoş geldin kredisi kazansın.',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 13.5,
              color: mutedColor,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor, width: 1.2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ÖZEL DAVET KODUN',
                      style: GoogleFonts.outfit(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: mutedColor,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _code,
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.copy_rounded, color: textColor),
                  onPressed: () => _copyToClipboard(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _shareReferralCode,
            icon: const Icon(Icons.share_rounded, size: 19),
            label: Text(
              'Arkadaşlarınla Paylaş',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? Colors.white : AppColors.black,
              foregroundColor: isDark ? AppColors.black : Colors.white,
              minimumSize: const Size(double.infinity, 52),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}
