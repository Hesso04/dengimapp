import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/log_service.dart';
import '../../features/auth/services/profile_service.dart';

/// Kredi Sistemi Servisi
/// Kullanıcılar kredi kazanabilir (reklam izleme, günlük giriş, başarımlar)
/// ve harcayabilir (super like, boost, profil ziyareti göster).
/// Kritik bakiye değişiklikleri sunucu taraflı Cloud Functions (europe-west1) üzerinden yapılır.
class CreditService {
  static final CreditService _instance = CreditService._internal();
  factory CreditService() => _instance;
  CreditService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(region: 'europe-west1');

  String? get _uid => _auth.currentUser?.uid;

  String _todayUtcKey() =>
      DateTime.now().toUtc().toIso8601String().substring(0, 10);

  // ══════════════════════════════════════════
  //  KREDİ FİYATLARI (Harcama - Cloud Function ile senkron)
  // ══════════════════════════════════════════
  static const int costSuperLike = 5;
  static const int costBoost = 25;
  static const int costSeeWhoLikedYou = 15;
  static const int costUndoSwipe = 3;
  static const int costProfileHighlight = 10;
  static const int costExtraSwipes10 = 10;

  // ══════════════════════════════════════════
  //  KREDİ KAZANIM MİKTARLARI
  // ══════════════════════════════════════════
  static const int rewardWatchAd = 5;           // Reklam izleme
  static const int rewardDailyLogin = 5;        // Günlük giriş
  static const int rewardProfileComplete = 10;  // Profil tamamlama (bir kez)
  static const int rewardFirstMatch = 5;        // İlk eşleşme (bir kez)
  static const int rewardInviteFriend = 15;     // Arkadaş davet etme
  static const int rewardStreakBonus = 5;       // 7 gün arka arkaya giriş bonusu

  // ══════════════════════════════════════════
  //  GÜNLÜK LİMİTLER
  // ══════════════════════════════════════════
  static const int maxDailyAdWatches = 5;       // Günde max 5 genel reklam izleyebilir
  static const int freeDefaultDailyMessageCredits = 8; // Normal kullanıcı günlük mesaj kredisi
  static const int maxDailyMessageAdWatches = 10;      // Reklamla kazanılabilecek max mesaj kredisi reklamı (10/gün)

  // ══════════════════════════════════════════
  //  MESAJLAŞMA KREDİSİ İŞLEMLERİ
  // ══════════════════════════════════════════

  /// Bugünkü kalan mesaj kredisini ve izlenen mesaj reklamı sayısını getir
  Future<Map<String, int>> getTodayMessageCreditInfo() async {
    if (_uid == null) {
      return {'remaining': freeDefaultDailyMessageCredits, 'adWatches': 0};
    }
    try {
      final now = DateTime.now();
      final dateKey = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      final doc = await _firestore
          .collection('users').doc(_uid)
          .collection('stats').doc('message_credits')
          .get();

      if (!doc.exists || doc.data()?['lastDate'] != dateKey) {
        // Yeni gün -> 8 kredi tanımla
        await _firestore
            .collection('users').doc(_uid)
            .collection('stats').doc('message_credits')
            .set({
          'lastDate': dateKey,
          'remaining': freeDefaultDailyMessageCredits,
          'adWatches': 0,
        });
        return {'remaining': freeDefaultDailyMessageCredits, 'adWatches': 0};
      }

      final data = doc.data()!;
      return {
        'remaining': data['remaining']?.toInt() ?? freeDefaultDailyMessageCredits,
        'adWatches': data['adWatches']?.toInt() ?? 0,
      };
    } catch (e) {
      LogService.e("Get message credit info error", e);
      return {'remaining': freeDefaultDailyMessageCredits, 'adWatches': 0};
    }
  }

