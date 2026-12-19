import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/providers/user_provider.dart';
import '../../auth/models/user_profile.dart';

/// Sakin Monokrom Eşleşme Ekranı (koreografili giriş/çıkış animasyonu)
class MatchOverlay extends StatefulWidget {
  final UserProfile matchedUser;
  final VoidCallback onDismiss;
  final VoidCallback onMessage;

  const MatchOverlay({
    super.key,
    required this.matchedUser,
    required this.onDismiss,
    required this.onMessage,
  });

  @override
  State<MatchOverlay> createState() => _MatchOverlayState();
}

class _MatchOverlayState extends State<MatchOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scrimOpacity;
  late final Animation<double> _avatarsScale;
  late final Animation<double> _heartScale;
  late final Animation<double> _contentOpacity;
  late final Animation<Offset> _ctaSlide;
  bool _isExiting = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
      reverseDuration: const Duration(milliseconds: 220),
    );
    _scrimOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    );
    _avatarsScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.12, 0.78, curve: Curves.easeOutBack),
      ),
    );
    _heartScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.32, 0.92, curve: Curves.easeOutBack),
      ),
    );
    _contentOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.28, 1.0, curve: Curves.easeOut),
    );
    _ctaSlide = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.38, 1.0, curve: Curves.easeOutCubic),
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _animateOut(VoidCallback after) async {
    if (_isExiting) return;
    _isExiting = true;
    await _controller.reverse();
    if (mounted) after();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Container(
            color: Colors.black.withValues(alpha: 0.90 * _scrimOpacity.value),
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FadeTransition(
                  opacity: _contentOpacity,
                  child: Column(
                    children: [
                      Text(
                        'Eşleştiniz',
                        style: GoogleFonts.outfit(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Artık ${widget.matchedUser.name} ile mesajlaşabilirsin.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          color: Colors.white70,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 44),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.scale(
                      scale: _avatarsScale.value,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Consumer<UserProvider>(
                            builder: (context, userProvider, _) {
                              return _buildAvatar(userProvider.currentUser?.imageUrl ?? '');
                            },
                          ),
                          const SizedBox(width: 20),
                          _buildAvatar(widget.matchedUser.imageUrl),
                        ],
                      ),
                    ),
                    Transform.scale(
                      scale: _heartScale.value,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF111113),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 22),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 52),
                SlideTransition(
                  position: _ctaSlide,
                  child: FadeTransition(
                    opacity: _contentOpacity,
                    child: Column(
                      children: [
                        ElevatedButton(
                          onPressed: () => _animateOut(widget.onMessage),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF111113),
                            minimumSize: const Size(double.infinity, 54),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text(
                            'Mesaj Gönder',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => _animateOut(widget.onDismiss),
                          child: Text(
                            'Keşfetmeye devam et',
                            style: GoogleFonts.outfit(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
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

  Widget _buildAvatar(String url) {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
      ),
      child: ClipOval(
        child: url.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: const Color(0xFF1F1F23)),
                errorWidget: (_, __, ___) => Container(
                  color: const Color(0xFF1F1F23),
                  child: const Icon(Icons.person_outline, size: 48, color: Colors.white54),
                ),
              )
            : Container(
                color: const Color(0xFF1F1F23),
                child: const Icon(Icons.person_outline, size: 48, color: Colors.white54),
              ),
      ),
    );
  }
}
