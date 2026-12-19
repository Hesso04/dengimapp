import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/tactile_scale.dart';
import '../../../core/widgets/tier_badge.dart';
import '../../auth/models/user_profile.dart';
import '../../auth/services/discovery_service.dart';
import '../user_profile_detail_screen.dart';

/// Keşfet için sade monokrom profil arama paneli.
class DiscoverSearchSheet extends StatefulWidget {
  const DiscoverSearchSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const DiscoverSearchSheet(),
    );
  }

  @override
  State<DiscoverSearchSheet> createState() => _DiscoverSearchSheetState();
}

class _DiscoverSearchSheetState extends State<DiscoverSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  final DiscoveryService _discoveryService = DiscoveryService();
  Timer? _debounce;

  List<UserProfile> _results = [];
  bool _isLoading = false;
  bool _hasSearched = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      setState(() {
        _results = [];
        _isLoading = false;
        _hasSearched = false;
      });
      return;
    }

    setState(() => _isLoading = true);
    _debounce = Timer(const Duration(milliseconds: 260), () async {
      final list = await _discoveryService.searchUsers(trimmed);
      if (!mounted) return;
      if (_controller.text.trim() != trimmed) return;
      setState(() {
        _results = list;
        _isLoading = false;
        _hasSearched = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.cardDark : Colors.white;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final fg = isDark ? Colors.white : AppColors.black;
    final muted = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: border)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 12),
            child: Row(
              children: [
                Text(
                  'Profil Ara',
                  style: GoogleFonts.outfit(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: fg,
                    letterSpacing: -0.3,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: fg),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: _onQueryChanged,
                textInputAction: TextInputAction.search,
                style: GoogleFonts.outfit(color: fg, fontSize: 15, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded, color: muted, size: 20),
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.cancel_rounded, color: muted, size: 18),
                          onPressed: () {
                            _controller.clear();
                            _onQueryChanged('');
                          },
                        )
                      : null,
                  hintText: 'İsim, şehir veya meslek ara...',
                  hintStyle: GoogleFonts.outfit(color: muted, fontSize: 14),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Divider(color: border, height: 1),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: fg, strokeWidth: 2.5))
                : !_hasSearched
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 36),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.search_rounded, size: 46, color: muted.withValues(alpha: 0.45)),
                              const SizedBox(height: 12),
                              Text(
                                'En az 2 karakter yazarak kullanıcı arayabilirsin.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.outfit(color: muted, fontSize: 13.5),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _results.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 36),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.person_search_outlined, size: 46, color: muted.withValues(alpha: 0.5)),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Eşleşen profil bulunamadı.',
                                    style: GoogleFonts.outfit(color: fg, fontSize: 15, fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Farklı bir isim, şehir veya meslek deneyebilirsin.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.outfit(color: muted, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(
                              20,
                              12,
                              20,
                              20 + MediaQuery.of(context).padding.bottom,
                            ),
                            itemCount: _results.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final user = _results[index];
                              final hasPhoto = user.photoUrls != null && user.photoUrls!.isNotEmpty;
                              final initial = user.name.trim().isNotEmpty ? user.name.trim()[0].toUpperCase() : '?';
                              final subParts = <String>[];
                              if (user.job != null && user.job!.trim().isNotEmpty) subParts.add(user.job!.trim());
                              if (user.city != null && user.city!.trim().isNotEmpty) {
                                subParts.add(user.city!.trim());
                              } else if (user.country.trim().isNotEmpty) {
                                subParts.add(user.country.trim());
                              }

                              Widget fallback() => Container(
                                    color: surface,
                                    child: Center(
                                      child: Text(
                                        initial,
                                        style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700, color: fg),
                                      ),
                                    ),
                                  );

                              return TactileScale(
                                scaleFactor: 0.98,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => UserProfileDetailScreen(
                                        user: user,
                                        heroTag: 'search_photo_${user.uid}',
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF19191D) : Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: border),
                                  ),
                                  child: Row(
                                    children: [
                                      Hero(
                                        tag: 'search_photo_${user.uid}',
                                        child: Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(color: border),
                                          ),
                                          child: ClipOval(
                                            child: hasPhoto
                                                ? CachedNetworkImage(
                                                    imageUrl: user.photoUrls!.first,
                                                    fit: BoxFit.cover,
                                                    placeholder: (_, __) => fallback(),
                                                    errorWidget: (_, __, ___) => fallback(),
                                                  )
                                                : fallback(),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    '${user.name}, ${user.age}',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.outfit(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w700,
                                                      color: fg,
                                                    ),
                                                  ),
                                                ),
                                                if (user.isVerified) ...[
                                                  const SizedBox(width: 4),
                                                  Icon(Icons.verified_rounded, size: 15, color: fg),
                                                ],
                                                if (TierBadge.hasBadge(
                                                  tier: user.subscriptionTier,
                                                  isPremium: user.isPremium,
                                                )) ...[
                                                  const SizedBox(width: 6),
                                                  TierBadge(
                                                    tier: user.subscriptionTier,
                                                    isPremium: user.isPremium,
                                                    size: TierBadgeSize.micro,
                                                  ),
                                                ],
                                              ],
                                            ),
                                            if (subParts.isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Text(
                                                subParts.join(' • '),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.outfit(fontSize: 12.5, color: muted),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chevron_right_rounded, color: muted, size: 20),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
