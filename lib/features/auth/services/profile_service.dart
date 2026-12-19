import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../models/user_profile.dart';
import '../../../core/utils/log_service.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/services/credit_service.dart';

class ProfileService {
  static final ProfileService _instance = ProfileService._internal();
  factory ProfileService() => _instance;
  ProfileService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(region: 'europe-west1');

  User? get _currentUser => _auth.currentUser;

  Future<Map<String, dynamic>?> createProfile({
    required String name,
    DateTime? birthDate,
    required String gender,
    required String country,
    required List<String> interests,
    String? relationshipGoal,
    List<String>? photoUrls,
    String? bio,
    String? job,
    String? education,
    String? referredByCode,
  }) async {
    final user = _currentUser;
    if (user == null) throw Exception("Kullanıcı bulunamadı");

    int initialAge = 18;
    if (birthDate != null) {
      final now = DateTime.now();
      initialAge = now.year - birthDate.year;
      if (now.month < birthDate.month || (now.month == birthDate.month && now.day < birthDate.day)) {
        initialAge--;
      }
    }

    final myReferralCode = UserProfile.generateReferralCode(user.uid);
    final int initialAgeClamped = initialAge < 18 ? 18 : initialAge;

    final userProfile = {
      'uid': user.uid,
      'email': user.email ?? '',
      'name': name,
      'age': initialAgeClamped,
      'birthDate': birthDate != null ? Timestamp.fromDate(birthDate) : null,
      'gender': gender,
      'country': country,
      'interests': interests,
      'relationshipGoal': relationshipGoal,
      'bio': bio,
      'job': job,
      'education': education,
      'photoUrls': photoUrls,
      'isPremium': false,
      'subscriptionTier': 'free',
      'credits': 0,
      'referralCode': myReferralCode,
      'referredBy': '',
      'hasUsedReferralCode': false,
      'hasReceivedWelcomeBonus': true,
      'createdAt': FieldValue.serverTimestamp(),
      'lastActive': FieldValue.serverTimestamp(),
      'isOnline': true,
      'blockedUsers': [],
      'searchName': name.trim().toLowerCase(),
    };

    try {
      await _firestore.collection('users').doc(user.uid).set(userProfile);
      LogService.i("Profile created for: ${user.uid}");

      if (referredByCode != null && referredByCode.trim().isNotEmpty) {
        final refResult = await applyReferralCode(referredByCode.trim());
        LogService.i("Onboarding referral result: $refResult");
        return refResult;
      }
      return null;
    } catch (e) {
      LogService.e("Firestore error in createProfile", e);
      rethrow;
    }
  }

  /// Türkçe 'İ'/'ı' karakterlerini ASCII 'I' harfine çevirir ve boşluk/tireleri temizler
  static String normalizeReferralCode(String raw) {
    return raw
        .replaceAll('İ', 'I')
        .replaceAll('ı', 'I')
        .replaceAll('\u0307', '')
        .toUpperCase()
        .replaceAll(RegExp(r'[\s\-_]+'), '')
        .trim();
  }

