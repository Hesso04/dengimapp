import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/app_review_service.dart';
import '../discover/discover_screen.dart';
import '../map/map_screen.dart';
import '../chats/chats_screen.dart';
import '../profile/profile_screen.dart';
import '../likes/likes_screen.dart';
import 'package:provider/provider.dart';
import '../../core/providers/connectivity_provider.dart';
import '../../core/providers/badge_provider.dart';
import '../../core/providers/system_config_provider.dart';
import '../../core/widgets/offline_banner.dart';

import '../../core/services/pin_lock_service.dart';
import '../auth/pin_lock_screen.dart';

class MainScaffold extends StatefulWidget {
  static final GlobalKey<_MainScaffoldState> scaffoldKey = GlobalKey<_MainScaffoldState>();
  const MainScaffold({super.key});

  static void navigateToTab(int index) {
    scaffoldKey.currentState?._onTabTapped(index);
  }

  static void navigateToTabByName(BuildContext context, String tabName) {
    final state = scaffoldKey.currentState ?? context.findAncestorStateOfType<_MainScaffoldState>();
    if (state == null) return;
    final isMapEnabled = context.read<SystemConfigProvider>().isMapEnabled;
    int targetIndex = 0;
    switch (tabName.toLowerCase()) {
      case 'discover':
        targetIndex = 0;
        break;
      case 'map':
        targetIndex = isMapEnabled ? 1 : 0;
        break;
      case 'likes':
        targetIndex = isMapEnabled ? 2 : 1;
        break;
      case 'chats':
        targetIndex = isMapEnabled ? 3 : 2;
        break;
      case 'profile':
        targetIndex = isMapEnabled ? 4 : 3;
        break;
    }
    state._onTabTapped(targetIndex);
  }

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> with WidgetsBindingObserver {
  int _currentIndex = 0;
  int _tabSwitchCount = 0;
  final Set<int> _visitedIndices = {0};
  bool _isLocked = false;
  DateTime? _pausedAt;
  static const Duration _backgroundRelockThreshold = Duration(seconds: 15);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.updateToken();
    _checkPinLock();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService().markMainUiReady();
      AppReviewService().recordAppOpen();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final pausedDuration = _pausedAt == null ? Duration.zero : DateTime.now().difference(_pausedAt!);
      _pausedAt = null;
      if (pausedDuration >= _backgroundRelockThreshold) {
        _checkPinLock();
      }
    }
  }

  Future<void> _checkPinLock() async {
    final enabled = await PinLockService().isPinLockEnabled();
    if (enabled && mounted && !_isLocked) {
      setState(() => _isLocked = true);
    }
  }

  // TODO: Gelen arama dinleme (incoming call listener) özelliği
  // ileride ayrı bir modül olarak implement edilecek.
  // Gerekli sınıflar: CallScreen, IncomingCallScreen
  // Gerekli alanlar: _callSubscription, _showingIncomingCall

  List<Widget> _getScreens(bool isMapEnabled) {
    return [
      const DiscoverScreen(), // Unified discover with all 3 apps' features
      if (isMapEnabled) const MapScreen(),
      const LikesScreen(),
      const ChatsScreen(),
      const ProfileScreen(),
    ];
  }

  List<_NavItem> _getNavItems(bool isMapEnabled) {
    return [
      const _NavItem(
        icon: CupertinoIcons.compass,
        activeIcon: CupertinoIcons.compass_fill,
        label: 'Keşfet',
      ),
      if (isMapEnabled)
        const _NavItem(
          icon: CupertinoIcons.map,
          activeIcon: CupertinoIcons.map_fill,
          label: 'Harita',
        ),
      const _NavItem(
        icon: CupertinoIcons.heart,
        activeIcon: CupertinoIcons.heart_fill,
        label: 'Beğeniler',
      ),
      const _NavItem(
        icon: CupertinoIcons.chat_bubble_2,
        activeIcon: CupertinoIcons.chat_bubble_2_fill,
        label: 'Mesajlar',
      ),
      const _NavItem(
        icon: CupertinoIcons.person,
        activeIcon: CupertinoIcons.person_solid,
        label: 'Profil',
      ),
    ];
  }

  void _onTabTapped(int index) {
    HapticFeedback.selectionClick();
    final changed = _currentIndex != index;
    setState(() {
      _currentIndex = index;
      _visitedIndices.add(index);
    });

    final configProvider = context.read<SystemConfigProvider>();
    final navItems = _getNavItems(configProvider.isMapEnabled);
    if (index < navItems.length) {
      final label = navItems[index].label;
      if (label == 'Beğeniler') {
        context.read<BadgeProvider>().markLikesAsViewed();
      }
    }

    if (changed) {
      _tabSwitchCount++;
      if (_tabSwitchCount >= 3 && mounted) {
        AppReviewService().recordInteraction(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final connectivityProvider = context.watch<ConnectivityProvider>();
    final configProvider = context.watch<SystemConfigProvider>();
    final isMapEnabled = configProvider.isMapEnabled;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final screens = _getScreens(isMapEnabled);
    final navItems = _getNavItems(isMapEnabled);

    if (_currentIndex >= screens.length) {
      _currentIndex = 0;
    }

    final lazyChildren = List<Widget>.generate(
      screens.length,
      (i) => _visitedIndices.contains(i) ? screens[i] : const SizedBox.shrink(),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            extendBody: false, // İçeriğin tab bar altında kalmasını engelle
            body: Column(
              children: [
                if (!connectivityProvider.isConnected)
                  const OfflineBanner(),
                Expanded(
                  child: _FadeIndexedStack(
                    index: _currentIndex,
                    children: lazyChildren,
                  ),
                ),
              ],
            ),
            bottomNavigationBar: _buildBottomNav(navItems, isDark),
          ),
          if (_isLocked)
            Positioned.fill(
              child: PinLockScreen(
                onUnlocked: () {
                  if (mounted) setState(() => _isLocked = false);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(List<_NavItem> navItems, bool isDark) {
    final bgColor = isDark
        ? AppColors.scaffoldDark.withValues(alpha: 0.90)
        : Colors.white.withValues(alpha: 0.90);
    final borderColor = isDark
        ? const Color(0xFF2A2A2E)
        : const Color(0xFFF0F0F0);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            border: Border(
              top: BorderSide(color: borderColor, width: 0.5),
            ),
          ),
          padding: EdgeInsets.only(
            left: 8,
            right: 8,
            top: 10,
            bottom: MediaQuery.of(context).padding.bottom + 10,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(
              navItems.length,
              (index) => _buildNavItem(index, navItems, isDark),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, List<_NavItem> navItems, bool isDark) {
    final isSelected = _currentIndex == index;
    final item = navItems[index];
    final badgeProvider = context.watch<BadgeProvider>();

    int badgeCount = 0;
    if (item.label == 'Mesajlar') {
      badgeCount = badgeProvider.chatBadge;
    } else if (item.label == 'Beğeniler') {
      badgeCount = badgeProvider.likesBadge;
    }

    final activeColor = isDark ? Colors.white : AppColors.black;
    final inactiveColor = isDark ? const Color(0xFF71717A) : const Color(0xFF71717A);

    return GestureDetector(
      onTap: () => _onTabTapped(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: navItems.length >= 5 ? 8 : 14,
          vertical: 6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // İkon + Badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.12 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      isSelected ? item.activeIcon : item.icon,
                      key: ValueKey('${item.label}_$isSelected'),
                      size: 26,
                      color: isSelected ? activeColor : inactiveColor,
                    ),
                  ),
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -10,
                    top: -6,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: Container(
                        key: ValueKey('badge_${item.label}_$badgeCount'),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white : AppColors.black,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isDark ? AppColors.scaffoldDark : Colors.white,
                            width: 1.5,
                          ),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        child: Text(
                          badgeCount > 9 ? '9+' : '$badgeCount',
                          style: GoogleFonts.outfit(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: isDark ? AppColors.black : Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            // Label
            Text(
              item.label,
              style: GoogleFonts.outfit(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? activeColor : inactiveColor,
              ),
            ),
            const SizedBox(height: 4),
            // Seçim Göstergesi — küçük nokta
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              width: isSelected ? 16 : 0,
              height: isSelected ? 3 : 0,
              decoration: BoxDecoration(
                color: activeColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FadeIndexedStack extends StatelessWidget {
  final int index;
  final List<Widget> children;

  const _FadeIndexedStack({
    required this.index,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: List<Widget>.generate(children.length, (i) {
        final isActive = i == index;
        return IgnorePointer(
          ignoring: !isActive,
          child: AnimatedOpacity(
            opacity: isActive ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: AnimatedSlide(
              offset: isActive ? Offset.zero : const Offset(0, 0.015),
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: TickerMode(
                enabled: isActive,
                child: children[i],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
