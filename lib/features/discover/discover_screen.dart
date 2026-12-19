import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';
import '../auth/models/user_profile.dart';
import '../auth/services/profile_service.dart';
import '../../core/utils/log_service.dart';
import 'widgets/filter_bottom_sheet.dart';

/// Keşfet Ekranı - Tinder tarzı Swipe Kartlar
import 'package:provider/provider.dart';
import '../../core/providers/discovery_provider.dart';
import '../../core/providers/user_provider.dart';
import '../../core/providers/credit_provider.dart';
import '../../core/services/credit_service.dart';
import '../../core/services/app_review_service.dart';
import '../../core/constants/tier_limits.dart';
import '../../core/widgets/tactile_scale.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../payment/premium_offer_screen.dart';
import '../../core/widgets/premium_required_modal.dart';
import 'user_profile_detail_screen.dart';
import '../chats/services/chat_service.dart';
import '../chats/screens/chat_detail_screen.dart';
import 'widgets/discover_header.dart';
import 'widgets/discover_empty_state.dart';
import 'widgets/match_overlay.dart';
import 'widgets/discover_user_card.dart';
import 'widgets/feature_action_modal.dart';
import '../../core/widgets/shimmer_card.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final Set<String> _dismissedUserIds = {};
  final Set<String> _animatingUserIds = {};
  final Map<String, String> _animatingActions = {};
  final List<String> _historyOfSwipedUserIds = [];
  
  FilterSettings _filterSettings = FilterSettings();
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  void _loadInitialData() {
    try {
      context.read<DiscoveryProvider>().loadDiscoveryUsers(
        gender: _filterSettings.gender,
        minAge: _filterSettings.ageRange.start.toInt(),
        maxAge: _filterSettings.ageRange.end.toInt(),
        interests: _filterSettings.interests.isNotEmpty ? _filterSettings.interests : null,
        maxDistance: _filterSettings.distance.toInt(),
        verifiedOnly: _filterSettings.verifiedOnly,
        hasPhotoOnly: _filterSettings.hasPhotoOnly,
        onlineOnly: _filterSettings.onlineOnly,
        relationshipGoal: _filterSettings.relationshipGoal,
      );
    } catch (e) {
      LogService.e("Failed to load initial discovery data", e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kullanıcılar yüklenemedi. Lütfen internet bağlantınızı kontrol edin.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Pull-to-refresh fonksiyonu
  Future<void> _refreshData() async {
    if (_isRefreshing) return;
    
    setState(() => _isRefreshing = true);
    
    try {
      // Haptic feedback
      HapticFeedback.mediumImpact();
      
      // Kullanıcıları yenile
      await context.read<DiscoveryProvider>().loadDiscoveryUsers(
        gender: _filterSettings.gender,
        minAge: _filterSettings.ageRange.start.toInt(),
        maxAge: _filterSettings.ageRange.end.toInt(),
        interests: _filterSettings.interests.isNotEmpty ? _filterSettings.interests : null,
        maxDistance: _filterSettings.distance.toInt(),
        verifiedOnly: _filterSettings.verifiedOnly,
        hasPhotoOnly: _filterSettings.hasPhotoOnly,
        onlineOnly: _filterSettings.onlineOnly,
        relationshipGoal: _filterSettings.relationshipGoal,
        forceRefresh: true,
      );
      
      if (mounted) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Yenilendi',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ],
            ),
            backgroundColor: isDark ? const Color(0xFF121418) : Colors.white,
            duration: const Duration(milliseconds: 1200),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE), width: 1.0),
            ),
            margin: const EdgeInsets.only(bottom: 24, left: 40, right: 40),
          ),
        );
      }
    } catch (e) {
      LogService.e("Refresh error", e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Yenileme başarısız oldu'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _onLikeUser(UserProfile user) async {
    await _performSwipeAction(user, 'like');
  }

  Future<void> _onDislikeUser(UserProfile user) async {
    await _performSwipeAction(user, 'dislike');
  }

  Future<void> _onSuperLikeUser(UserProfile user) async {
    final userProvider = context.read<UserProvider>();
    final currentUser = userProvider.currentUser;
    final userTier = currentUser?.subscriptionTier ?? 'free';

    if (TierLimits.canSuperLike(userTier)) {
      await _performSuperLike(user);
    } else {
      if (mounted) {
        FeatureActionModal.show(
          context: context,
          featureType: DiscoverFeatureType.superLike,
          onActivated: () {
            _performSuperLike(user, paidOverride: true);
          },
        );
      }
    }
  }

  Future<void> _performSuperLike(UserProfile user, {bool paidOverride = false}) async {
    await _performSwipeAction(user, 'super_like', paidOverride: paidOverride);
  }

  Future<void> _performSwipeAction(
    UserProfile user,
    String action, {
    bool paidOverride = false,
  }) async {
    if (_animatingUserIds.contains(user.uid)) return;
    HapticFeedback.mediumImpact();
    
    setState(() {
      _animatingUserIds.add(user.uid);
      _animatingActions[user.uid] = action;
      _historyOfSwipedUserIds.add(user.uid);
    });

    final discoveryProvider = context.read<DiscoveryProvider>();
    final userProvider = context.read<UserProvider>();
    final userTier = userProvider.currentUser?.subscriptionTier ?? 'free';

    try {
      final result = await discoveryProvider.swipeUser(
        user.uid,
        action,
        userTier: userTier,
        paidOverride: paidOverride,
      );

      if (!result.success && action != 'dislike') {
        setState(() {
          _animatingUserIds.remove(user.uid);
          _animatingActions.remove(user.uid);
          _historyOfSwipedUserIds.remove(user.uid);
        });
        if (mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumOfferScreen()));
        }
        return;
      }

      // Check if it was a match.
      final isMatch = result.isMatch;
      if (isMatch) {
        _showMatchAnimation(user);
      } else if (mounted) {
        AppReviewService().recordInteraction(context);
      }
    } catch (e) {
      LogService.e("Swipe action failed for list view", e);
      setState(() {
        _animatingUserIds.remove(user.uid);
        _animatingActions.remove(user.uid);
        _historyOfSwipedUserIds.remove(user.uid);
      });
    }
  }

  Future<void> _performUndo() async {
    if (_historyOfSwipedUserIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Geri alınacak bir hareket bulunamadı.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final userProvider = context.read<UserProvider>();
    final currentUser = userProvider.currentUser;
    final tier = currentUser?.subscriptionTier ?? 'free';

    if (TierLimits.canUndo(tier)) {
      await _executeUndo();
    } else {
      if (mounted) {
        FeatureActionModal.show(
          context: context,
          featureType: DiscoverFeatureType.rewind,
          onActivated: () {
            _executeUndo();
          },
        );
      }
    }
  }

  Future<void> _executeUndo() async {
    final targetUid = _historyOfSwipedUserIds.removeLast();
    final myUid = context.read<UserProvider>().currentUser?.uid;
    context.read<DiscoveryProvider>().unseeUser(targetUid);
    setState(() {
      _dismissedUserIds.remove(targetUid);
      _animatingUserIds.remove(targetUid);
      _animatingActions.remove(targetUid);
    });

    try {
      if (myUid != null) {
        final firestore = FirebaseFirestore.instance;
        await firestore
            .collection('users')
            .doc(myUid)
            .collection('swipes')
            .doc(targetUid)
            .delete();
        // Also remove outgoing like doc so undo truly reverses a like
        await firestore
            .collection('users')
            .doc(targetUid)
            .collection('likes')
            .doc(myUid)
            .delete()
            .catchError((_) {});
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Son işlem geri alındı.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      LogService.e("Undo action failed", e);
    }
  }

  void _showMatchAnimation(UserProfile user) {
    HapticFeedback.heavyImpact();
    setState(() {
      _matchedUser = user;
      _showMatch = true;
    });
  }

  UserProfile? _matchedUser;
  bool _showMatch = false;

  @override
  void dispose() {
    super.dispose();
  }

  void _onUndo() {
    _performUndo();
  }

  void _onBoost() async {
    final userProvider = context.read<UserProvider>();
    final currentUser = userProvider.currentUser;
    final tier = currentUser?.subscriptionTier ?? 'free';
    
    // Check if already boosted
    if (currentUser?.isBoosted ?? false) {
       ScaffoldMessenger.of(context).showSnackBar(
         const SnackBar(content: Text('Zaten bir boost aktif!'))
       );
       return;
    }

    if (TierLimits.canBoost(tier)) {
      _showBoostActivationDialog();
    } else {
      if (mounted) {
        FeatureActionModal.show(
          context: context,
          featureType: DiscoverFeatureType.boost,
          onActivated: () {
            _showBoostActivationDialog();
          },
        );
      }
    }
  }

  void _showBoostActivationDialog() {
    final outerContext = context;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.cardDark : Colors.white;
    final elementColor = isDark ? Colors.white : AppColors.black;
    final subtitleColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor, width: 1.0),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.bolt_rounded, color: elementColor, size: 22),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                'Profilini Öne Çıkar',
                style: GoogleFonts.outfit(
                  color: elementColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          '30 dakika boyunca profilin daha fazla kişi tarafından görülecek ve eşleşme şansın artacak.',
          style: GoogleFonts.outfit(
            color: subtitleColor,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'İptal',
              style: GoogleFonts.outfit(color: subtitleColor, fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final ok = await outerContext.read<DiscoveryProvider>().activateBoost();
              if (!outerContext.mounted) return;
              if (ok) {
                HapticFeedback.heavyImpact();
                await outerContext.read<UserProvider>().loadCurrentUser();
                if (!outerContext.mounted) return;
                ScaffoldMessenger.of(outerContext).showSnackBar(
                  const SnackBar(
                    content: Text('Öne Çıkarma aktif. Profilin 30 dakika boyunca üst sıralarda gösterilecek.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              } else {
                ScaffoldMessenger.of(outerContext).showSnackBar(
                  const SnackBar(
                    content: Text('Öne Çıkarma etkinleştirilemedi. Lütfen tekrar deneyin.'),
                    backgroundColor: AppColors.error,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? Colors.white : AppColors.black,
              foregroundColor: isDark ? AppColors.black : Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              'Aktifleştir',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _dismissMatch() {
    setState(() {
      _showMatch = false;
      _matchedUser = null;
    });
  }

  void _showFilters() {
    DiscoverHeader.openAdvancedFilters(
      context,
      filterSettings: _filterSettings,
      onFiltersApplied: (settings) {
        setState(() => _filterSettings = settings);
      },
    );
  }

  Widget _buildQuickActionsBar(BuildContext context, bool isDark) {
    final surface = isDark ? AppColors.cardDark : Colors.white;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final fg = isDark ? Colors.white : AppColors.black;
    final muted = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final hasUndo = _historyOfSwipedUserIds.isNotEmpty;
    final isBoosted = context.watch<UserProvider>().currentUser?.isBoosted ?? false;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: TactileScale(
              scaleFactor: 0.96,
              haptic: hasUndo,
              onTap: hasUndo ? _onUndo : null,
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border, width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.undo_rounded, size: 17, color: hasUndo ? fg : muted.withValues(alpha: 0.5)),
                    const SizedBox(width: 6),
                    Text(
                      'Geri Al',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: hasUndo ? fg : muted.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TactileScale(
              scaleFactor: 0.96,
              haptic: true,
              onTap: _onBoost,
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: isBoosted ? (isDark ? Colors.white : AppColors.black) : surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isBoosted ? Colors.transparent : border, width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      size: 18,
                      color: isBoosted ? (isDark ? AppColors.black : Colors.white) : fg,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isBoosted ? 'Öne Çıkarma Aktif' : 'Öne Çıkar',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isBoosted ? (isDark ? AppColors.black : Colors.white) : fg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNonPremiumBanner(BuildContext context, bool isDark) {
    final user = context.watch<UserProvider>().currentUser;
    final isGold = user?.subscriptionTier == 'gold';
    final cardBg = isDark ? AppColors.cardDark : Colors.white;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final fg = isDark ? Colors.white : AppColors.black;
    final muted = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    final title = isGold ? "Platinum Üyelik" : "Gold & Platinum";
    final subtitle = isGold
        ? "Sınırsız Süper Beğeni ve Geri Al"
        : "Sınırsız beğeni ve seni beğenenleri gör";
    final buttonText = isGold ? "Yükselt" : "İncele";

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PremiumOfferScreen()),
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.workspace_premium_outlined, color: fg, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: isDark ? Colors.white : AppColors.black,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                buttonText,
                style: GoogleFonts.outfit(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.black : Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onCardTap(UserProfile user) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserProfileDetailScreen(
          user: user,
          heroTag: 'discover_photo_${user.uid}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);
    final elementColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Consumer<DiscoveryProvider>(
        builder: (context, provider, child) {
          final visibleUsers = provider.users.where((u) => !_dismissedUserIds.contains(u.uid)).toList();
          final visibleUsersCount = visibleUsers.where((u) => !_animatingUserIds.contains(u.uid)).length;

          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: _refreshData,
                color: elementColor,
                backgroundColor: theme.colorScheme.surface,
                displacement: 40,
                strokeWidth: 3,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          DiscoverHeader(
                            filterSettings: _filterSettings,
                            onFiltersApplied: (settings) {
                              setState(() => _filterSettings = settings);
                            },
                          ),
                          if ((context.watch<UserProvider>().currentUser?.subscriptionTier ?? 'free') != 'platinum')
                            _buildNonPremiumBanner(context, isDark),
                          _buildQuickActionsBar(context, isDark),
                        ],
                      ),
                    ),
                    if (provider.isLoading && !_isRefreshing)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => const Padding(
                              padding: EdgeInsets.only(bottom: 16),
                              child: ShimmerCard(height: 460),
                            ),
                            childCount: 2,
                          ),
                        ),
                      )
                    else if (visibleUsersCount == 0)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: DiscoverEmptyState(onShowFilters: _showFilters),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final user = visibleUsers[index];
                              final isAnimating = _animatingUserIds.contains(user.uid);
                              final swipeAction = _animatingActions[user.uid] ?? 'like';

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: StaggeredEntrance(
                                  index: index,
                                  child: AnimatedDismissibleCard(
                                    key: ValueKey('dismiss_${user.uid}'),
                                    isDismissed: isAnimating,
                                    direction: swipeAction,
                                    onDismissFinished: () {
                                      setState(() {
                                        _animatingUserIds.remove(user.uid);
                                        _animatingActions.remove(user.uid);
                                        _dismissedUserIds.add(user.uid);
                                      });
                                    },
                                    child: DiscoverUserCard(
                                      user: user,
                                      onTap: () => _onCardTap(user),
                                      onLike: () => _onLikeUser(user),
                                      onDislike: () => _onDislikeUser(user),
                                      onSuperLike: () => _onSuperLikeUser(user),
                                    ),
                                  ),
                                ),
                              );
                            },
                            childCount: visibleUsers.length,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Refresh indicator overlay
              if (_isRefreshing)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 60,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor, width: 1.0),
                        boxShadow: isDark ? null : [AppColors.neoShadowSmall],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: elementColor),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'YENİLENİYOR...',
                            style: GoogleFonts.outfit(
                              color: elementColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Match overlay (B&W)
              if (_showMatch && _matchedUser != null)
                MatchOverlay(
                  matchedUser: _matchedUser!,
                  onDismiss: _dismissMatch,
                  onMessage: () async {
                    final matched = _matchedUser!;
                    _dismissMatch();
                    try {
                      final chatId = await ChatService().startChat(matched.uid);
                      if (!mounted) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatDetailScreen(
                            chatId: chatId,
                            otherUserId: matched.uid,
                            otherUserName: matched.name,
                            otherUserAvatar: matched.imageUrl,
                          ),
                        ),
                      );
                    } catch (e) {
                      LogService.e("Failed to open chat from match overlay", e);
                    }
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

class AnimatedDismissibleCard extends StatefulWidget {
  final Widget child;
  final bool isDismissed;
  final String direction; // 'like' | 'dislike' | 'super_like'
  final VoidCallback onDismissFinished;

  const AnimatedDismissibleCard({
    super.key,
    required this.child,
    required this.isDismissed,
    this.direction = 'like',
    required this.onDismissFinished,
  });

  @override
  State<AnimatedDismissibleCard> createState() => _AnimatedDismissibleCardState();
}

class _AnimatedDismissibleCardState extends State<AnimatedDismissibleCard> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _heightFactor;
  late final Animation<double> _opacity;
  late final Animation<double> _slideProgress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _slideProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.72, curve: Curves.easeInCubic),
    );
    _heightFactor = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.32, 1.0, curve: Curves.easeInOutCubic),
      ),
    );
    _opacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.85, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedDismissibleCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isDismissed && !oldWidget.isDismissed) {
      _controller.forward().then((_) => widget.onDismissFinished());
    } else if (!widget.isDismissed && oldWidget.isDismissed) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        if (_heightFactor.value == 0) return const SizedBox.shrink();
        final p = _slideProgress.value;
        final double dx;
        final double dy;
        final double angle;
        if (widget.direction == 'dislike') {
          dx = -90.0 * p;
          dy = 12.0 * p;
          angle = -0.06 * p;
        } else if (widget.direction == 'super_like') {
          dx = 0.0;
          dy = -75.0 * p;
          angle = 0.0;
        } else {
          dx = 90.0 * p;
          dy = 12.0 * p;
          angle = 0.06 * p;
        }
        return Opacity(
          opacity: _opacity.value,
          child: SizeTransition(
            sizeFactor: _heightFactor,
            axis: Axis.vertical,
            child: Transform.translate(
              offset: Offset(dx, dy),
              child: Transform.rotate(
                angle: angle,
                child: child,
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}