  bool _isFunctionUnavailable(Object e) {
    if (e is FirebaseFunctionsException) {
      if (e.code == 'not-found') {
        final m = (e.message ?? '').toLowerCase();
        // İş mantığı hatası ("Geçersiz referans kodu.") ise fallback'e düşme
        if (m.contains('geçersiz') || m.contains('bulunamadı') || m.contains('not found')) {
          return false;
        }
        return true;
      }
      return e.code == 'unavailable' ||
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

  /// Referans Kodu Uygula (Cloud Function öncelikli, Spark planında atomik Firestore fallback)
  Future<Map<String, dynamic>> applyReferralCode(String code) async {
    final user = _currentUser;
    if (user == null) {
      return {'success': false, 'message': 'Oturum açmanız gerekmektedir.'};
    }
    final cleanCode = normalizeReferralCode(code);
    if (cleanCode.isEmpty) {
      return {'success': false, 'message': 'Lütfen geçerli bir referans kodu giriniz.'};
    }

    try {
      final callable = _functions.httpsCallable('applyReferralCode');
      final result = await callable.call<Map<String, dynamic>>({'code': cleanCode});
      final data = Map<String, dynamic>.from(result.data);
      final int added = (data['creditsAdded'] as num?)?.toInt() ?? 10;

      LogService.i("Referral code applied via Cloud Function: $cleanCode (+$added)");
      return {
        'success': true,
        'amount': added,
        'newBalance': (data['newBalance'] as num?)?.toInt(),
        'message': 'Tebrikler! Davet kodunu kullandınız, +$added kredi hesabınıza eklendi.',
      };
    } catch (e) {
      if (!_isFunctionUnavailable(e)) {
        final msg = e is FirebaseFunctionsException
            ? (e.message ?? 'Referans kodu uygulanamadı.')
            : 'Referans kodu uygulanamadı.';
        LogService.w("Apply referral code rejected: $msg");
        return {'success': false, 'message': msg};
      }
      return await _applyReferralCodeFirestore(cleanCode);
    }
  }

  Future<Map<String, dynamic>> _applyReferralCodeFirestore(String cleanCode) async {
    final user = _currentUser;
    if (user == null) {
      return {'success': false, 'message': 'Oturum açmanız gerekmektedir.'};
    }
    try {
      final inviterQuery = await _firestore
          .collection('users')
          .where('referralCode', isEqualTo: cleanCode)
          .limit(1)
          .get();

      if (inviterQuery.docs.isEmpty) {
        return {'success': false, 'message': 'Geçersiz referans kodu.'};
      }

      final inviterUid = inviterQuery.docs.first.id;
      if (inviterUid == user.uid) {
        return {'success': false, 'message': 'Kendi referans kodunuzu kullanamazsınız.'};
      }

      const int inviteeBonus = 10;
      const int referrerBonus = 15;
      int newBalance = 0;
      String myName = 'Bir arkadaşın';

      await _firestore.runTransaction((tx) async {
        final userRef = _firestore.collection('users').doc(user.uid);
        final snap = await tx.get(userRef);
        if (!snap.exists) throw Exception('Kullanıcı profili bulunamadı.');

        final data = snap.data()!;
        if (data['hasUsedReferralCode'] == true) {
          throw Exception('Daha önce referans kodu kullandınız.');
        }

        myName = (data['name']?.toString().trim().isNotEmpty == true)
            ? data['name'].toString().trim()
            : 'Bir arkadaşın';

        final currentCredits = (data['credits'] as num?)?.toInt() ?? 0;
        newBalance = currentCredits + inviteeBonus;
        tx.update(userRef, {
          'credits': newBalance,
          'hasUsedReferralCode': true,
          'referredBy': inviterUid,
        });

        // Spark-safe 2 yönlü ödül kaydı: davet eden kullanıcı açılışta +15 kredisini talep eder
        final referralRef = _firestore.collection('referrals').doc(user.uid);
        tx.set(referralRef, {
          'inviteeUid': user.uid,
          'inviteeName': myName,
          'referrerUid': inviterUid,
          'code': cleanCode,
          'inviteeReward': inviteeBonus,
          'referrerReward': referrerBonus,
          'referrerClaimed': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      try {
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('credit_transactions')
            .add({
          'amount': inviteeBonus,
          'type': 'referral_bonus',
          'description': 'Referans kodu kullanıldı: $cleanCode',
          'createdAt': FieldValue.serverTimestamp(),
          'timestamp': FieldValue.serverTimestamp(),
        });
      } catch (_) {}

      // Davet eden kullanıcıya bildirim gönder
      try {
        await _firestore
            .collection('users')
            .doc(inviterUid)
            .collection('notifications')
            .add({
          'type': 'referral',
          'title': 'Davet Ödülü Kazandın!',
          'body': '$myName davet kodunu kullandı. +$referrerBonus kredi hesabına tanımlanıyor.',
          'senderId': user.uid,
          'senderName': myName,
          'isRead': false,
          'isNotified': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        LogService.w("Referral notification warning: $e");
      }

      LogService.i("Referral code applied via Firestore fallback: $cleanCode (+$inviteeBonus, referrer +$referrerBonus queued)");
      return {
        'success': true,
        'amount': inviteeBonus,
        'newBalance': newBalance,
        'message': 'Tebrikler! Davet kodunu kullandınız, +$inviteeBonus kredi hesabınıza eklendi.',
      };
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      LogService.w("Firestore referral fallback error: $msg");
      return {'success': false, 'message': msg};
    }
  }

  /// Mevcut kullanıcının profilini yükler; ağ hatası ile "doküman yok" durumunu ayırır.
  Future<({UserProfile? profile, bool missing, bool networkError})> fetchCurrentProfileStatus() async {
    final targetUid = _currentUser?.uid;
    if (targetUid == null) {
      return (profile: null, missing: true, networkError: false);
    }

    try {
      final doc = await _firestore.collection('users').doc(targetUid).get();
      if (!doc.exists) {
        return (profile: null, missing: true, networkError: false);
      }
      final data = Map<String, dynamic>.from(doc.data()!);
      if (data['isDeleted'] == true || data['status'] == 'deleted') {
        return (profile: null, missing: true, networkError: false);
      }
      await _backfillOwnProfileFields(targetUid, data);
      return (profile: UserProfile.fromMap(data), missing: false, networkError: false);
    } catch (e) {
      LogService.w("Server profile fetch failed, trying cache: $e");
      try {
        final cached = await _firestore
            .collection('users')
            .doc(targetUid)
            .get(const GetOptions(source: Source.cache));
        if (cached.exists && cached.data() != null) {
          final data = Map<String, dynamic>.from(cached.data()!);
          if (data['isDeleted'] == true || data['status'] == 'deleted') {
            return (profile: null, missing: true, networkError: false);
          }
          return (profile: UserProfile.fromMap(data), missing: false, networkError: true);
        }
      } catch (_) {}
      return (profile: null, missing: false, networkError: true);
    }
  }

  Future<void> _backfillOwnProfileFields(String targetUid, Map<String, dynamic> data) async {
    if (data['searchName'] == null && data['name'] != null) {
      final sName = data['name'].toString().trim().toLowerCase();
      try {
        await _firestore.runTransaction((txn) async {
          final fresh = await txn.get(_firestore.collection('users').doc(targetUid));
          if (!fresh.exists) return;
          if (fresh.data()?['searchName'] != null) return;
          txn.update(_firestore.collection('users').doc(targetUid), {
            'searchName': sName,
          });
        });
        data['searchName'] = sName;
      } catch (e) {
        LogService.w("searchName backfill failed (non-critical): $e");
      }
    }

    if (data['referralCode'] == null || data['referralCode'].toString().trim().isEmpty) {
      final generatedCode = UserProfile.generateReferralCode(targetUid);
      try {
        await _firestore.collection('users').doc(targetUid).update({
          'referralCode': generatedCode,
        });
        data['referralCode'] = generatedCode;
      } catch (e) {
        LogService.w("referralCode backfill failed (non-critical): $e");
      }
    }
  }

  Future<UserProfile?> getUserProfile([String? uid]) async {
    final targetUid = uid ?? _currentUser?.uid;
    if (targetUid == null) return null;

    try {
      final doc = await _firestore.collection('users').doc(targetUid).get();
      if (doc.exists) {
        final data = doc.data()!;
        if (data['isDeleted'] == true || data['status'] == 'deleted') {
          LogService.w("Requested profile belongs to a deleted account: $targetUid");
          return null;
        }

        // Backfill searchName atomically (yalnızca kendi profilimiz için!)
        final currentUid = _currentUser?.uid;
        if (currentUid != null && targetUid == currentUid && data['searchName'] == null && data['name'] != null) {
          final sName = data['name'].toString().trim().toLowerCase();
          try {
            await _firestore.runTransaction((txn) async {
              final fresh = await txn.get(_firestore.collection('users').doc(targetUid));
              if (!fresh.exists) return;
              if (fresh.data()?['searchName'] != null) return; // başka client yazdı
              txn.update(_firestore.collection('users').doc(targetUid), {
                'searchName': sName,
              });
            });
            data['searchName'] = sName;
          } catch (e) {
            LogService.w("searchName backfill failed (non-critical): $e");
          }
        }

        // Eski hesaplar için boş referralCode alanını güvenli şekilde doldur
        if (currentUid != null &&
            targetUid == currentUid &&
            (data['referralCode'] == null ||
                data['referralCode'].toString().trim().isEmpty)) {
          final generatedCode = UserProfile.generateReferralCode(targetUid);
          try {
            await _firestore.collection('users').doc(targetUid).update({
              'referralCode': generatedCode,
            });
            data['referralCode'] = generatedCode;
          } catch (e) {
            LogService.w("referralCode backfill failed (non-critical): $e");
          }
        }
        return UserProfile.fromMap(data);
      }
      return null;
    } catch (e) {
      LogService.e("Error fetching profile: $targetUid", e);
      return null;
    }
  }

  /// Profil Değişikliklerini Dinle (Realtime)
  Stream<UserProfile?> getProfileStream() {
    final uid = _currentUser?.uid;
    if (uid == null) return const Stream.empty();

    return _firestore.collection('users').doc(uid).snapshots().map((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data()!;
        if (data['isDeleted'] == true || data['status'] == 'deleted') return null;
        return UserProfile.fromMap(data);
      }
      return null;
    });
  }

  Future<String> uploadProfilePhoto(XFile file, String userId) async {
    try {
      final imageUrl = await CloudinaryService.uploadImage(file);
      
      if (imageUrl != null) {
        return imageUrl;
      }
      
      throw Exception("Upload returned null");
    } catch (e) {
      LogService.e("Upload failed (XFile), reverting to placeholder. UserId: $userId", e);
      return 'https://ui-avatars.com/api/?name=$userId&background=random&color=fff&size=128&font-size=0.4';
    }
  }

  Future<String?> uploadProfileVideo(XFile file) async {
    try {
      return await CloudinaryService.uploadVideo(file);
    } catch (e) {
      LogService.e("Video upload failed", e);
      return null;
    }
  }

  Future<String> uploadProfilePhotoBytes(Uint8List bytes, String userId) async {
    try {
      final imageUrl = await CloudinaryService.uploadImageBytes(bytes);
      
      if (imageUrl != null) {
        return imageUrl;
      }
      
      throw Exception("Byte upload returned null");
    } catch (e) {
      LogService.e("Upload failed (Bytes), reverting to placeholder. UserId: $userId", e);
      return 'https://ui-avatars.com/api/?name=$userId&background=random&color=fff&size=128&font-size=0.4';
    }
  }


  Future<void> updateLocation(double latitude, double longitude) async {
    final uid = _currentUser?.uid;
    if (uid == null) return;

    String? city;
    String? district;

    try {
      final url = Uri.parse('https://nominatim.openstreetmap.org/reverse?format=json&lat=$latitude&lon=$longitude&zoom=12&addressdetails=1');
      final response = await http.get(url, headers: {'User-Agent': 'DengimApp/1.0'});
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final address = data['address'];
        if (address != null) {
          city = address['province'] ?? address['city'] ?? address['state'];
          district = address['district'] ?? address['county'] ?? address['town'] ?? address['suburb'];
          if (city != null) city = city.replaceAll(' İli', '');
        }
      }
    } catch (e) {
      LogService.e("Reverse geocoding failed", e);
    }

    try {
      final updates = <String, dynamic>{
        'latitude': latitude,
        'longitude': longitude,
        'lastActive': FieldValue.serverTimestamp(),
        'isOnline': true,
      };
      if (city != null) updates['city'] = city;
      if (district != null) updates['district'] = district;

      await _firestore.collection('users').doc(uid).update(updates);
    } catch (e) {
      LogService.e("Location update failed", e);
    }
  }

  Future<void> updateOnlineStatus(bool isOnline) async {
    final uid = _currentUser?.uid;
    if (uid == null) return;

    try {
      await _firestore.collection('users').doc(uid).update({
        'isOnline': isOnline,
        'lastActive': FieldValue.serverTimestamp(),
      });
    } catch (e) {
       // Silently fail for online status to avoid spamming
    }
  }

  Future<void> deleteAccount() async {
    final user = _currentUser;
    if (user == null) throw Exception("Kullanıcı bulunamadı");

    try {
      final uid = user.uid;
      await purgeUserFirestoreData(uid);
      await user.delete();
      LogService.i("Account deleted & hard purged: $uid");
    } catch (e) {
      LogService.e("Delete Account Error", e);
      rethrow;
    }
  }

  /// Kullanıcının tüm Firestore verilerini (mesajlar, sohbetler, kaydırmalar, beğeniler, durumlar) kalıcı olarak sil
  Future<void> purgeUserFirestoreData(String uid) async {
    try {
      // 1. Kullanıcı alt koleksiyonlarını sil
      final subcollections = ['swipes', 'stats', 'credit_transactions', 'notifications'];
      for (final sub in subcollections) {
        final subDocs = await _firestore.collection('users').doc(uid).collection(sub).get();
        for (final doc in subDocs.docs) {
          await doc.reference.delete();
        }
      }

      // 2. Ana kullanıcı dokümanını sil
      await _firestore.collection('users').doc(uid).delete();

      // 3. Katıldığı sohbet odalarını ve mesajları sil
      final chatSnap = await _firestore.collection('chats').where('participants', arrayContains: uid).get();
      for (final cDoc in chatSnap.docs) {
        final messages = await cDoc.reference.collection('messages').get();
        for (final mDoc in messages.docs) {
          await mDoc.reference.delete();
        }
        await cDoc.reference.delete();
      }

      // 4. Gönderilen ve alınan beğenileri sil
      final likesSnap1 = await _firestore.collection('likes').where('fromUserId', isEqualTo: uid).get();
      for (final doc in likesSnap1.docs) {
        await doc.reference.delete();
      }
      final likesSnap2 = await _firestore.collection('likes').where('toUserId', isEqualTo: uid).get();
      for (final doc in likesSnap2.docs) {
        await doc.reference.delete();
      }

      // 5. Eşleşmeleri sil
      final matchesSnap = await _firestore.collection('matches').where('users', arrayContains: uid).get();
      for (final doc in matchesSnap.docs) {
        await doc.reference.delete();
      }

      // 6. Silme talebini temizle
      await _firestore.collection('deletion_requests').doc(uid).delete();

      LogService.i("User Firestore data completely purged: $uid");
    } catch (e) {
      LogService.e("Failed to purge user Firestore data: $uid", e);
    }
  }

  Future<void> addCredits(int amount) async {
    await CreditService().addCredits(amount, 'system_reward');
  }

  /// Kullanıcı profilini güncelle
  Future<void> updateProfile({
    String? name,
    String? bio,
    String? job,
    String? education,
    int? age,
    String? country,
    List<String>? interests,
    String? relationshipGoal,
    List<String>? photoUrls,
    String? videoUrl,
    String? profileVoiceUrl,
    bool clearVideo = false,
    bool clearVoice = false,
    bool? isPremium,
    bool? isVerified,
    bool? isGhostMode,
    bool? isIncognitoMode,
    bool? isFrozen,
    String? subscriptionTier,
    int? credits,
    bool? hasReceivedWelcomeBonus,
    bool? notificationsEnabled,
  }) async {
    final uid = _currentUser?.uid;
    if (uid == null) return;

    final Map<String, dynamic> updates = {
      'lastActive': FieldValue.serverTimestamp(),
    };

    if (name != null) {
      updates['name'] = name;
      updates['searchName'] = name.trim().toLowerCase();
    }
    if (bio != null) updates['bio'] = bio.trim().isEmpty ? null : bio.trim();
    if (job != null) updates['job'] = job.trim().isEmpty ? null : job.trim();
    if (education != null) updates['education'] = education.trim().isEmpty ? null : education.trim();
    if (age != null) {
      final safeAge = age < 18 ? 18 : age;
      updates['age'] = safeAge;
      // Yaş güncellenince doğum tarihini de yaklaşık olarak güncelle
      final estimatedYear = DateTime.now().year - safeAge;
      updates['birthDate'] = Timestamp.fromDate(DateTime(estimatedYear, 1, 1));
    }
    if (country != null) updates['country'] = country;
    if (interests != null) updates['interests'] = interests;
    if (relationshipGoal != null) {
      updates['relationshipGoal'] = relationshipGoal.trim().isEmpty ? null : relationshipGoal.trim();
    }
    if (photoUrls != null) updates['photoUrls'] = photoUrls;
    if (clearVideo) {
      updates['videoUrl'] = null;
    } else if (videoUrl != null) {
      updates['videoUrl'] = videoUrl;
    }
    if (clearVoice) {
      updates['profileVoiceUrl'] = null;
    } else if (profileVoiceUrl != null) {
      updates['profileVoiceUrl'] = profileVoiceUrl;
    }
    if (isPremium != null) updates['isPremium'] = isPremium;
    if (isVerified != null) updates['isVerified'] = isVerified;
    if (isGhostMode != null) updates['isGhostMode'] = isGhostMode;
    if (isIncognitoMode != null) updates['isIncognitoMode'] = isIncognitoMode;
    if (isFrozen != null) updates['isFrozen'] = isFrozen;
    if (subscriptionTier != null) updates['subscriptionTier'] = subscriptionTier;
    if (credits != null) updates['credits'] = credits;
    if (hasReceivedWelcomeBonus != null) updates['hasReceivedWelcomeBonus'] = hasReceivedWelcomeBonus;
    if (notificationsEnabled != null) updates['notificationsEnabled'] = notificationsEnabled;

    try {
      await _firestore.collection('users').doc(uid).update(updates);
      LogService.i("Profile updated for: $uid");
    } catch (e) {
      LogService.e("Profile update error", e);
      rethrow;
    }
  }

  Future<void> requestVerification(XFile selfieImage) async {
    final user = _currentUser;
    if (user == null) return;

    try {
      // 1. Upload selfie to secure storage (using Cloudinary for now)
      // Note: Ideally this should go to a private bucket
      final imageUrl = await CloudinaryService.uploadImage(selfieImage);
      
      if (imageUrl == null) throw Exception("Selfie upload failed");

      // 2. Create verification request
      await _firestore.collection('verification_requests').add({
        'userId': user.uid,
        'email': user.email,
        'selfieUrl': imageUrl,
        'status': 'pending', // pending, approved, rejected
        'createdAt': FieldValue.serverTimestamp(),
      });
      
      LogService.i("Verification requested for: ${user.uid}");
    } catch (e) {
      LogService.e("Verification request failed", e);
      rethrow;
    }
  }

  Future<void> updateFcmToken(String token) async {
    final uid = _currentUser?.uid;
    if (uid == null) return;
    
    try {
      await _firestore.collection('users').doc(uid).update({
        'fcmToken': token,
        'lastActive': FieldValue.serverTimestamp(),
      });
      LogService.i("FCM Token updated");
    } catch (e) {
      LogService.e("FCM update error", e);
    }
  }
}