  /// Mesaj kredisi kullan (1 adet düş) - Transaction ile atomik
  Future<bool> useMessageCredit() async {
    if (_uid == null) return true;
    try {
      final now = DateTime.now();
      final dateKey = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
      final docRef = _firestore
          .collection('users').doc(_uid)
          .collection('stats').doc('message_credits');

      return await _firestore.runTransaction<bool>((transaction) async {
        final doc = await transaction.get(docRef);

        int remaining = freeDefaultDailyMessageCredits;
        int adWatches = 0;

        if (doc.exists && doc.data()?['lastDate'] == dateKey) {
          remaining = doc.data()?['remaining']?.toInt() ?? 0;
          adWatches = doc.data()?['adWatches']?.toInt() ?? 0;
        }

        if (remaining <= 0) return false;

        transaction.set(docRef, {
          'lastDate': dateKey,
          'remaining': remaining - 1,
          'adWatches': adWatches,
        });
        return true;
      });
    } catch (e) {
      LogService.e("Use message credit error", e);
      return false;
    }
  }

  /// Reklam izleyerek +1 mesaj kredisi kazan - Transaction ile atomik
  Future<bool> rewardForMessageCreditAd() async {
    if (_uid == null) return false;
    try {
      final now = DateTime.now();
      final dateKey = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
      final docRef = _firestore
          .collection('users').doc(_uid)
          .collection('stats').doc('message_credits');

      return await _firestore.runTransaction<bool>((transaction) async {
        final doc = await transaction.get(docRef);

        int remaining = freeDefaultDailyMessageCredits;
        int adWatches = 0;

        if (doc.exists && doc.data()?['lastDate'] == dateKey) {
          remaining = doc.data()?['remaining']?.toInt() ?? 0;
          adWatches = doc.data()?['adWatches']?.toInt() ?? 0;
        }

        if (adWatches >= maxDailyMessageAdWatches) {
          LogService.w("Daily message credit ad limit reached: $adWatches/$maxDailyMessageAdWatches");
          return false;
        }

        transaction.set(docRef, {
          'lastDate': dateKey,
          'remaining': remaining + 1,
          'adWatches': adWatches + 1,
        });
        return true;
      });
    } catch (e) {
      LogService.e("Reward for message credit ad error", e);
      return false;
    }
  }

  // ══════════════════════════════════════════
  //  BAKİYE İŞLEMLERİ
  // ══════════════════════════════════════════

  /// Kullanıcının mevcut kredi bakiyesini getir
  Future<int> getBalance() async {
    if (_uid == null) return 0;
    try {
      final doc = await _firestore.collection('users').doc(_uid).get();
      return doc.data()?['credits']?.toInt() ?? 0;
    } catch (e) {
      LogService.e("Credit getBalance error", e);
      return 0;
    }
  }

  /// Kredi bakiyesini stream olarak dinle (gerçek zamanlı)
  Stream<int> getBalanceStream() {
    if (_uid == null) return Stream.value(0);
    return _firestore.collection('users').doc(_uid).snapshots().map((doc) {
      return doc.data()?['credits']?.toInt() ?? 0;
    });
  }

  /// Kredi ekle (kazanım - geriye dönük uyumluluk)
  /// Güvenlik nedeniyle doğrudan client credit artırımı kapalıdır.
  Future<bool> addCredits(int amount, String reason) async {
    LogService.w("Direct addCredits($amount, $reason) blocked; use server-side reward callables.");
    return false;
  }

  bool _isFunctionUnavailable(Object e) {
    if (e is FirebaseFunctionsException) {
      return e.code == 'not-found' ||
          e.code == 'unavailable' ||
          e.code == 'unimplemented' ||
          e.code == 'internal' ||
          e.code == 'unknown';
    }
    final msg = e.toString().toLowerCase();
    return msg.contains('cors') ||
        msg.contains('not-found') ||
        msg.contains('failed to fetch') ||
        msg.contains('xmlhttprequest') ||
        msg.contains('network');
  }

