import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/connectivity_provider.dart';
import '../theme/app_colors.dart';

class NetworkWrapper extends StatelessWidget {
  final Widget child;

  const NetworkWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Consumer<ConnectivityProvider>(
      builder: (context, connectivity, _) {
        if (!connectivity.isConnected) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final bg = isDark ? AppColors.scaffoldDark : AppColors.scaffold;
          final fg = isDark ? Colors.white : AppColors.black;
          final muted = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
          final circleBg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;

          return Scaffold(
            backgroundColor: bg,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(36.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: circleBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.wifi_off_rounded, size: 52, color: fg),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'İnternet bağlantısı yok',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Lütfen bağlantınızı kontrol edin ve tekrar deneyin.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return child;
      },
    );
  }
}
