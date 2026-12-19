import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Web ve Desktop için içeriği mobil boyutlarında ortalayan wrapper.
class ResponsiveCenterWrapper extends StatelessWidget {
  final Widget child;

  const ResponsiveCenterWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || (defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS)) {
      return Container(
        color: const Color(0xFF0A0A0B),
        alignment: Alignment.center,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF27272A), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: child,
          ),
        ),
      );
    }

    return child;
  }
}
