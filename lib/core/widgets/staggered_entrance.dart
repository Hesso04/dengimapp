import 'package:flutter/material.dart';

/// Kart ve liste öğeleri için yumuşak kademeli giriş animasyonu (fade + hafif yükseliş).
class StaggeredEntrance extends StatelessWidget {
  final Widget child;
  final int index;
  final double offsetY;
  final Duration baseDuration;

  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.offsetY = 14.0,
    this.baseDuration = const Duration(milliseconds: 260),
  });

  @override
  Widget build(BuildContext context) {
    final clampedIndex = index.clamp(0, 5);
    final duration = Duration(milliseconds: baseDuration.inMilliseconds + (clampedIndex * 45));

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * offsetY),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
