import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/log_service.dart';

/// 4-Haneli PIN Kodu Kilit Servisi (Tuzlanmış SHA-256 + Kaba Kuvvet Koruması)
class PinLockService {
  static final PinLockService _instance = PinLockService._internal();
  factory PinLockService() => _instance;
  PinLockService._internal();

  static const String _keyPinEnabled = 'pin_lock_enabled';
  static const String _keyLegacyPinCode = 'pin_lock_code';
  static const String _keyPinHash = 'pin_lock_hash_v2';
  static const String _keyPinSalt = 'pin_lock_salt_v2';
  static const String _keyFailedAttempts = 'pin_failed_attempts';
  static const String _keyLockedUntil = 'pin_locked_until_ms';

  static const int maxFailedAttempts = 5;
  static const Duration lockoutDuration = Duration(seconds: 30);

  String _generateSalt([int length = 16]) {
    final rng = Random.secure();
    const chars = '0123456789abcdef';
    return List.generate(length * 2, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  /// Saf Dart FIPS 180-4 SHA-256 özeti
  String _sha256Hex(String input) {
    final bytes = utf8.encode(input);
    const k = <int>[
      0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
      0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
      0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
      0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
      0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
      0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
      0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
      0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    ];

    int rotr(int x, int n) => ((x & 0xffffffff) >> n) | ((x << (32 - n)) & 0xffffffff);

    final bitLen = bytes.length * 8;
    final padded = List<int>.from(bytes)..add(0x80);
    while ((padded.length + 8) % 64 != 0) {
      padded.add(0);
    }
    for (int shift = 56; shift >= 0; shift -= 8) {
      padded.add((bitLen >> shift) & 0xff);
    }

    int h0 = 0x6a09e667;
    int h1 = 0xbb67ae85;
    int h2 = 0x3c6ef372;
    int h3 = 0xa54ff53a;
    int h4 = 0x510e527f;
    int h5 = 0x9b05688c;
    int h6 = 0x1f83d9ab;
    int h7 = 0x5be0cd19;

    final w = List<int>.filled(64, 0);
    for (int offset = 0; offset < padded.length; offset += 64) {
      for (int i = 0; i < 16; i++) {
        final j = offset + i * 4;
        w[i] = ((padded[j] << 24) |
                (padded[j + 1] << 16) |
                (padded[j + 2] << 8) |
                padded[j + 3]) &
            0xffffffff;
      }
      for (int i = 16; i < 64; i++) {
        final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ ((w[i - 15] & 0xffffffff) >> 3);
        final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ ((w[i - 2] & 0xffffffff) >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }

      int a = h0, b = h1, c = h2, d = h3, e = h4, f = h5, g = h6, h = h7;
      for (int i = 0; i < 64; i++) {
        final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        final ch = (e & f) ^ ((~e) & g);
        final temp1 = (h + s1 + ch + k[i] + w[i]) & 0xffffffff;
        final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }

      h0 = (h0 + a) & 0xffffffff;
      h1 = (h1 + b) & 0xffffffff;
      h2 = (h2 + c) & 0xffffffff;
      h3 = (h3 + d) & 0xffffffff;
      h4 = (h4 + e) & 0xffffffff;
      h5 = (h5 + f) & 0xffffffff;
      h6 = (h6 + g) & 0xffffffff;
      h7 = (h7 + h) & 0xffffffff;
    }

    return [h0, h1, h2, h3, h4, h5, h6, h7]
        .map((v) => v.toRadixString(16).padLeft(8, '0'))
        .join();
  }

  String _hashPin(String salt, String pin) => _sha256Hex('$salt:$pin');

  /// Eski düz metin PIN varsa otomatik olarak tuzlanmış SHA-256'ya geçir
  Future<void> _migrateLegacyPinIfNeeded(SharedPreferences prefs) async {
    final legacy = prefs.getString(_keyLegacyPinCode);
    if (legacy != null && legacy.length == 4 && int.tryParse(legacy) != null) {
      final salt = _generateSalt();
      final hash = _hashPin(salt, legacy);
      await prefs.setString(_keyPinSalt, salt);
      await prefs.setString(_keyPinHash, hash);
      await prefs.remove(_keyLegacyPinCode);
      LogService.i("Migrated legacy plaintext PIN to salted hash.");
    } else if (legacy != null) {
      await prefs.remove(_keyLegacyPinCode);
    }
  }

  /// PIN kilidi aktif mi?
  Future<bool> isPinLockEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _migrateLegacyPinIfNeeded(prefs);
      final enabled = prefs.getBool(_keyPinEnabled) ?? false;
      final hash = prefs.getString(_keyPinHash);
      final salt = prefs.getString(_keyPinSalt);
      return enabled && hash != null && hash.isNotEmpty && salt != null && salt.isNotEmpty;
    } catch (e) {
      LogService.e("PinLock isPinLockEnabled error", e);
      return false;
    }
  }

  /// Geçici kilitlenme süresini (saniye cinsinden) döndürür; kilit yoksa 0
  Future<int> getRemainingLockoutSeconds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lockedUntil = prefs.getInt(_keyLockedUntil) ?? 0;
      if (lockedUntil <= 0) return 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (lockedUntil <= nowMs) {
        await prefs.remove(_keyLockedUntil);
        await prefs.setInt(_keyFailedAttempts, 0);
        return 0;
      }
      return ((lockedUntil - nowMs) / 1000).ceil();
    } catch (_) {
      return 0;
    }
  }

  /// Yeni PIN kodu kaydet ve kilidi aktifleştir
  Future<bool> setPin(String pin) async {
    if (pin.length != 4 || int.tryParse(pin) == null) {
      return false;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final salt = _generateSalt();
      final hash = _hashPin(salt, pin);
      await prefs.setString(_keyPinSalt, salt);
      await prefs.setString(_keyPinHash, hash);
      await prefs.remove(_keyLegacyPinCode);
      await prefs.setBool(_keyPinEnabled, true);
      await prefs.setInt(_keyFailedAttempts, 0);
      await prefs.remove(_keyLockedUntil);
      LogService.i("PIN lock set securely with salted hash.");
      return true;
    } catch (e) {
      LogService.e("PinLock setPin error", e);
      return false;
    }
  }

  /// Girilen PIN doğrulamasını yap (kilitlenme ve hata sayacı dahil)
  Future<bool> verifyPin(String inputPin) async {
    try {
      final remaining = await getRemainingLockoutSeconds();
      if (remaining > 0) return false;

      final prefs = await SharedPreferences.getInstance();
      await _migrateLegacyPinIfNeeded(prefs);

      final salt = prefs.getString(_keyPinSalt);
      final hash = prefs.getString(_keyPinHash);
      if (salt == null || hash == null) return false;

      final matches = _hashPin(salt, inputPin) == hash;
      if (matches) {
        await prefs.setInt(_keyFailedAttempts, 0);
        await prefs.remove(_keyLockedUntil);
        return true;
      }

      final attempts = (prefs.getInt(_keyFailedAttempts) ?? 0) + 1;
      await prefs.setInt(_keyFailedAttempts, attempts);
      if (attempts >= maxFailedAttempts) {
        final until = DateTime.now().add(lockoutDuration).millisecondsSinceEpoch;
        await prefs.setInt(_keyLockedUntil, until);
      }
      return false;
    } catch (e) {
      LogService.e("PinLock verifyPin error", e);
      return false;
    }
  }

  /// Hatalı deneme sayacını sıfırla (örn. biyometrik kilit açma sonrası)
  Future<void> resetFailedAttempts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyFailedAttempts, 0);
      await prefs.remove(_keyLockedUntil);
    } catch (_) {}
  }

  /// PIN kilidini tamamen kaldır
  Future<void> removePin() async {
    await clearAll();
  }

  /// Çıkış / hesap silme sırasında tüm PIN ve kilit verilerini temizle
  Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyLegacyPinCode);
      await prefs.remove(_keyPinHash);
      await prefs.remove(_keyPinSalt);
      await prefs.remove(_keyFailedAttempts);
      await prefs.remove(_keyLockedUntil);
      await prefs.setBool(_keyPinEnabled, false);
      LogService.i("PIN lock data cleared.");
    } catch (e) {
      LogService.e("PinLock clearAll error", e);
    }
  }
}