  Future<void> _logTransaction(int amount, String reason, String type) async {
    if (_uid == null) return;
    try {
      await _firestore
          .collection('users')
          .doc(_uid)
          .collection('credit_transactions')
          .add({
        'amount': amount,
        'description': reason,
        'reason': reason,
        'type': type,
        'createdAt': FieldValue.serverTimestamp(),
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      LogService.w("Log transaction warning: $e");
    }
  }

  /// Promosyon kodu kullan (Cloud Function + Firestore fallback + Referans fallback)
  Future<Map<String, dynamic>> redeemPromoCode(String code) async {
    if (_uid == null) {
      return {'success': false, 'message': 'Oturum açmanız gerekmektedir.'};
    }
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) {
      return {'success': false, 'message': 'Lütfen geçerli bir kod giriniz.'};
    }

    try {
      final callable = _functions.httpsCallable('redeemPromoCode');
      final result = await callable.call<Map<String, dynamic>>({'code': cleanCode});
      final data = Map<String, dynamic>.from(result.data);
      final int creditAmount = (data['creditsAdded'] as num?)?.toInt() ?? 0;

      LogService.i("Promo code redeemed via Cloud Function: $cleanCode (+$creditAmount credits)");
      return {
        'success': true,
        'amount': creditAmount,
        'newBalance': (data['newBalance'] as num?)?.toInt(),
        'message': 'Tebrikler! +$creditAmount Kredi hesabınıza tanımlandı.',
      };
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'not-found') {
        final localResult = await _redeemPromoCodeFirestore(cleanCode);
        if (localResult['found'] == true) return localResult;
        final refResult = await ProfileService().applyReferralCode(cleanCode);
        if (refResult['success'] == true) return refResult;
        if (refResult['message'] != 'Geçersiz referans kodu.') return refResult;
        return {
          'success': false,
          'message': 'Geçersiz veya süresi dolmuş promosyon/referans kodu.',
        };
      }
      if (_isFunctionUnavailable(e)) {
        final localResult = await _redeemPromoCodeFirestore(cleanCode);
        if (localResult['found'] == true) return localResult;
        final refResult = await ProfileService().applyReferralCode(cleanCode);
        if (refResult['success'] == true) return refResult;
        if (refResult['message'] != 'Geçersiz referans kodu.') return refResult;
        return {
          'success': false,
          'message': 'Geçersiz veya süresi dolmuş promosyon/referans kodu.',
        };
      }
      LogService.w("Redeem promo code rejected (${e.code}): ${e.message}");
      return {
        'success': false,
        'message': e.message ?? 'Promosyon kodu kullanılamadı.',
      };
    } catch (e) {
      if (_isFunctionUnavailable(e)) {
        final localResult = await _redeemPromoCodeFirestore(cleanCode);
        if (localResult['found'] == true) return localResult;
        final refResult = await ProfileService().applyReferralCode(cleanCode);
        if (refResult['success'] == true) return refResult;
        if (refResult['message'] != 'Geçersiz referans kodu.') return refResult;
        return {
          'success': false,
          'message': 'Geçersiz veya süresi dolmuş promosyon/referans kodu.',
        };
      }
      LogService.e("Redeem promo code error", e);
      return {
        'success': false,
        'message': 'Promosyon kodu işlenirken bir hata oluştu.',
      };
    }
  }

