import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/log_service.dart';
import '../../core/providers/discovery_provider.dart';
import '../../core/providers/chat_provider.dart';
import '../../core/services/notification_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_handler.dart';
import '../auth/services/auth_service.dart';
import '../auth/login_screen.dart';
import 'blocked_users_screen.dart';
import 'package:provider/provider.dart';
import '../../core/providers/user_provider.dart';
import '../../core/providers/system_config_provider.dart';
import '../../core/providers/theme_provider.dart';
import 'verification_screen.dart';
import '../auth/services/profile_service.dart';
import '../payment/premium_offer_screen.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/pin_lock_service.dart';
import '../auth/pin_lock_screen.dart';
import 'widgets/invite_earn_modal.dart';
import '../../core/widgets/promo_code_dialog.dart';
import 'package:flutter/services.dart';
import '../../core/providers/credit_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isDeleting = false;
  bool _notificationsEnabled = true;
  bool _pinLockEnabled = false;
  bool _biometricEnabled = false;
  bool _biometricAvailable = false;

  String get _userEmail => FirebaseAuth.instance.currentUser?.email ?? 'E-posta bağlı değil';

  @override
  void initState() {
    super.initState();
    _loadPrefsAndSecurity();
  }

  Future<void> _loadPrefsAndSecurity() async {
    final prefs = await SharedPreferences.getInstance();
    final pinEnabled = await PinLockService().isPinLockEnabled();
    final bioAvailable = await BiometricService().isBiometricAvailable();
    final bioEnabled = await BiometricService().isBiometricLockEnabled();
    final notifEnabled = prefs.getBool('notifications_enabled') ?? true;
    if (mounted) {
      setState(() {
        _pinLockEnabled = pinEnabled;
        _biometricAvailable = bioAvailable;
        _biometricEnabled = bioEnabled;
        _notificationsEnabled = notifEnabled;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    String themeLabel = 'Cihaz Teması';
    if (themeProvider.themeMode == ThemeMode.light) themeLabel = 'Açık';
    if (themeProvider.themeMode == ThemeMode.dark) themeLabel = 'Koyu';
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final elementColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface,
        elevation: 0,
        centerTitle: true,
        shape: Border(bottom: BorderSide(color: borderColor, width: 1.0)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: elementColor, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "AYARLAR",
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
            color: theme.textTheme.titleLarge?.color ?? elementColor,
          ),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: 24 + MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader("HESAP"),
                _buildSettingItem(
                  context, 
                  "E-posta Adresi", 
                  Icons.email_outlined, 
                  trailing: _userEmail,
                  onTap: () => _showInfoDialog("E-posta Adresi", "E-posta adresinizi değiştirmek için çıkış yapıp yeni hesap oluşturmanız gerekmektedir."),
                ),
                _buildSettingItem(
                  context, 
                  "Hesap Doğrulama", 
                  Icons.verified_user_outlined,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const VerificationScreen()),
                  ),
                ),
                _buildSettingItem(
                  context, 
                  "Şifre Değiştir", 
                  Icons.lock_outline,
                  onTap: _showChangePasswordDialog,
                ),
                
                const SizedBox(height: 32),
                _buildSectionHeader("GİZLİLİK"),
                _buildSettingItem(
                  context, 
                  "Engellenen Kullanıcılar", 
                  Icons.block,
                  onTap: () => Navigator.push(
                    context, 
                    MaterialPageRoute(builder: (_) => const BlockedUsersScreen()),
                  ),
                ),
                Consumer<UserProvider>(
                  builder: (context, provider, _) {
                    final user = provider.currentUser;
                    return _buildSwitchItem(
                      context,
                      "Hesabımı Dondur",
                      Icons.pause_circle_outline,
                      user?.isFrozen ?? false,
                      (value) async {
                        await ProfileService().updateProfile(isFrozen: value);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(value 
                                ? "Hesabınız donduruldu. Keşfet akışında gizleniyorsunuz." 
                                : "Hesabınız tekrar aktif hale getirildi."),
                              backgroundColor: value ? AppColors.error : AppColors.primary,
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
                
                const SizedBox(height: 32),
                _buildSectionHeader("KEŞFET"),
                _buildSettingItem(
                  context, 
                  "Seyahat Modu (Pasaport)", 
                  Icons.public_rounded,
                  trailing: "Mevcut Konumun",
                  onTap: _onPassportTap,
                ),
                
                const SizedBox(height: 32),
                _buildSectionHeader("PREMIUM MODLAR"),
                Consumer<UserProvider>(
                  builder: (context, provider, _) {
                    final user = provider.currentUser;
                    final isPremium = user?.isPremium ?? false;
                    
                    return Column(
                      children: [
                        _buildSwitchItem(
                          context,
                          "Hayalet Modu",
                          Icons.visibility_off_outlined,
                          user?.isGhostMode ?? false,
                          (value) async {
                            if (!isPremium) {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumOfferScreen()));
                              return;
                            }
                            await ProfileService().updateProfile(isGhostMode: value);
                          },
                        ),
                        _buildSwitchItem(
                          context,
                          "Gizli Mod",
                          Icons.security_outlined,
                          user?.isIncognitoMode ?? false,
                          (value) async {
                            if (!isPremium) {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumOfferScreen()));
                              return;
                            }
                            await ProfileService().updateProfile(isIncognitoMode: value);
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                          child: Text(
                            "Hayalet Modu: Çevrimiçi durumunuzu gizler. Gizli Mod: Sadece beğendiğiniz kişiler sizi görebilir.",
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                ),
                
                const SizedBox(height: 32),
                _buildSectionHeader("UYGULAMA"),
                _buildSwitchItem(
                  context,
                  "Bildirimler",
                  Icons.notifications_none,
                  _notificationsEnabled,
                  (value) async {
                    setState(() => _notificationsEnabled = value);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('notifications_enabled', value);
                    try {
                      await ProfileService().updateProfile(notificationsEnabled: value);
                    } catch (_) {}
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: Colors.black,
                        content: Text(
                          value ? 'BİLDİRİMLER AÇILDI' : 'BİLDİRİMLER KAPATILDI',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.white),
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                _buildSwitchItem(
                  context,
                  "4 Haneli PIN Kodu Kilidi",
                  Icons.lock_outline_rounded,
                  _pinLockEnabled,
                  (value) async {
                    if (value) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PinLockScreen(
                            isSettingPinMode: true,
                            onUnlocked: () async {
                              Navigator.pop(context);
                              setState(() => _pinLockEnabled = true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AppColors.success,
                                  content: Text('PIN KODU KİLİDİ AKTİF EDİLDİ 🔒', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.white)),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PinLockScreen(
                            verifyOnlyMode: true,
                            onUnlocked: () async {
                              Navigator.pop(context);
                              await PinLockService().removePin();
                              await BiometricService().setBiometricLockEnabled(false);
                              if (!mounted) return;
                              setState(() {
                                _pinLockEnabled = false;
                                _biometricEnabled = false;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.black,
                                  content: Text('PIN KİLİDİ KAPATILDI', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.white)),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    }
                  },
                ),
                if (_biometricAvailable)
                  _buildSwitchItem(
                    context,
                    "Biyometrik Kilit (Parmak İzi / Yüz)",
                    Icons.fingerprint_rounded,
                    _biometricEnabled,
                    (value) async {
                      if (!_pinLockEnabled && value) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: Colors.black,
                            content: Text('Önce 4 Haneli PIN Kilidini açmalısınız.', style: GoogleFonts.outfit(fontWeight: FontWeight.w800, color: Colors.white)),
                          ),
                        );
                        return;
                      }
                      if (value) {
                        final verified = await BiometricService().authenticate();
                        if (!verified) return;
                      }
                      await BiometricService().setBiometricLockEnabled(value);
                      if (mounted) {
                        setState(() => _biometricEnabled = value);
                      }
                    },
                  ),
                _buildSettingItem(context, "Dil Seçeneği", Icons.language, trailing: "Türkçe"),
                _buildSettingItem(
                  context,
                  "Tema Görünümü",
                  Icons.palette_outlined,
                  trailing: themeLabel,
                  onTap: () => _showThemeSelectionDialog(context, themeProvider),
                ),
                
                const SizedBox(height: 32),
                _buildSectionHeader("HUKUKİ"),
                _buildSettingItem(
                  context, 
                  "Kullanım Koşulları", 
                  Icons.description_outlined,
                  onTap: () => _launchUrl("https://dengim.app/terms"),
                ),
                _buildSettingItem(
                  context, 
                  "Gizlilik Politikası", 
                  Icons.policy_outlined,
                  onTap: () => _launchUrl("https://dengim.app/privacy"),
                ),

                const SizedBox(height: 32),
                _buildSectionHeader("DESTEK & KAMPANYALAR"),
                Consumer<UserProvider>(
                  builder: (context, provider, _) {
                    final user = provider.currentUser;
                    final hasUsed = user?.hasUsedReferralCode ?? false;
                    return Column(
                      children: [
                        _buildSettingItem(
                          context,
                          "Davet Et & Kredi Kazan",
                          Icons.card_giftcard_rounded,
                          onTap: () {
                            if (user != null) {
                              InviteEarnModal.show(context, user);
                            }
                          },
                        ),
                        if (!hasUsed)
                          _buildSettingItem(
                            context,
                            "Referans Kodu Gir (+10 Kredi)",
                            Icons.group_add_outlined,
                            onTap: () => _showReferralCodeDialog(context),
                          )
                        else
                          _buildSettingItem(
                            context,
                            "Referans Kodu",
                            Icons.group_add_outlined,
                            trailing: "Uygulandı",
                            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  "Zaten bir referans kodu kullandınız.",
                                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                backgroundColor: AppColors.primary,
                                behavior: SnackBarBehavior.floating,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                _buildSettingItem(
                  context,
                  "Promosyon Kodu Kullan",
                  Icons.confirmation_number_outlined,
                  onTap: () => PromoCodeDialog.show(context),
                ),
                _buildSettingItem(
                  context,
                  "Yardım ve Destek",
                  Icons.help_outline,
                  onTap: () => _showHelpSupportModal(context),
                ),
                _buildSettingItem(
                  context,
                  "Bizi Değerlendir",
                  Icons.star_outline,
                  onTap: () {
                    final config = context.read<SystemConfigProvider>();
                    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
                    final storeUrl = isIos ? config.appStoreUrl : config.playStoreUrl;
                    _launchUrl(storeUrl.isNotEmpty
                        ? storeUrl
                        : "https://play.google.com/store/apps/details?id=dengim.kim");
                  },
                ),
                
                const SizedBox(height: 48),
                
                // Logout Button
                GestureDetector(
                  onTap: _logout,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1B1B1D) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor, width: 1.0),
                      boxShadow: isDark ? null : [AppColors.neoShadowSmall],
                    ),
                    child: Center(
                      child: Text(
                        "ÇIKIŞ YAP",
                        style: GoogleFonts.outfit(
                          color: elementColor,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Delete Account Button
                GestureDetector(
                  onTap: () => _showDeleteConfirmation(context),
                  child: Center(
                    child: Text(
                      "HESABIMI KALICI OLARAK SİL",
                      style: GoogleFonts.outfit(
                        color: AppColors.red,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 32),
                 Center(
                  child: Text(
                    "v1.3.6 (36)",
                    style: GoogleFonts.outfit(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
          
          if (_isDeleting)
            Container(
              color: Colors.black.withValues(alpha: 0.8),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppColors.primary, strokeWidth: 5),
                    const SizedBox(height: 24),
                    Text(
                      'HESAP SİLİNİYOR...',
                      style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final elementColor = isDark ? Colors.white : Colors.black;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 4),
      child: Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 14,
          fontWeight: FontWeight.w900,
          color: elementColor,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingItem(
    BuildContext context, 
    String title, 
    IconData icon, 
    {String? trailing, VoidCallback? onTap}
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1B1B1D) : Colors.white;
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);
    final elementColor = isDark ? Colors.white : Colors.black;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.0),
          boxShadow: isDark ? null : [AppColors.neoShadowSmall],
        ),
        child: Row(
          children: [
            Icon(icon, color: elementColor, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.outfit(color: elementColor, fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
            if (trailing != null)
              Flexible(
                child: Text(
                  trailing,
                  style: GoogleFonts.outfit(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              )
            else
              Icon(Icons.arrow_forward_ios, color: elementColor, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchItem(
    BuildContext context,
    String title,
    IconData icon,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1B1B1D) : Colors.white;
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);
    final elementColor = isDark ? Colors.white : Colors.black;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: isDark ? null : [AppColors.neoShadowSmall],
      ),
      child: Row(
        children: [
          Icon(icon, color: elementColor, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.outfit(color: elementColor, fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
          Theme(
            data: theme.copyWith(
              switchTheme: SwitchThemeData(
                thumbColor: WidgetStateProperty.all(value ? Colors.white : Colors.grey[300]),
                trackColor: WidgetStateProperty.all(value ? AppColors.primary : (isDark ? Colors.grey[800] : Colors.grey[200])),
              ),
            ),
            child: Switch(
              value: value,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog(String title, String message) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final elementColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: borderColor, width: 1.0),
        ),
        title: Text(title.toUpperCase(), style: GoogleFonts.outfit(color: elementColor, fontWeight: FontWeight.w900)),
        content: Text(message, style: GoogleFonts.outfit(color: elementColor, fontWeight: FontWeight.w600)),
        actions: [
          TextButton(
            child: Text("TAMAM", style: GoogleFonts.outfit(color: elementColor, fontWeight: FontWeight.w900)),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null || user.email!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu hesap e-posta ile bağlı olmadığı için şifre sıfırlanamaz.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final outerContext = context;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final elementColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: borderColor, width: 1.0),
        ),
        title: Text("ŞİFRE SIFIRLA", style: GoogleFonts.outfit(color: elementColor, fontWeight: FontWeight.w900)),
        content: Text(
          "E-POSTA ADRESİNİZE ŞİFRE SIFIRLAMA BAĞLANTISI GÖNDERİLSİN Mİ?\n\n$_userEmail",
          style: GoogleFonts.outfit(color: elementColor, fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            child: Text(
              "İPTAL",
              style: GoogleFonts.outfit(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () => Navigator.pop(dialogContext),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? Colors.white : const Color(0xFF111113),
              foregroundColor: isDark ? const Color(0xFF111113) : Colors.white,
              minimumSize: const Size(120, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(outerContext);
              Navigator.pop(dialogContext);
              try {
                await AuthService().resetPassword(user.email!);
                messenger.showSnackBar(
                  SnackBar(
                    backgroundColor: const Color(0xFF18181B),
                    content: Text('Şifre sıfırlama e-postası gönderildi.', style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                );
              } catch (e) {
                if (outerContext.mounted) {
                  ErrorHandler.showError(outerContext, "Hata: $e");
                }
              }
            },
            child: Text("GÖNDER", style: GoogleFonts.outfit(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ErrorHandler.showError(context, "Bağlantı açılamıyor. Lütfen daha sonra tekrar deneyin.");
        }
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, "Bağlantı açılamıyor. Lütfen daha sonra tekrar deneyin.");
      }
    }
  }

  Future<void> _logout() async {
    try {
      await PinLockService().clearAll();
      await BiometricService().setBiometricLockEnabled(false);
      NotificationService().resetUiReady();
      await AuthService().signOut();
      if (mounted) {
        context.read<UserProvider>().clearUser();
        context.read<DiscoveryProvider>().resetSeenUsers();
        context.read<ChatProvider>().reset();
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (c) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.showError(context, "Çıkış yapılamadı: $e");
      }
    }
  }

  void _showDeleteConfirmation(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = theme.colorScheme.surface;
    final elementColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: borderColor, width: 1.0),
        ),
        title: Row(
          children: [
            const Icon(Icons.warning_rounded, color: AppColors.red, size: 28),
            const SizedBox(width: 12),
            Text("HESABINI SİL?", style: GoogleFonts.outfit(color: elementColor, fontWeight: FontWeight.w900)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "BU İŞLEM GERİ ALINAMAZ!\n",
              style: GoogleFonts.outfit(color: AppColors.red, fontWeight: FontWeight.w900),
            ),
            Text(
              "• PROFİLİN KALICI OLARAK SİLİNECEK\n• TÜM EŞLEŞMELERİN KAYBOLACAK\n• MESAJ GEÇMİŞİN SİLİNECEK",
              style: GoogleFonts.outfit(color: elementColor, fontWeight: FontWeight.w700, height: 1.6),
            ),
          ],
        ),
        actions: [
          TextButton(
            child: Text("İPTAL", style: GoogleFonts.outfit(color: isDark ? Colors.white70 : Colors.black, fontWeight: FontWeight.w900)),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
              minimumSize: const Size(120, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: borderColor, width: 1.0),
              ),
              elevation: 0,
            ),
            onPressed: () {
              Navigator.pop(context);
              _showSecondaryDeleteVerification(context);
            },
            child: Text("EVET, SİL", style: GoogleFonts.outfit(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _showSecondaryDeleteVerification(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = theme.colorScheme.surface;
    final elementColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        bool isValid = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: bgColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: borderColor, width: 1.0),
              ),
              title: Text(
                "SON ONAY: 'delete' YAZIN",
                style: GoogleFonts.outfit(color: elementColor, fontWeight: FontWeight.w900, fontSize: 16),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Hesabınızı kalıcı olarak silmek istediğinizden eminseniz, onaylamak için aşağıya 'delete' yazınız:",
                    style: GoogleFonts.outfit(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    style: GoogleFonts.outfit(color: elementColor, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      hintText: "delete",
                      hintStyle: GoogleFonts.outfit(color: isDark ? Colors.white30 : Colors.black38),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF191C24) : const Color(0xFFF2F4F7),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.red, width: 1.5),
                      ),
                    ),
                    onChanged: (val) {
                      setDialogState(() {
                        isValid = val.trim().toLowerCase() == 'delete';
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  child: Text("İPTAL", style: GoogleFonts.outfit(color: isDark ? Colors.white70 : Colors.black, fontWeight: FontWeight.w900)),
                  onPressed: () => Navigator.pop(context),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isValid ? AppColors.red : Colors.grey,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(130, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  onPressed: isValid
                      ? () async {
                          Navigator.pop(context);
                          await _deleteAccount();
                        }
                      : null,
                  child: Text("HESABI SİL", style: GoogleFonts.outfit(fontWeight: FontWeight.w900)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteAccount() async {
    setState(() => _isDeleting = true);
    
    try {
      await AuthService().deleteAccount();
      
      if (mounted) {
        context.read<UserProvider>().clearUser();
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (c) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isDeleting = false);
        ErrorHandler.showError(context, "Hesap silinemedi: $e");
      }
    }
  }

  void _onPassportTap() {
    final userProvider = context.read<UserProvider>();
    final isPremium = userProvider.currentUser?.isPremium ?? false;

    if (!isPremium) {
       Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumOfferScreen()));
       return;
    }

    _showPassportDialog();
  }

  void _showPassportDialog() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.scaffoldDark : Colors.white;
    final elementColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(top: BorderSide(color: borderColor, width: 1.0)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 60, 
              height: 6, 
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12, 
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "DENGİM PASAPORT",
              style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.w900, color: elementColor),
            ),
            const SizedBox(height: 8),
            Text(
              "İSTEDİĞİN ŞEHRE IŞINLAN VE EŞLEŞ!",
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                   _buildCityItem("Mevcut Konumum", Icons.my_location, isSelected: true),
                   _buildCityItem("İstanbul", Icons.location_city),
                   _buildCityItem("Ankara", Icons.location_city),
                   _buildCityItem("İzmir", Icons.location_city),
                   _buildCityItem("Antalya", Icons.location_city),
                   _buildCityItem("Londra", Icons.public),
                   _buildCityItem("New York", Icons.public),
                   _buildCityItem("Paris", Icons.public),
                   _buildCityItem("Tokyo", Icons.public),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCityItem(String name, IconData icon, {bool isSelected = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final itemBgColor = isSelected 
        ? AppColors.primary 
        : (isDark ? AppColors.cardDark : Colors.white);
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);
    final textColor = isSelected ? Colors.white : (isDark ? Colors.white : Colors.black);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: itemBgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isSelected ? Colors.transparent : borderColor, width: 1.0),
        boxShadow: isSelected || isDark ? null : [AppColors.neoShadowSmall],
      ),
      child: ListTile(
        leading: Icon(icon, color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black), size: 28),
        title: Text(name.toUpperCase(), style: GoogleFonts.outfit(color: textColor, fontWeight: FontWeight.w900, fontSize: 16)),
        trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.white) : null,
        onTap: () {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: Colors.black,
              behavior: SnackBarBehavior.floating,
              content: Text(
                name == "Mevcut Konumum"
                    ? 'Şu an mevcut GPS konumunuz kullanılıyor.'
                    : 'Pasaport ($name) özelliği yakında kullanıma açılacak.',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showThemeSelectionDialog(BuildContext context, ThemeProvider themeProvider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: borderColor, width: 1.0),
        ),
        title: Text(
          "TEMA SEÇİNİZ",
          style: GoogleFonts.outfit(color: Theme.of(context).textTheme.bodyLarge?.color, fontWeight: FontWeight.w900),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildThemeOptionTile(
              context,
              title: "AÇIK TEMA",
              icon: Icons.light_mode_outlined,
              isSelected: themeProvider.themeMode == ThemeMode.light,
              onTap: () {
                themeProvider.setThemeMode(ThemeMode.light);
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 12),
            _buildThemeOptionTile(
              context,
              title: "KOYU TEMA",
              icon: Icons.dark_mode_outlined,
              isSelected: themeProvider.themeMode == ThemeMode.dark,
              onTap: () {
                themeProvider.setThemeMode(ThemeMode.dark);
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 12),
            _buildThemeOptionTile(
              context,
              title: "CİHAZ TEMASI",
              icon: Icons.brightness_auto_outlined,
              isSelected: themeProvider.themeMode == ThemeMode.system,
              onTap: () {
                themeProvider.setThemeMode(ThemeMode.system);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeOptionTile(
    BuildContext context, {
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? Colors.white10 : const Color(0xFFEEEEEE);
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : (isDark ? const Color(0xFF1B1B1D) : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? Colors.transparent : borderColor, width: 1.0),
          boxShadow: isSelected || isDark ? null : [AppColors.neoShadowSmall],
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? Colors.white : (isDark ? Colors.white : Colors.black), size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.outfit(
                  color: isSelected ? Colors.white : (isDark ? Colors.white : Colors.black),
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
          ],
        ),
      ),
    );
  }

  void _showReferralCodeDialog(BuildContext outerContext) {
    final controller = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: outerContext,
      builder: (dialogContext) => StatefulBuilder(
        builder: (builderContext, setDialogState) {
          final isDark = Theme.of(builderContext).brightness == Brightness.dark;
          final bgColor = Theme.of(builderContext).colorScheme.surface;
          final textColor = isDark ? Colors.white : Colors.black;
          final borderColor = isDark ? const Color(0xFF262629) : const Color(0xFFEEEEEE);

          return AlertDialog(
            backgroundColor: bgColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: borderColor, width: 1.0),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.card_giftcard_rounded, color: textColor, size: 22),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'REFERANS KODU GİR',
                    style: GoogleFonts.outfit(
                      color: textColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Seni Dengim\'e davet eden arkadaşının referans kodunu girerek +10 Hoş Geldin Kredisi kazan.',
                  style: GoogleFonts.outfit(
                    color: isDark ? Colors.white70 : Colors.black87,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.characters,
                  style: GoogleFonts.outfit(color: textColor, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                  decoration: InputDecoration(
                    hintText: 'Örn: ABC12345',
                    hintStyle: GoogleFonts.outfit(color: isDark ? Colors.white30 : Colors.black38, letterSpacing: 0),
                    filled: true,
                    fillColor: isDark ? const Color(0xFF19191C) : const Color(0xFFF4F4F5),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: textColor, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text('İPTAL', style: GoogleFonts.outfit(color: isDark ? Colors.white70 : Colors.black, fontWeight: FontWeight.bold)),
              ),
              ElevatedButton(
                onPressed: isLoading
                    ? null
                    : () async {
                        final code = controller.text.trim();
                        if (code.isEmpty) return;

                        setDialogState(() => isLoading = true);
                        final result = await ProfileService().applyReferralCode(code);
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                        if (result['success'] == true) {
                          await HapticFeedback.heavyImpact();
                          if (outerContext.mounted) {
                            await outerContext.read<CreditProvider>().init();
                            if (!outerContext.mounted) return;
                            await outerContext.read<UserProvider>().loadCurrentUser();
                            if (!outerContext.mounted) return;
                            ScaffoldMessenger.of(outerContext).showSnackBar(
                              SnackBar(
                                content: Text(
                                  result['message'].toString(),
                                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                backgroundColor: AppColors.success,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        } else {
                          await HapticFeedback.vibrate();
                          if (outerContext.mounted) {
                            ScaffoldMessenger.of(outerContext).showSnackBar(
                              SnackBar(
                                content: Text(
                                  result['message'].toString(),
                                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                backgroundColor: AppColors.error,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? Colors.white : const Color(0xFF111113),
                  foregroundColor: isDark ? const Color(0xFF111113) : Colors.white,
                  minimumSize: const Size(110, 46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: isLoading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: isDark ? const Color(0xFF111113) : Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text('UYGULA', style: GoogleFonts.outfit(fontWeight: FontWeight.w900)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFaqTile(BuildContext context, {required String title, required String content}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        iconColor: AppColors.primary,
        collapsedIconColor: isDark ? Colors.white60 : Colors.black54,
        title: Text(
          title,
          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              content,
              style: GoogleFonts.outfit(fontSize: 12, color: isDark ? Colors.white70 : Colors.black54, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  void _showHelpSupportModal(BuildContext context) {
    final subjectCtrl = TextEditingController();
    final messageCtrl = TextEditingController();
    String selectedCategory = 'general';
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        final isDark = Theme.of(bottomSheetContext).brightness == Brightness.dark;
        final cardColor = isDark ? const Color(0xFF14161B) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;
        final subtitleColor = isDark ? Colors.white70 : Colors.black54;
        final uid = FirebaseAuth.instance.currentUser?.uid;
        final userProfile = context.read<UserProvider>().currentUser;

        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetCtx).size.height * 0.88,
                ),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 20,
                  bottom: MediaQuery.of(sheetCtx).padding.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white24 : Colors.black12,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.help_outline_rounded, color: AppColors.primary, size: 24),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            'YARDIM VE DESTEK',
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: textColor,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Sorularınız, teknik sorunlarınız veya önerileriniz için doğrudan uygulama içi destek talebi oluşturabilirsiniz.',
                        style: GoogleFonts.outfit(fontSize: 13, color: subtitleColor, height: 1.4),
                      ),
                      const SizedBox(height: 20),

                      // Uygulama İçi Destek Talebi Formu
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E212A) : const Color(0xFFF5F7FA),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: isDark ? const Color(0xFF262934) : const Color(0xFFE5E7EB)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'YENİ DESTEK TALEBİ OLUŞTUR',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              value: selectedCategory,
                              dropdownColor: isDark ? const Color(0xFF1E212A) : Colors.white,
                              style: GoogleFonts.outfit(color: textColor, fontSize: 13, fontWeight: FontWeight.w600),
                              decoration: InputDecoration(
                                labelText: 'Kategori',
                                labelStyle: GoogleFonts.outfit(color: subtitleColor, fontSize: 12),
                                filled: true,
                                fillColor: isDark ? const Color(0xFF14161B) : Colors.white,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'general', child: Text('Genel Soru')),
                                DropdownMenuItem(value: 'technical', child: Text('Teknik Sorun / Hata')),
                                DropdownMenuItem(value: 'payment', child: Text('Ödeme / Abonelik')),
                                DropdownMenuItem(value: 'safety', child: Text('Güvenlik / Şikayet')),
                              ],
                              onChanged: (val) {
                                if (val != null) setSheetState(() => selectedCategory = val);
                              },
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: subjectCtrl,
                              style: GoogleFonts.outfit(color: textColor, fontSize: 13),
                              decoration: InputDecoration(
                                hintText: 'Konu başlığı (örn: Kredi yüklenmedi)',
                                hintStyle: GoogleFonts.outfit(color: subtitleColor, fontSize: 12),
                                filled: true,
                                fillColor: isDark ? const Color(0xFF14161B) : Colors.white,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: messageCtrl,
                              maxLines: 3,
                              style: GoogleFonts.outfit(color: textColor, fontSize: 13),
                              decoration: InputDecoration(
                                hintText: 'Sorununuzu kısaca açıklayın...',
                                hintStyle: GoogleFonts.outfit(color: subtitleColor, fontSize: 12),
                                filled: true,
                                fillColor: isDark ? const Color(0xFF14161B) : Colors.white,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                contentPadding: const EdgeInsets.all(12),
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      final subject = subjectCtrl.text.trim();
                                      final content = messageCtrl.text.trim();
                                      if (subject.isEmpty || content.isEmpty || uid == null) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Lütfen konu ve mesaj alanlarını doldurun.'),
                                            backgroundColor: AppColors.error,
                                          ),
                                        );
                                        return;
                                      }
                                      setSheetState(() => isSubmitting = true);
                                      try {
                                        final now = Timestamp.now();
                                        final senderName = userProfile?.name ?? 'Kullanıcı';
                                        await FirebaseFirestore.instance.collection('support_tickets').add({
                                          'userId': uid,
                                          'userName': senderName,
                                          'userEmail': _userEmail,
                                          'subject': subject,
                                          'category': selectedCategory,
                                          'status': 'open',
                                          'messages': [
                                            {
                                              'id': 'msg_${DateTime.now().millisecondsSinceEpoch}',
                                              'senderId': uid,
                                              'senderName': senderName,
                                              'senderType': 'user',
                                              'content': content,
                                              'createdAt': now,
                                            }
                                          ],
                                          'createdAt': FieldValue.serverTimestamp(),
                                          'updatedAt': FieldValue.serverTimestamp(),
                                        });
                                        subjectCtrl.clear();
                                        messageCtrl.clear();
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Destek talebiniz ekibimize iletildi!', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
                                              backgroundColor: AppColors.success,
                                              behavior: SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        if (mounted) {
                                          ErrorHandler.showError(context, 'Talep gönderilemedi: $e');
                                        }
                                      } finally {
                                        if (sheetCtx.mounted) setSheetState(() => isSubmitting = false);
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 44),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Text(
                                isSubmitting ? 'GÖNDERİLİYOR...' : 'DESTEK TALEBİ GÖNDER',
                                style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (uid != null) ...[
                        const SizedBox(height: 18),
                        Text('TALEPLERİM', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w900, color: subtitleColor, letterSpacing: 1)),
                        const SizedBox(height: 8),
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('support_tickets')
                              .where('userId', isEqualTo: uid)
                              .limit(10)
                              .snapshots(),
                          builder: (ctx, snap) {
                            if (!snap.hasData || snap.data!.docs.isEmpty) {
                              return Text(
                                'Henüz oluşturulmuş destek talebiniz yok.',
                                style: GoogleFonts.outfit(fontSize: 12, color: subtitleColor),
                              );
                            }
                            return Column(
                              children: snap.data!.docs.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final status = (data['status'] ?? 'open').toString();
                                final msgs = List<Map<String, dynamic>>.from(
                                  (data['messages'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)),
                                );
                                final lastReply = msgs.isNotEmpty ? (msgs.last['content'] ?? '') : '';
                                final isResolved = status == 'resolved' || status == 'closed';
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF1E212A) : const Color(0xFFF5F7FA),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              (data['subject'] ?? 'Destek').toString(),
                                              style: GoogleFonts.outfit(fontWeight: FontWeight.w800, color: textColor, fontSize: 13),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isResolved ? AppColors.success.withValues(alpha: 0.15) : AppColors.primary.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              isResolved ? 'ÇÖZÜLDÜ' : 'AÇIK',
                                              style: GoogleFonts.outfit(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w900,
                                                color: isResolved ? AppColors.success : AppColors.primary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (lastReply.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          lastReply.toString(),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.outfit(fontSize: 11, color: subtitleColor),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ],

                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E212A) : const Color(0xFFF5F7FA),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.email_outlined, color: AppColors.primary, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Alternatif E-Posta', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: textColor, fontSize: 13)),
                                  Text('support@dengim.app', style: GoogleFonts.outfit(color: subtitleColor, fontSize: 12)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.primary),
                              onPressed: () {
                                Clipboard.setData(const ClipboardData(text: "support@dengim.app"));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('E-posta adresi kopyalandı!', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
                                    backgroundColor: AppColors.success,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),
                      Text('SIKÇA SORULAN SORULAR', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w900, color: subtitleColor, letterSpacing: 1)),
                      const SizedBox(height: 10),

                      _buildFaqTile(
                        context,
                        title: 'Krediler nasıl yüklenir ve kullanılır?',
                        content: 'Günlük giriş yaparak, reklam izleyerek veya arkadaşlarınızı davet ederek ücretsiz kredi kazanabilirsiniz. Kredilerinizle Süper Beğeni, Boost ve Profil Görüntüleme hakları satın alabilirsiniz.',
                      ),
                      _buildFaqTile(
                        context,
                        title: 'Hesabımı ve verilerimi nasıl silebilirim?',
                        content: 'Ayarlar > Hesabı Sil seçeneğine tıklayarak tüm verilerinizi, eşleşmelerinizi ve mesajlarınızı kalıcı olarak silebilirsiniz.',
                      ),
                      _buildFaqTile(
                        context,
                        title: 'Konum izni ve gizlilik',
                        content: 'Konum bilginiz yalnızca yakınınızdaki kişileri keşfetmeniz için kullanılır ve tam adresiniz diğer kullanıcılarla asla paylaşılmaz.',
                      ),

                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(bottomSheetContext),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text('KAPAT', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 14)),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
