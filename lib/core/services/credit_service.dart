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

  /// Promosyon kodu kullan (Sunucu taraflı Cloud Function + Referans fallback)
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
        'message': 'Tebrikler! +$creditAmount Kredi hesabınıza tanımlandı. 🎉',
      };
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'not-found') {
        // Promosyon kodu değilse referans kodu olarak dene
        final refResult = await ProfileService().applyReferralCode(cleanCode);
        if (refResult['success'] == true) {
          return refResult;
        }
        if (refResult['message'] != 'Geçersiz referans kodu.') {
          return refResult;
        }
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
      LogService.e("Redeem promo code error", e);
      return {
        'success': false,
        'message': 'Promosyon kodu işlenirken bir hata oluştu.',
      };
    }
  }

  String _mapReasonToServerAction(String reason) {
    switch (reason) {
      case 'super_like':
        return 'super_like';
      case 'boost':
        return 'boost';
      case 'see_who_liked':
        return 'see_who_liked';
      case 'undo_swipe':
      case 'undo':
        return 'undo';
      case 'extra_swipes':
        return 'extra_swipes';
      default:
        return reason;
    }
  }

  /// Kredi harca - Sunucu taraflı atomic Cloud Function ile güvenli
  Future<bool> spendCredits(int amount, String reason) async {
    if (_uid == null || amount <= 0) return false;
    final action = _mapReasonToServerAction(reason);

    try {
      final callable = _functions.httpsCallable('spendCreditsAction');
      final result = await callable.call<Map<String, dynamic>>({'action': action});
      final data = Map<String, dynamic>.from(result.data);
      final success = data['success'] == true;
      if (success) {
        LogService.i("Credits spent via Cloud Function: -$amount ($action)");
      }
      return success;
    } on FirebaseFunctionsException catch (e) {
      LogService.w("Credit spend rejected (${e.code}): ${e.message}");
      return false;
    } catch (e) {
      LogService.e("Credit spend Cloud Function error", e);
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

  /// Reklam izleme sonrası kredi ver - Sunucu taraflı Cloud Function ile atomik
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
    } on FirebaseFunctionsException catch (e) {
      LogService.w("Reward for ad watch rejected (${e.code}): ${e.message}");
      return false;
    } catch (e) {
      LogService.e("Reward for ad watch error", e);
      return false;
    }
  }

  // ══════════════════════════════════════════
  //  GÜNLÜK GİRİŞ ÖDÜLÜ
  // ══════════════════════════════════════════

  /// Günlük giriş ödülünü kontrol et ve sunucu taraflı ver
  Future<bool> claimDailyLoginReward() async {
    if (_uid == null) return false;
    try {
      final callable = _functions.httpsCallable('grantAdReward');
      final result = await callable.call<Map<String, dynamic>>({'rewardType': 'daily_streak'});
      final data = Map<String, dynamic>.from(result.data);
      final success = data['success'] == true;
      if (success) {
        LogService.i("Daily login reward claimed via Cloud Function: +${data['creditsAdded'] ?? rewardDailyLogin}");
      }
      return success;
    } on FirebaseFunctionsException catch (e) {
      LogService.w("Daily login reward rejected (${e.code}): ${e.message}");
      return false;
    } catch (e) {
      LogService.e("Daily login reward error", e);
      return false;
    }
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

  Future<void> _logTransaction(int amount, String reason, String type) async {
    if (_uid == null) return;
    try {
      await _firestore
          .collection('users').doc(_uid)
          .collection('credit_transactions')
          .add({
        'amount': amount,
        'reason': reason,
        'type': type, // 'earn' or 'spend'
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      LogService.e("Log transaction error", e);
    }
  }

  /// İşlem geçmişini getir
  Future<List<Map<String, dynamic>>> getTransactionHistory({int limit = 30}) async {
    if (_uid == null) return [];
    try {
      final snap = await _firestore
          .collection('users').doc(_uid)
          .collection('credit_transactions')
          .orderBy('timestamp', descending: true)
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
}