  Future<Map<String, dynamic>> _redeemPromoCodeFirestore(String cleanCode) async {
    try {
      final uid = _uid!;
      final query = await _firestore
          .collection('promo_codes')
          .where('code', isEqualTo: cleanCode)
          .limit(1)
          .get();

      DocumentReference<Map<String, dynamic>>? promoRef;
      if (query.docs.isNotEmpty) {
        promoRef = query.docs.first.reference;
      } else {
        final directDoc = await _firestore.collection('promo_codes').doc(cleanCode).get();
        if (directDoc.exists) promoRef = directDoc.reference;
      }

      if (promoRef == null) {
        return {'found': false, 'success': false, 'message': 'Geçersiz promosyon kodu.'};
      }

      int addedCredits = 0;
      int newBalance = 0;

      await _firestore.runTransaction((tx) async {
        final userRef = _firestore.collection('users').doc(uid);
        final promoSnap = await tx.get(promoRef!);
        final userSnap = await tx.get(userRef);

        if (!promoSnap.exists) throw Exception('Promosyon kodu bulunamadı.');
        if (!userSnap.exists) throw Exception('Kullanıcı profili bulunamadı.');

        final pData = promoSnap.data()!;
        if (pData['isActive'] == false) {
          throw Exception('Bu promosyon kodu aktif değil.');
        }

        final rawExpiry = pData['expiresAt'];
        if (rawExpiry != null) {
          DateTime? expDate;
          if (rawExpiry is Timestamp) {
            expDate = rawExpiry.toDate();
          } else if (rawExpiry is String) {
            expDate = DateTime.tryParse(rawExpiry);
          } else if (rawExpiry is DateTime) {
            expDate = rawExpiry;
          }
          if (expDate != null && expDate.isBefore(DateTime.now())) {
            throw Exception('Bu promosyon kodunun süresi dolmuş.');
          }
        }

        final usedBy = List<String>.from(pData['usedBy'] ?? pData['usedByUsers'] ?? []);
        final maxUses = (pData['maxUses'] as num?)?.toInt() ?? 100;
        final usedCount = (pData['usedCount'] as num?)?.toInt() ?? usedBy.length;

        if (usedBy.contains(uid)) {
          throw Exception('Bu promosyon kodunu zaten kullandınız.');
        }
        if (usedCount >= maxUses) {
          throw Exception('Bu promosyon kodunun kullanım limiti dolmuş.');
        }

        addedCredits = ((pData['creditAmount'] ?? pData['discountValue']) as num?)?.toInt() ?? 0;
        if (addedCredits <= 0) {
          throw Exception('Promosyon kodu ödülü tanımlanmamış.');
        }

        final currentCredits = (userSnap.data()?['credits'] as num?)?.toInt() ?? 0;
        newBalance = currentCredits + addedCredits;

        tx.update(promoRef, {
          'usedCount': usedCount + 1,
          'usedBy': FieldValue.arrayUnion([uid]),
        });
        tx.update(userRef, {
          'credits': newBalance,
        });
      });

      await _logTransaction(addedCredits, 'Promosyon Kodu: $cleanCode', 'promo_code');
      return {
        'found': true,
        'success': true,
        'amount': addedCredits,
        'newBalance': newBalance,
        'message': 'Tebrikler! +$addedCredits Kredi hesabınıza tanımlandı.',
      };
    } on FirebaseException catch (e) {
      LogService.w('Firestore promo fallback FirebaseException (${e.code}): ${e.message}');
      if (e.code == 'permission-denied') {
        return {
          'found': true,
          'success': false,
          'message': 'Promosyon kodu şu an doğrulanamadı. Lütfen uygulamayı güncelleyip tekrar deneyin.',
        };
      }
      return {
        'found': true,
        'success': false,
        'message': 'Bağlantı hatası oluştu. Lütfen tekrar deneyin.',
      };
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      LogService.w('Firestore promo fallback error: $msg');
      return {'found': true, 'success': false, 'message': msg};
    }
  }

  String _mapReasonToServerAction(String reason) {
    final lower = reason.toLowerCase();
    if (reason == 'super_like' || lower.contains('süper') || lower.contains('super')) {
      return 'super_like';
    }
    if (reason == 'boost' || lower.contains('boost') || lower.contains('öne çık')) {
      return 'boost';
    }
    if (reason == 'see_who_liked' || lower.contains('beğenen')) {
      return 'see_who_liked';
    }
    if (reason == 'undo_swipe' || reason == 'undo' || lower.contains('geri al') || lower.contains('rewind')) {
      return 'undo';
    }
    if (reason == 'extra_swipes' || lower.contains('kaydırma')) {
      return 'extra_swipes';
    }
    return reason;
  }

  int _costForAction(String action, int fallbackAmount) {
    switch (action) {
      case 'super_like':
        return costSuperLike;
      case 'boost':
        return costBoost;
      case 'see_who_liked':
        return costSeeWhoLikedYou;
      case 'undo':
        return costUndoSwipe;
      case 'extra_swipes':
        return costExtraSwipes10;
      default:
        return fallbackAmount;
    }
  }

  /// Kredi harca - Cloud Function öncelikli, Spark planında atomik Firestore transaction fallback
  Future<bool> spendCredits(int amount, String reason) async {
    if (_uid == null || amount <= 0) return false;
    final action = _mapReasonToServerAction(reason);
    final cost = _costForAction(action, amount);

    try {
      final callable = _functions.httpsCallable('spendCreditsAction');
      final result = await callable.call<Map<String, dynamic>>({'action': action});
      final data = Map<String, dynamic>.from(result.data);
      final success = data['success'] == true;
      if (success) {
        LogService.i("Credits spent via Cloud Function: -$cost ($action)");
      }
      return success;
    } catch (e) {
      if (!_isFunctionUnavailable(e)) {
        LogService.w("Credit spend rejected: $e");
        return false;
      }
      return await _spendCreditsFirestore(cost, action);
    }
  }

