import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/user_provider.dart';
import '../../../core/extensions/string_extensions.dart';
import '../../../core/widgets/tactile_scale.dart';
import '../../../core/widgets/tier_badge.dart';
import '../../auth/models/user_profile.dart';

class DiscoverUserCard extends StatefulWidget {
  final UserProfile user;
  final double percentX;
  final double percentY;
  final VoidCallback onTap;
  final VoidCallback onLike;
  final VoidCallback onDislike;
  final VoidCallback onSuperLike;

  const DiscoverUserCard({
    super.key,
    required this.user,
    this.percentX = 0.0,
    this.percentY = 0.0,
    required this.onTap,
    required this.onLike,
    required this.onDislike,
    required this.onSuperLike,
  });

  @override
  State<DiscoverUserCard> createState() => _DiscoverUserCardState();
}

class _DiscoverUserCardState extends State<DiscoverUserCard> {
  int _currentPhotoIndex = 0;
  double? _distance;

  @override
  void initState() {
    super.initState();
    _calculateDistanceValue();
  }

  @override
  void didUpdateWidget(DiscoverUserCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.uid != widget.user.uid) {
      _currentPhotoIndex = 0;
      _calculateDistanceValue();
    }
  }

  void _calculateDistanceValue() {
    final currentUser = context.read<UserProvider>().currentUser;
    final user = widget.user;
    if (currentUser?.latitude != null &&
        currentUser?.longitude != null &&
        currentUser!.latitude != 0 &&
        currentUser.longitude != 0 &&
        user.latitude != null &&
        user.longitude != null &&
        user.latitude != 0 &&
        user.longitude != 0) {
      _distance = _calculateDistance(
        currentUser.latitude!,
        currentUser.longitude!,
        user.latitude!,
        user.longitude!,
      );
    } else {
      // Gerçek konum yoksa sahte mesafe gösterme
      _distance = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final showLike = widget.percentX > 0.2;
    final showNope = widget.percentX < -0.2;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final bool isBoosted = widget.user.isBoosted;
    final bool isPlatinum = TierBadge.resolveEffectiveTier(
          tier: widget.user.subscriptionTier,
          isPremium: widget.user.isPremium,
        ) ==
        'platinum';

    final screenHeight = MediaQuery.of(context).size.height;
    final cardHeight = (screenHeight * 0.56).clamp(420.0, 540.0);

    return RepaintBoundary(
      child: TactileScale(
        scaleFactor: 0.985,
        onTap: widget.onTap,
        child: Container(
          height: cardHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isBoosted
                  ? (isDark ? Colors.white70 : AppColors.black)
                  : (isPlatinum
                      ? (isDark ? Colors.white38 : AppColors.black.withValues(alpha: 0.45))
                      : borderColor),
              width: isBoosted ? 1.6 : (isPlatinum ? 1.3 : 1.0),
            ),
            boxShadow: isDark ? null : [AppColors.neoShadow],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              fit: StackFit.expand,
              children: _buildStackChildren(showLike, showNope, isBoosted),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStackChildren(bool showLike, bool showNope, bool isBoosted) {
    final user = widget.user;
    final percentX = widget.percentX;
    final photoUrls = (user.photoUrls != null && user.photoUrls!.isNotEmpty)
        ? user.photoUrls!
        : [user.imageUrl];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final goalLabel = _getGoalLabel(user.relationshipGoal);

    final locationParts = <String>[];
    if (user.city != null && user.city!.trim().isNotEmpty) {
      locationParts.add(user.city!.trim());
    } else if (user.country.trim().isNotEmpty) {
      locationParts.add(user.country.trim());
    }
    if (_distance != null) {
      locationParts.add('${_distance!.toStringAsFixed(1)} km');
    }
    final locationText = locationParts.join(' • ');

    final children = <Widget>[
      // Fotoğraf galerisi
      PageView.builder(
        itemCount: photoUrls.length,
        onPageChanged: (index) {
          setState(() => _currentPhotoIndex = index);
        },
        itemBuilder: (context, index) {
          final img = CachedNetworkImage(
            imageUrl: photoUrls[index],
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              color: isDark ? const Color(0xFF1A1A1D) : const Color(0xFFECECEF),
            ),
            errorWidget: (context, url, error) => Container(
              color: isDark ? const Color(0xFF1A1A1D) : const Color(0xFFECECEF),
              child: Icon(
                Icons.person_outline_rounded,
                size: 72,
                color: isDark ? Colors.white24 : Colors.black26,
              ),
            ),
          );
          if (index == 0) {
            return Hero(tag: 'discover_photo_${user.uid}', child: img);
          }
          return img;
        },
      ),

      // Üstte çok hafif scrim (fotoğraf göstergeleri için)
      const Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: 72,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x55000000), Colors.transparent],
              ),
            ),
          ),
        ),
      ),

      // Altta yumuşak koyu scrim (yüzleri kapatmayan, yüksek okunabilirlik)
      const Positioned(
        bottom: 0,
        left: 0,
        right: 0,
        height: 230,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Color(0xE6000000),
                  Color(0x99000000),
                  Color(0x22000000),
                  Colors.transparent,
                ],
                stops: [0.0, 0.45, 0.8, 1.0],
              ),
            ),
          ),
        ),
      ),

      // Çoklu fotoğraf göstergeleri (üstte çubuk şeklinde)
      if (photoUrls.length > 1)
        Positioned(
          top: 8,
          left: 12,
          right: 12,
          child: Row(
            children: List.generate(
              photoUrls.length,
              (index) => Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: _currentPhotoIndex == index ? 3.5 : 2.5,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: _currentPhotoIndex == index
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
          ),
        ),

      // Üst rozet satırı (sol: Boost, sağ: Video + Aktiflik)
      Positioned(
        top: photoUrls.length > 1 ? 18 : 14,
        left: 14,
        right: 14,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (isBoosted)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white30, width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded, color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'ÖNE ÇIKAN',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              )
            else
              const SizedBox.shrink(),

            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (user.videoUrl != null && user.videoUrl!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.62),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24, width: 0.8),
                    ),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 14),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24, width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: user.isOnline ? const Color(0xFF22C55E) : Colors.white54,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        user.isOnline ? 'Aktif' : _getLastSeenText(user),
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),

      // Alt bilgi & sade monokrom aksiyon butonları (yüzü kapatmayan scrim üstünde)
      Positioned(
        bottom: 16,
        left: 16,
        right: 16,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    '${user.name.toTitleCase()}, ${user.age}',
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.4,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (user.isVerified) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.verified_rounded, color: Colors.white, size: 20),
                ],
                if (TierBadge.hasBadge(
                  tier: user.subscriptionTier,
                  isPremium: user.isPremium,
                )) ...[
                  const SizedBox(width: 8),
                  TierBadge(
                    tier: user.subscriptionTier,
                    isPremium: user.isPremium,
                    size: TierBadgeSize.compact,
                    onPhoto: true,
                  ),
                ],
              ],
            ),
            if (goalLabel.isNotEmpty || (user.job != null && user.job!.trim().isNotEmpty)) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (goalLabel.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white24, width: 0.7),
                      ),
                      child: Text(
                        goalLabel,
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (user.job != null && user.job!.trim().isNotEmpty)
                    Text(
                      user.job!.trim(),
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ],
            if (locationText.isNotEmpty) ...[
              const SizedBox(height: 5),
              Row(
                children: [
                  Icon(Icons.location_on_outlined, color: Colors.white.withValues(alpha: 0.8), size: 14),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      locationText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildActionCircle(
                  onTap: widget.onDislike,
                  icon: Icons.close_rounded,
                  bgColor: Colors.black.withValues(alpha: 0.55),
                  iconColor: Colors.white,
                  borderColor: Colors.white30,
                  size: 48,
                  iconSize: 22,
                ),
                const SizedBox(width: 18),
                _buildActionCircle(
                  onTap: widget.onSuperLike,
                  icon: Icons.star_rounded,
                  bgColor: Colors.black.withValues(alpha: 0.55),
                  iconColor: Colors.white,
                  borderColor: Colors.white38,
                  size: 44,
                  iconSize: 20,
                ),
                const SizedBox(width: 18),
                _buildActionCircle(
                  onTap: widget.onLike,
                  icon: Icons.favorite_rounded,
                  bgColor: Colors.white,
                  iconColor: const Color(0xFF111113),
                  borderColor: Colors.white,
                  size: 52,
                  iconSize: 24,
                ),
              ],
            ),
          ],
        ),
      ),
    ];

    if (showLike) {
      children.add(Positioned(
        top: 64,
        left: 24,
        child: _buildSwipeLabel('BEĞEN', Colors.white, const Color(0xFF111113), percentX.abs()),
      ));
    }
    if (showNope) {
      children.add(Positioned(
        top: 64,
        right: 24,
        child: _buildSwipeLabel('GEÇ', Colors.black, Colors.white, percentX.abs()),
      ));
    }
    return children;
  }

  Widget _buildSwipeLabel(String text, Color bg, Color fg, double opacity) {
    final clamped = opacity.clamp(0.0, 1.0);
    return Opacity(
      opacity: clamped,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: bg.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: fg.withValues(alpha: 0.4), width: 1.2),
        ),
        child: Text(
          text,
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: fg,
          ),
        ),
      ),
    );
  }

  String _getLastSeenText(UserProfile user) {
    final diff = DateTime.now().difference(user.lastActive);
    if (diff.inMinutes < 5) return 'Az önce';
    if (diff.inMinutes < 60) return '${diff.inMinutes} dk önce';
    if (diff.inHours < 24) return '${diff.inHours} sa önce';
    if (diff.inDays < 7) return '${diff.inDays} g önce';
    return 'Çevrimdışı';
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295;
    final c = math.cos;
    final a = 0.5 -
        c((lat2 - lat1) * p) / 2 +
        c(lat1 * p) * c(lat2 * p) * (1 - c((lon2 - lon1) * p)) / 2;
    return 12742 * math.asin(math.sqrt(a));
  }

  String _getGoalLabel(String? key) {
    switch (key?.trim()) {
      case 'serious':
        return 'Ciddi İlişki';
      case 'casual':
        return 'Eğlence';
      case 'chat':
        return 'Sohbet & Kahve';
      case 'unsure':
        return 'Akışına Bıraktım';
      default:
        return '';
    }
  }

  Widget _buildActionCircle({
    required VoidCallback onTap,
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
    required Color borderColor,
    required double size,
    required double iconSize,
  }) {
    return TactileScale(
      scaleFactor: 0.88,
      haptic: true,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Icon(icon, color: iconColor, size: iconSize),
      ),
    );
  }
}
