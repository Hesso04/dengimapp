import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../auth/models/user_profile.dart';
import '../chats/screens/chat_detail_screen.dart';
import '../chats/services/chat_service.dart';
import '../payment/premium_offer_screen.dart';

import 'package:provider/provider.dart';
import '../../core/providers/likes_provider.dart';
import '../../core/providers/badge_provider.dart';
import '../../core/providers/user_provider.dart';
import '../../core/providers/subscription_provider.dart';
import '../../core/widgets/tier_badge.dart';
import '../../core/widgets/tactile_scale.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../ads/services/ad_service.dart';
import 'dart:developer' as dev;
import 'package:cached_network_image/cached_network_image.dart';


class LikesScreen extends StatefulWidget {
  const LikesScreen({super.key});

  @override
  State<LikesScreen> createState() => _LikesScreenState();
}

class _LikesScreenState extends State<LikesScreen> {
  int _activeTab = 0; // 0: Seni Beğenenler, 1: Eşleşmeler
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  bool _onlyOnline = false;
  final Set<String> _unlockedLikeUserIds = {};

  void _showLikeUnlockModal(BuildContext context, UserProfile user) {
    final outerContext = this.context;
    final isDark = Theme.of(outerContext).brightness == Brightness.dark;

    showModalBottomSheet(
      context: outerContext,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF14161B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: isDark ? const Color(0xFF2D313E) : const Color(0xFFEEEEEE)),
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
                  color: AppColors.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.favorite_rounded, color: AppColors.primary, size: 36),
              ),
              const SizedBox(height: 16),
              Text(
                'BEĞENEN PROFİLİ GÖR',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Seni beğenen bu profili açmak için 1 kısa reklam izle veya Platinum üyeliğe geç!',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 24),

              // Option 1: Watch Ad
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  final tier = outerContext.read<SubscriptionProvider>().currentTier;
                  AdService().showRewardedAdForSeeLikes(
                    tier: tier,
                    onAdUnavailable: () {
                      if (!mounted) return;
                      ScaffoldMessenger.of(outerContext).showSnackBar(
                        const SnackBar(
                          content: Text('Reklam şu an yüklenemedi, lütfen biraz sonra tekrar dene.'),
                          backgroundColor: AppColors.error,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    onReward: () {
                      if (mounted) {
                        setState(() {
                          _unlockedLikeUserIds.add(user.uid);
                        });
                        ScaffoldMessenger.of(outerContext).showSnackBar(
                          const SnackBar(
                            content: Text('🎉 Beğeni Kartı Açıldı!'),
                            backgroundColor: AppColors.success,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 3,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.play_circle_fill_rounded, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      'REKLAM İZLE VE BEĞENİYİ AÇ',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Option 2: Subscription Upgrade
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    outerContext,
                    MaterialPageRoute(builder: (_) => const PremiumOfferScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD700),
                  foregroundColor: Colors.black,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 2,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.workspace_premium_rounded, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      '👑 PLATINUM AL (TÜMÜNÜ GÖR)',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<LikesProvider>();
      provider.initStreams(); // Gerçek zamanlı dinleme
      provider.loadMatches();
      provider.loadLikedMeUsers();
      
      // Bildirimleri temizle
      if (mounted) {
        context.read<BadgeProvider>().markLikesAsViewed();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openMatchChat(UserProfile user) async {
    HapticFeedback.lightImpact();
    try {
      final chatId = await ChatService().startChat(user.uid);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            chatId: chatId,
            otherUserId: user.uid,
            otherUserName: user.name,
            otherUserAvatar: user.imageUrl,
          ),
        ),
      );
    } catch (e, st) {
      dev.log('LikesScreen _openMatchChat failed', error: e, stackTrace: st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sohbet başlatılamadı. Lütfen tekrar deneyin.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Consumer<LikesProvider>(
        builder: (context, provider, child) {
          return SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                _buildTabs(),

                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: provider.isLoading
                        ? Center(
                            key: const ValueKey('likes_loading'),
                            child: CircularProgressIndicator(color: isDark ? Colors.white : AppColors.black),
                          )
                        : CustomScrollView(
                            key: ValueKey('likes_tab_$_activeTab'),
                            physics: const BouncingScrollPhysics(),
                    slivers: [
                      if (_activeTab == 1) ...[
                        // Eşleşmeler Listesi (Grid)
                        if (provider.matches.isEmpty)
                          SliverToBoxAdapter(
                            child: _buildEmptyMatches(),
                          )
                        else
                        SliverPadding(
                          padding: const EdgeInsets.all(20),
                          sliver: SliverGrid(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.75,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => StaggeredEntrance(
                                index: index,
                                child: _UnlockedLikeCard(
                                  user: provider.matches[index],
                                  showActions: false, // Eşleşmelerde aksiyon yok
                                ),
                              ),
                              childCount: provider.matches.length,
                            ),
                          ),
                        ),
                      ] else ...[
                        // Seni Beğenenler Section
                        SliverToBoxAdapter(
                          child: _buildNewMatchesSection(provider.matches),
                        ),
                        Consumer<UserProvider>(
                          builder: (context, userProvider, _) {
                            final canSeeAllLikes = userProvider.currentUser?.hasUnlockedLikes ?? false;
                            
                            if (!canSeeAllLikes) {
                              return SliverMainAxisGroup(
                                slivers: [
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "SENİ BEĞENENLER",
                                            style: GoogleFonts.outfit(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                              color: theme.colorScheme.onSurface,
                                            ),
                                          ),
                                          Icon(Icons.lock_outline_rounded, color: isDark ? Colors.white : AppColors.black, size: 16),
                                        ],
                                      ),
                                    ),
                                  ),
                                   SliverToBoxAdapter(
                                    child: _buildSearchAndFilter(false),
                                  ),
                                  SliverPadding(
                                    padding: const EdgeInsets.symmetric(horizontal: 20),
                                    sliver: SliverGrid(
                                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        childAspectRatio: 0.75,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                      ),
                                      delegate: SliverChildBuilderDelegate(
                                        (context, index) {
                                          final user = provider.likedMeUsers[index];
                                          final isUnlocked = _unlockedLikeUserIds.contains(user.uid);

                                          if (isUnlocked) {
                                            return StaggeredEntrance(
                                              index: index,
                                              child: _UnlockedLikeCard(user: user),
                                            );
                                          }

                                          return StaggeredEntrance(
                                            index: index,
                                            child: _LockedLikeCard(
                                              onTap: () => _showLikeUnlockModal(context, user),
                                            ),
                                          );
                                        },
                                        childCount: provider.likedMeUsers.length,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }

                            return SliverMainAxisGroup(
                              slivers: [
                                SliverToBoxAdapter(
                                  child: _buildSearchAndFilter(canSeeAllLikes),
                                ),
                                SliverPadding(
                                  padding: const EdgeInsets.all(20),
                                  sliver: SliverGrid(
                                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      childAspectRatio: 0.75,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                    ),
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) {
                                        final allLikedUsers = provider.likedMeUsers;
                                        final filteredUsers = allLikedUsers.where((user) {
                                          final matchesSearch = user.name.toLowerCase().contains(_searchQuery.toLowerCase());
                                          final matchesOnline = !_onlyOnline || user.isOnline;
                                          return matchesSearch && matchesOnline;
                                        }).toList();
                                        
                                        if (index >= filteredUsers.length) return null;
                                        return StaggeredEntrance(
                                          index: index,
                                          child: _UnlockedLikeCard(user: filteredUsers[index]),
                                        );
                                      },
                                      childCount: provider.likedMeUsers.where((user) {
                                        final matchesSearch = user.name.toLowerCase().contains(_searchQuery.toLowerCase());
                                        final matchesOnline = !_onlyOnline || user.isOnline;
                                        return matchesSearch && matchesOnline;
                                      }).length,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        if (provider.likedMeUsers.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                              child: Column(
                                children: [
                                  Container(
                                    width: 120,
                                    height: 120,
                                    decoration: BoxDecoration(
                                      color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 1.0),
                                    ),
                                    child: Icon(Icons.favorite_outline_rounded, size: 52, color: isDark ? Colors.white : AppColors.black),
                                  ),
                                  const SizedBox(height: 32),
                                  Text(
                                    "PROFİLİNİ GÜÇLENDİR 💪",
                                    style: GoogleFonts.outfit(
                                      color: theme.colorScheme.onSurface, 
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    "Daha fazla fotoğraf ekle ve\nilgi çekici bir biyografi yaz.",
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.outfit(
                                      color: isDark ? Colors.white70 : AppColors.textSecondary, 
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 120)),
                    ],
                  ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchAndFilter(bool isPremium) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fillColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = theme.colorScheme.onSurface;
    final subColor = isDark ? Colors.white.withValues(alpha: 0.5) : AppColors.textSecondary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: fillColor,
                    borderRadius: BorderRadius.circular(AppColors.neoRadius),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val),
                    enabled: isPremium,
                    textAlignVertical: TextAlignVertical.center,
                    style: GoogleFonts.outfit(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded, color: AppColors.textSecondary, size: 18),
                      hintText: 'Beğenilerde ara...',
                      hintStyle: GoogleFonts.outfit(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      fillColor: Colors.transparent,
                      filled: true,
                      isCollapsed: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () {
                  if (!isPremium) {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const PremiumOfferScreen()));
                  } else {
                    setState(() => _onlyOnline = !_onlyOnline);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _onlyOnline ? AppColors.green : fillColor,
                    borderRadius: BorderRadius.circular(AppColors.neoRadius),
                    boxShadow: _onlyOnline ? [AppColors.neoShadowSmall] : [],
                  ),
                  child: Center(
                    child: Text(
                      'Online',
                      style: GoogleFonts.outfit(
                        color: _onlyOnline ? Colors.white : subColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!isPremium)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      color: isDark ? Colors.white70 : AppColors.black, size: 12),
                  const SizedBox(width: 6),
                  Text(
                    'Beğenileri filtrelemek için Platinum\'a yükselt',
                    style: GoogleFonts.outfit(
                      color: subColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNewMatchesSection(List<UserProfile> matches) {
    if (matches.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : Colors.white;
    final borderColor = isDark ? Colors.white10 : const Color(0xFFEEEEEE);
    final textColor = isDark ? Colors.white : Colors.black;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Text(
            "YENİ EŞLEŞMELER",
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : Colors.black,
              letterSpacing: 1.0,
            ),
          ),
        ),
        SizedBox(
          height: 150,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: matches.length,
            itemBuilder: (context, index) {
              final user = matches[index];
              return GestureDetector(
                onTap: () => _openMatchChat(user),
                child: Padding(
                  padding: const EdgeInsets.only(right: 16, bottom: 8),
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: borderColor, width: 1.0),
                              boxShadow: isDark ? [] : [AppColors.neoShadowSmall],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: CachedNetworkImage(
                                imageUrl: user.imageUrl,
                                width: 80,
                                height: 100,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  width: 80,
                                  height: 100,
                                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                                ),
                                errorWidget: (context, url, error) => Container(
                                  width: 80,
                                  height: 100,
                                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                                  child: Center(
                                    child: Text(
                                      user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                                      style: GoogleFonts.outfit(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (TierBadge.hasBadge(
                            tier: user.subscriptionTier,
                            isPremium: user.isPremium,
                          ))
                            Positioned(
                              top: 6,
                              right: 6,
                              child: TierBadge(
                                tier: user.subscriptionTier,
                                isPremium: user.isPremium,
                                size: TierBadgeSize.micro,
                                onPhoto: true,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        user.name.toUpperCase(),
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.colorScheme.onSurface;
    final bg = isDark ? AppColors.scaffoldDark : AppColors.scaffold;
    final iconBg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;

    final canPop = Navigator.canPop(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      color: bg,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (canPop)
            GestureDetector(
              onTap: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
              },
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(AppColors.neoRadius),
                ),
                child: Icon(Icons.arrow_back_ios_new_rounded, color: textColor, size: 18),
              ),
            )
          else
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isDark ? Colors.white : AppColors.black,
                borderRadius: BorderRadius.circular(AppColors.neoRadius),
              ),
              child: Icon(Icons.favorite_rounded, color: isDark ? AppColors.black : Colors.white, size: 20),
            ),
          Text(
            'Beğeniler',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: textColor,
              letterSpacing: -0.5,
            ),
          ),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              _showSortFilterModal();
            },
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isDark ? Colors.white : AppColors.black,
                borderRadius: BorderRadius.circular(AppColors.neoRadius),
              ),
              child: Icon(Icons.filter_list_rounded, color: isDark ? AppColors.black : Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  void _showSortFilterModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E1E24) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sıralama & Filtreleme',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.circle, color: AppColors.green, size: 16),
              title: Text('Sadece Çevrimiçiler', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black87)),
              trailing: Switch(
                value: _onlyOnline,
                onChanged: (val) {
                  setState(() => _onlyOnline = val);
                  Navigator.pop(ctx);
                },
                activeColor: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? AppColors.scaffoldDark : AppColors.scaffold;

    return Container(
      color: bg,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        children: [
          Expanded(child: _buildTabItem('Seni Beğenenler', 0)),
          const SizedBox(width: 10),
          Expanded(child: _buildTabItem('Eşleşmeler', 1)),
        ],
      ),
    );
  }

  Widget _buildTabItem(String title, int index) {
    final isActive = _activeTab == index;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inactiveBg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final inactiveText = isDark ? Colors.white.withValues(alpha: 0.6) : AppColors.textSecondary;

    return GestureDetector(
      onTap: () => setState(() => _activeTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: isActive ? (isDark ? Colors.white : AppColors.black) : inactiveBg,
          borderRadius: BorderRadius.circular(AppColors.neoRadius),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            color: isActive ? (isDark ? AppColors.black : Colors.white) : inactiveText,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyMatches() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.colorScheme.onSurface;
    final subColor = isDark ? Colors.white.withValues(alpha: 0.45) : AppColors.textSecondary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              shape: BoxShape.circle,
              boxShadow: [AppColors.neoShadow],
            ),
            child: Icon(Icons.favorite_outline_rounded, size: 38, color: isDark ? Colors.white : AppColors.black),
          ),
          const SizedBox(height: 24),
          Text(
            'Henüz eşleşme yok',
            style: GoogleFonts.outfit(
              color: textColor,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Keşfet\'e gidip insanları beğenmeye başla.\nKarşılıklı beğeniler eşleşme oluşturur!',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: subColor,
              fontSize: 13,
              fontWeight: FontWeight.w400,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _LockedLikeCard extends StatelessWidget {
  final VoidCallback onTap;

  const _LockedLikeCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : Colors.white;
    final borderColor = isDark ? Colors.white10 : const Color(0xFFEEEEEE);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: [AppColors.neoShadowSmall],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: GestureDetector(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Monochrome calm background instead of rainbow gradient
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [const Color(0xFF27272A), const Color(0xFF141416)]
                        : [const Color(0xFFD4D4D8), const Color(0xFF71717A)],
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: 56,
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
              ),
              Container(
                color: Colors.black.withValues(alpha: 0.25),
              ),
              // Lock icon and text
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24, width: 1.0),
                    ),
                    child: const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      "Görmek için dokun",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Beğeni kartı - Kabul/Ret butonlarıyla etkileşimli
class _UnlockedLikeCard extends StatelessWidget {
  final UserProfile user;
  final bool showActions; // Beğeniler için kabul/ret, eşleşmeler için false
  
  const _UnlockedLikeCard({
    required this.user, 
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : Colors.white;
    final borderColor = isDark ? Colors.white10 : const Color(0xFFEEEEEE);
    final textColor = isDark ? Colors.white : Colors.black;
    final subColor = isDark ? Colors.white.withValues(alpha: 0.7) : Colors.black.withValues(alpha: 0.5);
    final isSuperLike = context.watch<LikesProvider>().superLikerIds.contains(user.uid);

    return TactileScale(
      scaleFactor: 0.97,
      onTap: () => _showProfileDetail(context),
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSuperLike ? Colors.amber : borderColor, width: isSuperLike ? 1.5 : 1.0),
          boxShadow: [AppColors.neoShadowSmall],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Photo
              CachedNetworkImage(
                imageUrl: user.imageUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                ),
                errorWidget: (context, url, error) => Container(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  child: Center(
                    child: Icon(
                      Icons.person_outline_rounded,
                      size: 48,
                      color: isDark ? Colors.white24 : Colors.black26,
                    ),
                  ),
                ),
              ),

              if (isSuperLike)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1.0),
                      boxShadow: const [
                        BoxShadow(color: Colors.amberAccent, blurRadius: 6, spreadRadius: 1)
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, color: Colors.white, size: 12),
                        const SizedBox(width: 3),
                        Text(
                          "SÜPER",
                          style: GoogleFonts.outfit(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              
              // Info Area
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    border: Border(top: BorderSide(color: borderColor, width: 1.0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              "${user.name}, ${user.age}".toUpperCase(),
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: textColor,
                                letterSpacing: -0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (TierBadge.hasBadge(
                            tier: user.subscriptionTier,
                            isPremium: user.isPremium,
                          )) ...[
                            const SizedBox(width: 5),
                            TierBadge(
                              tier: user.subscriptionTier,
                              isPremium: user.isPremium,
                              size: TierBadgeSize.micro,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.location_on_rounded, color: textColor, size: 10),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              user.location.toUpperCase(),
                              style: GoogleFonts.outfit(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: subColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (showActions) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _rejectLike(context),
                                child: Container(
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.red,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: borderColor, width: 1.0),
                                    boxShadow: isDark ? [] : [AppColors.neoShadowSmall],
                                  ),
                                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _acceptLike(context),
                                child: Container(
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: borderColor, width: 1.0),
                                    boxShadow: isDark ? [] : [AppColors.neoShadowSmall],
                                  ),
                                  child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 22),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () => _openMatchMessage(context),
                          child: Container(
                            width: double.infinity,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white : AppColors.black,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.chat_bubble_rounded, color: isDark ? AppColors.black : Colors.white, size: 14),
                                const SizedBox(width: 6),
                                Text(
                                  'MESAJ AT',
                                  style: GoogleFonts.outfit(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isDark ? AppColors.black : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              
              // Like Icon (top-right)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: cardBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: borderColor, width: 1.0),
                  ),
                  child: const Icon(Icons.favorite, color: Colors.red, size: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _acceptLike(BuildContext context) async {
    final provider = context.read<LikesProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    
    // Loading göster
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
    
    final matched = await provider.likeBack(user.uid);
    navigator.pop(); // Loading kapat
    
    if (matched) {
      // Eşleşme animasyonu/bildirimi
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.favorite, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${user.name} İLE EŞLEŞTİNİZ! 🎉',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.black,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _rejectLike(BuildContext context) async {
    final provider = context.read<LikesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    await provider.rejectLike(user.uid);
    messenger.showSnackBar(
      SnackBar(
        content: Text('${user.name} REDDEDİLDİ', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.white)),
        backgroundColor: Colors.black,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _openMatchMessage(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final chatId = await ChatService().startChat(user.uid);
      navigator.push(
        MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            chatId: chatId,
            otherUserId: user.uid,
            otherUserName: user.name,
            otherUserAvatar: user.imageUrl,
          ),
        ),
      );
    } catch (e, st) {
      dev.log('LikesScreen _openMatchMessage failed', error: e, stackTrace: st);
      messenger.showSnackBar(
        const SnackBar(content: Text('Sohbet başlatılamadı. Lütfen tekrar deneyin.')),
      );
    }
  }

  void _showProfileDetail(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.cardDark : Colors.white;
    final sheetText = isDark ? Colors.white : Colors.black;
    final sheetSubText = isDark ? Colors.white70 : Colors.black.withValues(alpha: 0.6);
    final sheetBorder = isDark ? Colors.white12 : const Color(0xFFEEEEEE);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (sheetCtx, scrollController) => Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: sheetBorder, width: 1.0),
              left: BorderSide(color: sheetBorder, width: 1.0),
              right: BorderSide(color: sheetBorder, width: 1.0),
            ),
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Column(
              children: [
                // Handle
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                
                // Profil fotoğrafı
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: sheetBorder, width: 1.0),
                    boxShadow: isDark ? [] : [AppColors.neoShadowSmall],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: CachedNetworkImage(
                      imageUrl: user.imageUrl,
                      width: double.infinity,
                      height: 400,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Center(child: CircularProgressIndicator(color: sheetText)),
                      errorWidget: (context, url, error) => Container(
                        height: 400,
                        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                        child: Icon(Icons.person_outline_rounded, size: 80, color: sheetSubText),
                      ),
                    ),
                  ),
                ),
                
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              "${user.name}, ${user.age}",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: sheetText,
                              ),
                            ),
                          ),
                          if (TierBadge.hasBadge(
                            tier: user.subscriptionTier,
                            isPremium: user.isPremium,
                          )) ...[
                            const SizedBox(width: 8),
                            TierBadge(
                              tier: user.subscriptionTier,
                              isPremium: user.isPremium,
                              size: TierBadgeSize.regular,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 17, color: sheetSubText),
                          const SizedBox(width: 4),
                          Text(
                            user.location,
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              color: sheetSubText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      
                      if (user.bio != null && user.bio!.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          "HAKKINDA",
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: sheetText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          user.bio!,
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            color: sheetSubText,
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                      ],
                      
                      const SizedBox(height: 32),
                      
                      if (showActions)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.pop(context);
                                  _rejectLike(context);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: Color(0xFFEEEEEE), width: 1.0),
                                    boxShadow: [AppColors.neoShadowSmall],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.close, color: Colors.white),
                                      const SizedBox(width: 8),
                                      Text("GEÇ", style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.pop(context);
                                  _acceptLike(context);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white : AppColors.black,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.favorite_rounded, color: isDark ? AppColors.black : Colors.white, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        "Eşleş",
                                        style: GoogleFonts.outfit(
                                          color: isDark ? AppColors.black : Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}