  Future<bool> _spendCreditsFirestore(int cost, String action) async {
    final uid = _uid;
    if (uid == null) return false;
    try {
      final userRef = _firestore.collection('users').doc(uid);
      final ok = await _firestore.runTransaction<bool>((tx) async {
        final snap = await tx.get(userRef);
        if (!snap.exists) return false;
        final current = (snap.data()?['credits'] as num?)?.toInt() ?? 0;
        if (current < cost) return false;

        final updates = <String, dynamic>{
          'credits': current - cost,
        };
        if (action == 'boost') {
          updates['boostUntil'] = Timestamp.fromDate(
            DateTime.now().add(const Duration(minutes: 30)),
          );
        } else if (action == 'see_who_liked') {
          updates['likesUnlockUntil'] = Timestamp.fromDate(
            DateTime.now().add(const Duration(hours: 24)),
          );
        }
        tx.update(userRef, updates);
        return true;
      });
      if (ok) {
        await _logTransaction(-cost, 'Kredi harcama: $action', 'spend_$action');
        LogService.i("Credits spent via Firestore transaction: -$cost ($action)");
      }
      return ok;
    } catch (e) {
      LogService.e("Firestore spendCredits fallback error", e);
      return false;
    }
  }

  // ══════════════════════════════════════════
  //  REKLAM İZLEME (Watch & Earn)
  // ══════════════════════════════════════════

  /// Bugün kaç reklam izlenmiş (UTC ödül dokümanından)
  Future<int> getTodayAdWatchCount() async {
    if (_uid == null) return 0;
    try {
      final todayUtc = _todayUtcKey();
      final doc = await _firestore
          .collection('users').doc(_uid)
          .collection('stats').doc('rewards_$todayUtc')
          .get();

      if (!doc.exists) return 0;
      return (doc.data()?['adCreditCount'] as num?)?.toInt() ?? 0;
    } catch (e) {
      LogService.e("Get ad watch count error", e);
      return 0;
    }
  }

  /// Reklam izleme sonrası kredi ver - Cloud Function öncelikli, atomik Firestore fallback
  Future<bool> rewardForAdWatch() async {
    if (_uid == null) return false;
    try {
      final callable = _functions.httpsCallable('grantAdReward');
      final result = await callable.call<Map<String, dynamic>>({'rewardType': 'ad_credit'});
      final data = Map<String, dynamic>.from(result.data);
      final success = data['success'] == true;
      if (success) {
        LogService.i("Credits added via Cloud Function: +${data['creditsAdded'] ?? rewardWatchAd} (ad_credit)");
      }
      return success;
    } catch (e) {
      if (!_isFunctionUnavailable(e)) {
        LogService.w("Reward for ad watch rejected: $e");
        return false;
      }
      return await _rewardForAdWatchFirestore();
    }
  }

