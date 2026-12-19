import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/user_provider.dart';
import '../../../core/providers/discovery_provider.dart';
import 'advanced_filters_modal.dart';
import 'discover_search_sheet.dart';
import 'filter_bottom_sheet.dart';
import '../../main/main_scaffold.dart';
import '../../notifications/notifications_screen.dart';

class DiscoverHeader extends StatelessWidget {
  final FilterSettings filterSettings;
  final ValueChanged<FilterSettings> onFiltersApplied;

  const DiscoverHeader({
    super.key,
    required this.filterSettings,
    required this.onFiltersApplied,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.scaffoldDark : AppColors.scaffold;
    final fgColor = isDark ? Colors.white : AppColors.black;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(bottom: BorderSide(color: borderColor, width: 0.8)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Orta: Sade DENGİM wordmark (mutlak ortalanmış)
              IgnorePointer(
                child: Text(
                  'DENGİM',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: fgColor,
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Sol: Kullanıcı avatarı + Profil Ara
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Consumer<UserProvider>(
                        builder: (context, userProvider, _) {
                          final user = userProvider.currentUser;
                          final initial = user?.name.isNotEmpty == true
                              ? user!.name[0].toUpperCase()
                              : '?';

                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              MainScaffold.navigateToTabByName(context, 'profile');
                            },
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: borderColor, width: 1),
                              ),
                              child: ClipOval(
                                child: user?.photoUrls != null && user!.photoUrls!.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: user.photoUrls!.first,
                                        fit: BoxFit.cover,
                                        placeholder: (_, __) => _monochromePlaceholder(initial, isDark),
                                        errorWidget: (_, __, ___) => _monochromePlaceholder(initial, isDark),
                                      )
                                    : _monochromePlaceholder(initial, isDark),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildHeaderIcon(
                        context,
                        Icons.search_rounded,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          DiscoverSearchSheet.show(context);
                        },
                      ),
                    ],
                  ),

                  // Sağ: Bildirimler ve Filtre (eşit 40x40 boyut)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Consumer<UserProvider>(
                        builder: (context, userProvider, _) {
                          final uid = userProvider.currentUser?.uid;
                          if (uid == null) {
                            return _buildHeaderIcon(
                              context,
                              Icons.notifications_none_rounded,
                              onTap: () => _openNotifications(context),
                            );
                          }

                          return StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .doc(uid)
                                .collection('notifications')
                                .where('isRead', isEqualTo: false)
                                .snapshots(),
                            builder: (context, snapshot) {
                              final hasUnread = snapshot.hasData && snapshot.data!.docs.isNotEmpty;

                              return Stack(
                                children: [
                                  _buildHeaderIcon(
                                    context,
                                    Icons.notifications_none_rounded,
                                    onTap: () => _openNotifications(context),
                                  ),
                                  if (hasUnread)
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: fgColor,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isDark ? AppColors.surfaceDark : Colors.white,
                                            width: 1.2,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildHeaderIcon(
                        context,
                        Icons.tune_rounded,
                        isAccent: true,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          openAdvancedFilters(
                            context,
                            filterSettings: filterSettings,
                            onFiltersApplied: onFiltersApplied,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void openAdvancedFilters(
    BuildContext context, {
    required FilterSettings filterSettings,
    required ValueChanged<FilterSettings> onFiltersApplied,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: AdvancedFiltersModal(
          isPremium: context.read<UserProvider>().currentUser?.isPremium ?? false,
          currentFilters: filterSettings.toMap(),
          onApplyFilters: (filters) {
            final List<String> interests = filters['interests'] != null
                ? List<String>.from(filters['interests'])
                : [];

            final newSettings = FilterSettings(
              gender: filters['gender'] ?? 'all',
              ageRange: RangeValues(
                (filters['minAge'] ?? 18).toDouble().clamp(18.0, 80.0),
                (filters['maxAge'] ?? 50).toDouble().clamp(18.0, 80.0),
              ),
              distance: (filters['maxDistance'] ?? 100).toDouble().clamp(1.0, 500.0),
              interests: interests,
              verifiedOnly: filters['verifiedOnly'] ?? false,
              hasPhotoOnly: filters['hasPhotoOnly'] ?? true,
              onlineOnly: filters['onlineOnly'] ?? false,
              relationshipGoal: filters['relationshipGoal'],
            );

            onFiltersApplied(newSettings);

            context.read<DiscoveryProvider>().loadDiscoveryUsers(
              gender: filters['gender'] ?? 'all',
              minAge: filters['minAge'] ?? 18,
              maxAge: filters['maxAge'] ?? 50,
              interests: interests.isNotEmpty ? interests : null,
              maxDistance: filters['maxDistance'],
              verifiedOnly: filters['verifiedOnly'] ?? false,
              hasPhotoOnly: filters['hasPhotoOnly'] ?? true,
              onlineOnly: filters['onlineOnly'] ?? false,
              relationshipGoal: filters['relationshipGoal'],
              forceRefresh: true,
            );
          },
        ),
      ),
    );
  }

  void _openNotifications(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationsScreen()),
    );
  }

  Widget _monochromePlaceholder(String initial, bool isDark) {
    return Container(
      color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      child: Center(
        child: Text(
          initial,
          style: GoogleFonts.outfit(
            color: isDark ? Colors.white : AppColors.black,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderIcon(
    BuildContext context,
    IconData icon, {
    required VoidCallback onTap,
    bool isAccent = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isAccent
        ? (isDark ? Colors.white : AppColors.black)
        : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight);
    final iconColor = isAccent
        ? (isDark ? AppColors.black : Colors.white)
        : (isDark ? Colors.white : AppColors.black);
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: isAccent ? null : Border.all(color: borderColor, width: 1),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
    );
  }
}