  Future<bool> _rewardForAdWatchFirestore() async {
    final uid = _uid;
    if (uid == null) return false;
    try {
      final todayUtc = _todayUtcKey();
      final userRef = _firestore.collection('users').doc(uid);
      final statsRef = userRef.collection('stats').doc('rewards_$todayUtc');

      final ok = await _firestore.runTransaction<bool>((tx) async {
        final userSnap = await tx.get(userRef);
        final statsSnap = await tx.get(statsRef);
        if (!userSnap.exists) return false;

        final stats = statsSnap.exists ? (statsSnap.data() ?? {}) : <String, dynamic>{};
        final count = (stats['adCreditCount'] as num?)?.toInt() ?? 0;
        if (count >= maxDailyAdWatches) return false;

        final currentCredits = (userSnap.data()?['credits'] as num?)?.toInt() ?? 0;
        tx.update(userRef, {'credits': currentCredits + rewardWatchAd});
        tx.set(statsRef, {
          'adCreditCount': count + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return true;
      });

      if (ok) {
        await _logTransaction(rewardWatchAd, 'Ödüllü reklam izleme kredisi', 'ad_credit');
        LogService.i("Credits added via Firestore transaction: +$rewardWatchAd (ad_credit)");
      }
      return ok;
    } catch (e) {
      LogService.e("Firestore rewardForAdWatch fallback error", e);
      return false;
    }
  }

  // ══════════════════════════════════════════
  //  GÜNLÜK GİRİŞ ÖDÜLÜ
  // ══════════════════════════════════════════

  /// Günlük giriş ödülünü kontrol et ve ver - Cloud Function öncelikli, atomik Firestore fallback
  Future<bool> claimDailyLoginReward() async {
    if (_uid == null) return false;
    try {
      final callable = _functions.httpsCallable('grantAdReward');
      final result = await callable.call<Map<String, dynamic>>({'rewardType': 'daily_streak'});
      final data = Map<String, dynamic>.from(result.data);
      final success = data['success'] == true;
      if (success) {
        await _updateDailyLoginStats();
        LogService.i("Daily login reward claimed via Cloud Function: +${data['creditsAdded'] ?? rewardDailyLogin}");
      }
      return success;
    } catch (e) {
      if (!_isFunctionUnavailable(e)) {
        LogService.w("Daily login reward rejected: $e");
        return false;
      }
      return await _claimDailyLoginRewardFirestore();
    }
  }

  Future<bool> _claimDailyLoginRewardFirestore() async {
    final uid = _uid;
    if (uid == null) return false;
    try {
      final todayUtc = _todayUtcKey();
      final userRef = _firestore.collection('users').doc(uid);
      final statsRef = userRef.collection('stats').doc('rewards_$todayUtc');
      final dailyRef = userRef.collection('stats').doc('daily_login');

      final ok = await _firestore.runTransaction<bool>((tx) async {
        final userSnap = await tx.get(userRef);
        final statsSnap = await tx.get(statsRef);
        final dailySnap = await tx.get(dailyRef);
        if (!userSnap.exists) return false;

        final stats = statsSnap.exists ? (statsSnap.data() ?? {}) : <String, dynamic>{};
        if (stats['streakClaimed'] == true) return false;

        final daily = dailySnap.exists ? (dailySnap.data() ?? {}) : <String, dynamic>{};
        final lastClaimDate = daily['lastClaimDate'] as String?;
        int streak = 1;
        final totalLogins = ((daily['totalLogins'] as num?)?.toInt() ?? 0) + 1;
        if (lastClaimDate != null) {
          final lastDt = DateTime.tryParse(lastClaimDate);
          final todayDt = DateTime.tryParse(todayUtc);
          if (lastDt != null && todayDt != null) {
            final diff = todayDt.difference(lastDt).inDays;
            if (diff == 1) {
              streak = ((daily['streak'] as num?)?.toInt() ?? 0) + 1;
            } else if (diff == 0) {
              return false;
            }
          }
        }

        final currentCredits = (userSnap.data()?['credits'] as num?)?.toInt() ?? 0;
        tx.update(userRef, {'credits': currentCredits + rewardDailyLogin});
        tx.set(statsRef, {
          'streakClaimed': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        tx.set(dailyRef, {
          'lastClaimDate': todayUtc,
          'streak': streak,
          'totalLogins': totalLogins,
        });
        return true;
      });

      if (ok) {
        await _logTransaction(rewardDailyLogin, 'Günlük giriş bonusu', 'daily_streak');
        LogService.i("Daily login reward claimed via Firestore transaction: +$rewardDailyLogin");
      }
      return ok;
    } catch (e) {
      LogService.e("Firestore claimDailyLoginReward fallback error", e);
      return false;
    }
  }

  Future<void> _updateDailyLoginStats() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final todayUtc = _todayUtcKey();
      final dailyRef = _firestore.collection('users').doc(uid).collection('stats').doc('daily_login');
      await _firestore.runTransaction((tx) async {
        final snap = await tx.get(dailyRef);
        final daily = snap.exists ? (snap.data() ?? {}) : <String, dynamic>{};
        final lastDate = daily['lastClaimDate'] as String?;
        if (lastDate == todayUtc) return;
        int streak = 1;
        if (lastDate != null) {
          final lastDt = DateTime.tryParse(lastDate);
          final todayDt = DateTime.tryParse(todayUtc);
          if (lastDt != null && todayDt != null && todayDt.difference(lastDt).inDays == 1) {
            streak = ((daily['streak'] as num?)?.toInt() ?? 0) + 1;
          }
        }
        tx.set(dailyRef, {
          'lastClaimDate': todayUtc,
          'streak': streak,
          'totalLogins': ((daily['totalLogins'] as num?)?.toInt() ?? 0) + 1,
        });
      });
    } catch (_) {}
  }

  /// Mevcut streak bilgisini getir
  Future<Map<String, dynamic>> getStreakInfo() async {
    if (_uid == null) return {'streak': 0, 'claimed': false};
    try {
      final todayUtc = _todayUtcKey();
      final rewardDoc = await _firestore
          .collection('users').doc(_uid)
          .collection('stats').doc('rewards_$todayUtc')
          .get();

      final bool claimedToday = rewardDoc.exists && (rewardDoc.data()?['streakClaimed'] == true);

      final dailyDoc = await _firestore
          .collection('users').doc(_uid)
          .collection('stats').doc('daily_login')
          .get();

      final int streak = dailyDoc.exists
          ? ((dailyDoc.data()?['streak'] as num?)?.toInt() ?? (claimedToday ? 1 : 0))
          : (claimedToday ? 1 : 0);

      return {
        'streak': streak,
        'claimed': claimedToday,
        'totalLogins': dailyDoc.exists ? ((dailyDoc.data()?['totalLogins'] as num?)?.toInt() ?? 0) : 0,
      };
    } catch (e) {
      LogService.e("Get streak info error", e);
      return {'streak': 0, 'claimed': false};
    }
  }

  // ══════════════════════════════════════════
  //  İŞLEM GEÇMİŞİ
  // ══════════════════════════════════════════

  /// İşlem geçmişini getir
  Future<List<Map<String, dynamic>>> getTransactionHistory({int limit = 30}) async {
    if (_uid == null) return [];
    try {
      final snap = await _firestore
          .collection('users').doc(_uid)
          .collection('credit_transactions')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snap.docs.map((doc) => {
        ...doc.data(),
        'id': doc.id,
      }).toList();
    } catch (e) {
      LogService.e("Get transaction history error", e);
      return [];
    }
  }

  /// Spark planında davet eden kullanıcının bekleyen (+15) davet ödüllerini atomik olarak talep eder.
  Future<int> claimPendingReferralRewards() async {
    final uid = _uid;
    if (uid == null) return 0;

    int totalClaimed = 0;
    try {
      final pendingSnap = await _firestore
          .collection('referrals')
          .where('referrerUid', isEqualTo: uid)
          .where('referrerClaimed', isEqualTo: false)
          .limit(20)
          .get();

      if (pendingSnap.docs.isEmpty) return 0;

      for (final refDoc in pendingSnap.docs) {
        final inviteeName = (refDoc.data()['inviteeName'] ?? 'Bir arkadaşın').toString();
        final reward = (refDoc.data()['referrerReward'] as num?)?.toInt() ?? 15;
        if (reward <= 0 || reward > 50) continue;

        final claimed = await _firestore.runTransaction<bool>((tx) async {
          final freshRef = await tx.get(refDoc.reference);
          if (!freshRef.exists) return false;
          if (freshRef.data()?['referrerClaimed'] == true) return false;

          final userRef = _firestore.collection('users').doc(uid);
          final userSnap = await tx.get(userRef);
          if (!userSnap.exists) return false;

          final currentCredits = (userSnap.data()?['credits'] as num?)?.toInt() ?? 0;
          tx.update(freshRef.reference, {
            'referrerClaimed': true,
            'claimedAt': FieldValue.serverTimestamp(),
          });
          tx.update(userRef, {
            'credits': currentCredits + reward,
          });
          return true;
        });

        if (claimed) {
          totalClaimed += reward;
          await _logTransaction(reward, 'Davet ödülü: $inviteeName katıldı', 'referral_referrer_bonus');
        }
      }
    } catch (e) {
      LogService.w("claimPendingReferralRewards warning: $e");
    }
    return totalClaimed;
  }
}
