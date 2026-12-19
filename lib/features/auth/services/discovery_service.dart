import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/utils/log_service.dart';
import '../models/user_profile.dart';
import '../../../core/services/notification_service.dart';

class DiscoveryService {
  static final DiscoveryService _instance = DiscoveryService._internal();
  factory DiscoveryService() => _instance;
  DiscoveryService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get _currentUser => _auth.currentUser;

  Future<List<UserProfile>> getUsersToMatch({
    int limit = 100,
    String? gender,
    int? minAge,
    int? maxAge,
    List<String>? interests,
    int? maxDistance,
    bool verifiedOnly = false,
    bool hasPhotoOnly = true,
    bool onlineOnly = false,
    String? relationshipGoal,
  }) async {
    final user = _currentUser;
    if (user == null) return [];

    try {
      // 1. Get swipe history to exclude
      final swipedIdsSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('swipes')
          .get();
      
      final Set<String> swipedIds = swipedIdsSnapshot.docs.map((doc) => doc.id).toSet();
      swipedIds.add(user.uid); 
      
      // 1.5 Engellenen kullanıcıları (karşılıklı) elenenler listesine ekle
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        final blockedUsers = List<String>.from(userDoc.data()?['blockedUsers'] ?? []);
        swipedIds.addAll(blockedUsers);
      }

      try {
        final blockedBySnap = await _firestore
            .collection('blocks')
            .where('blockedId', isEqualTo: user.uid)
            .get();
        for (var doc in blockedBySnap.docs) {
          final blockerId = doc.data()['blockerId'];
          if (blockerId != null) swipedIds.add(blockerId.toString());
        }
      } catch (e) {
        LogService.w("Failed to fetch blockedBy ids: $e");
      }

      // Get current user's location for distance filtering
      UserProfile? currentUserProfile;
      if (maxDistance != null && userDoc.exists) {
        currentUserProfile = UserProfile.fromMap(userDoc.data()!);
      }

      // 2. Fetch users with basic filters
      Query activeQuery = _firestore.collection('users');
      // Relax server-side: removed isIncognitoMode = false filter because existing 
      // users might miss this field.
      
      // Gender Filter (case/language normalized client-side so fallback & legacy docs always match)
      final normalizedGender = (gender == null || gender == 'all' || gender == 'other')
          ? null
          : (gender == 'male' || gender.toLowerCase() == 'erkek' ? 'erkek' : 'kadin');

      if (normalizedGender != null) {
        activeQuery = activeQuery.where(
          'gender',
          isEqualTo: normalizedGender == 'erkek' ? 'Erkek' : 'Kadın',
        );
      }

      // Interests Filter (Optimization: Use array-contains-any for server-side filtering)
      if (interests != null && interests.isNotEmpty) {
        // Firestore limits array-contains-any to 10 elements
        activeQuery = activeQuery.where('interests', arrayContainsAny: interests.take(10).toList());
      }
      
      QuerySnapshot snapshot;
      bool usedFallback = false;
      try {
        snapshot = await activeQuery.limit(limit * 3).get();
        if (snapshot.docs.isEmpty && normalizedGender != null) {
          // Eski profiller 'male'/'female' kaydedilmiş olabilir -> client-side filtreleme ile tara
          snapshot = await _firestore.collection('users').limit(limit * 4).get();
          usedFallback = true;
        }
      } catch (e) {
        LogService.w("Query failed, trying fallback: $e");
        snapshot = await _firestore.collection('users').limit(limit * 4).get();
        usedFallback = true;
      }

      final users = snapshot.docs
          .where((doc) => !swipedIds.contains(doc.id))
          .map((doc) {
            try {
              return UserProfile.fromMap(doc.data() as Map<String, dynamic>);
            } catch (e) {
              LogService.e("Error parsing user profile for ${doc.id}", e);
              return null;
            }
          })
          .where((profile) => profile != null)
          .cast<UserProfile>()
          .where((profile) {
            // Incognito filter (Client-side to handle missing fields)
            if (profile.isIncognitoMode) return false;

            // Freeze Account filter
            if (profile.isFrozen) return false;

            // Engellenen Kullanıcı Süzgeci (Karşılıklı Engel Kontrolü)
            if (currentUserProfile != null) {
              if (currentUserProfile.blockedUsers.contains(profile.uid)) return false;
              if (profile.blockedUsers.contains(currentUserProfile.uid)) return false;
            }

            if (profile.name.trim().isEmpty) return false;

            // Fallback durumunda gender ve interests filtrelerini client-side uygula
            if (usedFallback && normalizedGender != null) {
              final pg = profile.gender.trim().toLowerCase();
              final profileNorm = (pg == 'erkek' || pg == 'male')
                  ? 'erkek'
                  : ((pg == 'kadın' || pg == 'kadin' || pg == 'female') ? 'kadin' : '');
              if (profileNorm != normalizedGender) return false;
            }
            if (usedFallback && interests != null && interests.isNotEmpty) {
              final wanted = interests.map((e) => e.toLowerCase()).toSet();
              final hasMatch = profile.interests.any((i) => wanted.contains(i.toLowerCase()));
              if (!hasMatch) return false;
            }

            // Yaş filtresi HER ZAMAN uygulanır
            if (minAge != null && profile.age < minAge) return false;
            if (maxAge != null && profile.age > maxAge) return false;

            // Distance filter: yalnızca iki kullanıcının da geçerli GPS konumu varsa uygula
            if (maxDistance != null &&
                currentUserProfile != null &&
                currentUserProfile.latitude != null &&
                currentUserProfile.longitude != null &&
                profile.latitude != null &&
                profile.longitude != null) {
              final distanceKm = _calculateDistanceKm(
                currentUserProfile.latitude!,
                currentUserProfile.longitude!,
                profile.latitude!,
                profile.longitude!,
              );
              if (distanceKm > maxDistance) return false;
            }

            // Verified-only filter
            if (verifiedOnly && profile.isVerified != true) return false;

            // Photo filter (gerçek photoUrls kontrolü; fallback avatar URL'sini sayma)
            if (hasPhotoOnly && (profile.photoUrls == null || profile.photoUrls!.isEmpty)) {
              return false;
            }

            // Online-only filter (Hayalet Modu gizlenir)
            if (onlineOnly) {
              if (profile.isGhostMode) return false;
              final minutesSinceActive = DateTime.now().difference(profile.lastActive).inMinutes;
              if (!profile.isOnline && minutesSinceActive > 15) return false;
            }

            // Relationship goal filter (boş/null profiller de hariç tutulur)
            if (relationshipGoal != null && relationshipGoal != 'all' && relationshipGoal.isNotEmpty) {
              if (profile.relationshipGoal == null ||
                  profile.relationshipGoal!.isEmpty ||
                  profile.relationshipGoal != relationshipGoal) {
                return false;
              }
            }

            return true;
          })
          .toList();

      // SMART RANKING v2.0
      final currentProfile = currentUserProfile ?? await _getProfileSync(user.uid);
      if (currentProfile != null) {
        users.sort((a, b) {
          final scoreA = _calculateCompatibilityScore(currentProfile, a);
          final scoreB = _calculateCompatibilityScore(currentProfile, b);
          return scoreB.compareTo(scoreA); // High score first (Boosted + compatible)
        });
      }

      LogService.i("Final discovery fetch: Found ${users.length} users ranked by score (filters: gender=$gender, age=$minAge-$maxAge, dist=$maxDistance, verified=$verifiedOnly, photo=$hasPhotoOnly, online=$onlineOnly, goal=$relationshipGoal)");
      return users.take(limit).toList();
    } catch (e) {
      LogService.e("Critical failure in discovery query", e);
      return [];
    }
  }



  /// Calculate approximate distance between two coordinates in kilometers (Haversine)
  double _calculateDistanceKm(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // km
    final dLat = (lat2 - lat1) * pi / 180.0;
    final dLon = (lon2 - lon1) * pi / 180.0;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180.0) * cos(lat2 * pi / 180.0) *
        sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }


  Future<bool> swipeUser(String targetUserId, {String swipeType = 'like'}) async {
    final user = _currentUser;
    if (user == null) return false;

    final isLike = swipeType == 'like' || swipeType == 'super_like';

    try {
      // 1. Record Swipe in my swipes collection
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('swipes')
          .doc(targetUserId)
          .set({
        'type': swipeType,
        'targetId': targetUserId,
        'timestamp': FieldValue.serverTimestamp(),
      });

      LogService.i("Swipe recorded for $targetUserId: ${isLike ? 'like' : 'dislike'}");

      if (!isLike) return false;

      // 2. Write to target user's likes subcollection so they see me in "Liked Me" list
      await _firestore
          .collection('users')
          .doc(targetUserId)
          .collection('likes')
          .doc(user.uid)
          .set({
        'fromUserId': user.uid,
        'timestamp': FieldValue.serverTimestamp(),
        'type': swipeType,
        'matched': false,
        'viewed': false,
      }, SetOptions(merge: true));

      // 3. Check for Mutual Match (Read target user's swipe on me)
      final targetSwipeDoc = await _firestore
          .collection('users')
          .doc(targetUserId)
          .collection('swipes')
          .doc(user.uid)
          .get();

      bool isMatch = targetSwipeDoc.exists &&
          (targetSwipeDoc.data()?['type'] == 'like' || targetSwipeDoc.data()?['type'] == 'super_like');

      // Fetch sender profile info once for match / super_like notification
      String myName = 'Biri';
      String myAvatar = '';
      try {
        final myDoc = await _firestore.collection('users').doc(user.uid).get();
        if (myDoc.exists && myDoc.data() != null) {
          final mData = myDoc.data()!;
          myName = (mData['name'] ?? mData['fullName'] ?? 'Biri').toString();
          final photos = mData['photoUrls'];
          if (photos is List && photos.isNotEmpty && photos.first != null) {
            myAvatar = photos.first.toString();
          } else if (mData['imageUrl'] != null) {
            myAvatar = mData['imageUrl'].toString();
          }
        }
      } catch (_) {}

      if (isMatch) {
        LogService.i("MUTUAL MATCH DETECTED between ${user.uid} and $targetUserId!");

        final ids = [user.uid, targetUserId]..sort();
        final matchId = "${ids[0]}_${ids[1]}";

        await _firestore.collection('matches').doc(matchId).set({
          'id': matchId,
          'userIds': ids,
          'timestamp': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('likes')
            .doc(targetUserId)
            .delete()
            .catchError((_) {});

        await _firestore
            .collection('users')
            .doc(targetUserId)
            .collection('likes')
            .doc(user.uid)
            .delete()
            .catchError((_) {});

        // Match notification (Firestore doc drives both in-app notification & FCM trigger)
        try {
          await _firestore
              .collection('users')
              .doc(targetUserId)
              .collection('notifications')
              .add({
            'type': 'match',
            'title': 'Yeni Eşleşme!',
            'body': '$myName ile eşleştin! Hemen sohbet başlat.',
            'senderId': user.uid,
            'senderName': myName,
            'senderAvatar': myAvatar,
            'isRead': false,
            'isNotified': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          LogService.e("Failed to write match notification", e);
        }

        return true;
      }

      // Süper Beğeni bildirimi (eşleşme olmasa da karşı tarafa gönderilir)
      if (swipeType == 'super_like') {
        try {
          await _firestore
              .collection('users')
              .doc(targetUserId)
              .collection('notifications')
              .add({
            'type': 'super_like',
            'title': 'Süper Beğeni Aldın',
            'body': '$myName seni Süper Beğendi! Beğeniler sekmesinden göz at.',
            'senderId': user.uid,
            'senderName': myName,
            'senderAvatar': myAvatar,
            'isRead': false,
            'isNotified': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          LogService.e("Failed to write super_like notification", e);
        }
      }

      return false;
    } catch (e) {
      LogService.e("Swipe Error", e);
      return false;
    }
  }

  Future<void> incrementSwipeCount() async {
    final user = _currentUser;
    if (user == null) return;

    final now = DateTime.now();
    final dateKey = "${now.year}-${now.month}-${now.day}";

    final statsRef = _firestore.collection('users').doc(user.uid).collection('stats').doc('swipes');
    
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(statsRef);
      if (!snapshot.exists) {
        transaction.set(statsRef, {
          'lastSwipeDate': dateKey,
          'count': 1,
        });
      } else {
        final data = snapshot.data()!;
        if (data['lastSwipeDate'] == dateKey) {
          transaction.update(statsRef, {'count': FieldValue.increment(1)});
        } else {
          transaction.update(statsRef, {
            'lastSwipeDate': dateKey,
            'count': 1,
          });
        }
      }
    });
  }

  Future<int> getDailySwipeCount() async {
    final user = _currentUser;
    if (user == null) return 0;

    final now = DateTime.now();
    final dateKey = "${now.year}-${now.month}-${now.day}";

    final snapshot = await _firestore.collection('users').doc(user.uid).collection('stats').doc('swipes').get();
    if (!snapshot.exists) return 0;

    final data = snapshot.data()!;
    if (data['lastSwipeDate'] == dateKey) {
      return data['count'] ?? 0;
    }
    return 0;
  }

  Future<void> incrementSuperLikeCount() async {
    final user = _currentUser;
    if (user == null) return;

    final now = DateTime.now();
    final dateKey = "${now.year}-${now.month}-${now.day}";

    final statsRef = _firestore.collection('users').doc(user.uid).collection('stats').doc('super_likes');
    
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(statsRef);
      if (!snapshot.exists) {
        transaction.set(statsRef, {
          'lastDate': dateKey,
          'count': 1,
        });
      } else {
        final data = snapshot.data()!;
        if (data['lastDate'] == dateKey) {
          transaction.update(statsRef, {'count': FieldValue.increment(1)});
        } else {
          transaction.update(statsRef, {
            'lastDate': dateKey,
            'count': 1,
          });
        }
      }
    });
  }

  Future<int> getDailySuperLikeCount() async {
    final user = _currentUser;
    if (user == null) return 0;

    final now = DateTime.now();
    final dateKey = "${now.year}-${now.month}-${now.day}";

    final snapshot = await _firestore.collection('users').doc(user.uid).collection('stats').doc('super_likes').get();
    if (!snapshot.exists) return 0;

    final data = snapshot.data()!;
    if (data['lastDate'] == dateKey) {
      return data['count'] ?? 0;
    }
    return 0;
  }

  Future<bool> activateBoost() async {
    final user = _currentUser;
    if (user == null) return false;

    try {
      // Boost duration: 30 minutes
      final boostUntil = DateTime.now().add(const Duration(minutes: 30));
      await _firestore.collection('users').doc(user.uid).update({
        'boostUntil': Timestamp.fromDate(boostUntil),
      });
      LogService.i("Boost activated for ${user.uid} until $boostUntil");
      return true;
    } catch (e) {
      LogService.e("activateBoost failed", e);
      return false;
    }
  }

  Future<void> sendNotification(String targetUid, {required String type, required String title, required String body}) async {
    try {
      await _firestore.collection('users').doc(targetUid).collection('notifications').add({
        'type': type,
        'title': title,
        'body': body,
        'senderId': _currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });
      
      // REAL PUSH NOTIFICATION VIA NEXT.JS
      await NotificationService().sendPushNotification(
        targetUid: targetUid,
        title: title,
        body: body,
        data: {
          'type': type,
          'senderId': _currentUser?.uid,
          'clickAction': 'FLUTTER_NOTIFICATION_CLICK'
        }
      );
    } catch (e) {
      LogService.e("Notification delivery failed", e);
    }
  }




  Future<List<UserProfile>> getMatchedUsers() async {
    final user = _currentUser;
    if (user == null) return [];

    try {
      final snapshot = await _firestore
          .collection('matches')
          .where('userIds', arrayContains: user.uid)
          .get();

      final matchesDataList = snapshot.docs.map((doc) => doc.data()).toList();
      
      // Sort by timestamp descending in memory
      matchesDataList.sort((a, b) {
        final tA = a['timestamp'] as Timestamp?;
        final tB = b['timestamp'] as Timestamp?;
        if (tA == null && tB == null) return 0;
        if (tA == null) return 1;
        if (tB == null) return -1;
        return tB.compareTo(tA);
      });

      final otherUserIds = matchesDataList.map((data) {
        List userIds = data['userIds'];
        var otherId = userIds.firstWhere((id) => id != user.uid, orElse: () => null);
        return otherId;
      }).where((id) => id != null).cast<String>().toList();

      if (otherUserIds.isEmpty) return [];

      // chunking results for 'whereIn' limitation (max 10)
      final List<UserProfile> matches = [];
      for (var i = 0; i < otherUserIds.length; i += 10) {
        final chunk = otherUserIds.skip(i).take(10).toList();
        final usersSnapshot = await _firestore
            .collection('users')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        matches.addAll(usersSnapshot.docs.map((doc) => UserProfile.fromMap(doc.data())));
      }

      return matches;
    } catch (e) {
      LogService.e("Get Matched Users Error", e);
      return [];
    }
  }

  Future<List<UserProfile>> getActiveUsers({int limit = 15}) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .orderBy('lastActive', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => UserProfile.fromMap(doc.data()))
          .toList();
    } catch (e) {
      LogService.e("Error fetching active users", e);
      return [];
    }
  }
  Stream<List<String>> getMatchedUserIdsStream() {
    final user = _currentUser;
    if (user == null) return Stream.value([]);

    return _firestore
        .collection('matches')
        .where('userIds', arrayContains: user.uid)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            List userIds = doc['userIds'];
            return userIds.firstWhere((id) => id != user.uid, orElse: () => '') as String;
          }).where((id) => id.isNotEmpty).toList();
        });
  }

  /// Beni beğenen kullanıcıları getir
  Future<List<UserProfile>> getLikedMeUsers() async {
    final user = _currentUser;
    if (user == null) return [];

    try {
      // Kendi likes koleksiyonumdan beğenenleri çek
      final likesSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('likes')
          .get();

      if (likesSnapshot.docs.isEmpty) {
        LogService.i("No likes found for current user");
        return [];
      }

      final sortedDocs = likesSnapshot.docs.toList()
        ..sort((a, b) {
          final dataA = a.data();
          final dataB = b.data();
          final typeA = dataA['type'] as String? ?? 'like';
          final typeB = dataB['type'] as String? ?? 'like';

          final isSuperA = typeA == 'super_like';
          final isSuperB = typeB == 'super_like';

          if (isSuperA && !isSuperB) return -1;
          if (!isSuperA && isSuperB) return 1;

          final tA = dataA['timestamp'] as Timestamp?;
          final tB = dataB['timestamp'] as Timestamp?;
          if (tA == null && tB == null) return 0;
          if (tA == null) return -1;
          if (tB == null) return 1;
          return tB.compareTo(tA);
        });

      // Eşleşmiş kullanıcıları filtrele ve sadece beğenen UID'leri al
      final likerUids = sortedDocs
          .where((doc) => doc.data()['matched'] != true)
          .map((doc) => (doc.data()['fromUserId'] as String?) ?? doc.id)
          .where((id) => id.isNotEmpty)
          .take(50)
          .toList();

      LogService.i("Found ${likerUids.length} active users who liked me");

      if (likerUids.isEmpty) return [];

      // Profilleri getir (10'arlık chunk'lar halinde)
      final Map<String, UserProfile> profileMap = {};
      for (var i = 0; i < likerUids.length; i += 10) {
        final chunk = likerUids.skip(i).take(10).toList();
        final usersSnapshot = await _firestore
            .collection('users')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        for (var doc in usersSnapshot.docs) {
          profileMap[doc.id] = UserProfile.fromMap(doc.data());
        }
      }

      final List<UserProfile> orderedLikers = [];
      for (final id in likerUids) {
        if (profileMap.containsKey(id)) {
          orderedLikers.add(profileMap[id]!);
        }
      }

      return orderedLikers;
    } catch (e) {
      LogService.e("Get Liked Me Users Error", e);
      return [];
    }
  }

  /// Beğeniyi kabul et (like back) - Eşleşme oluştur
  Future<bool> likeBack(String targetUserId) async {
    final user = _currentUser;
    if (user == null) return false;

    try {
      final likeDoc = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('likes')
          .doc(targetUserId)
          .get();

      bool matched = await swipeUser(targetUserId, swipeType: 'like');

      if (!matched && likeDoc.exists) {
        final ids = [user.uid, targetUserId]..sort();
        final matchId = '${ids[0]}_${ids[1]}';
        await _firestore.collection('matches').doc(matchId).set({
          'userIds': ids,
          'timestamp': FieldValue.serverTimestamp(),
          'seenBy': [user.uid],
        }, SetOptions(merge: true));
        matched = true;
      }

      // Beğeniyi kabul ettiğimiz için kendi likes koleksiyonumuzdan bu kartı siliyoruz
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('likes')
          .doc(targetUserId)
          .delete()
          .catchError((_) {});

      return matched;
    } catch (e) {
      LogService.e("Like back error", e);
      return false;
    }
  }

  /// Beğeniyi reddet
  Future<void> rejectLike(String targetUserId) async {
    final user = _currentUser;
    if (user == null) return;

    try {
      // Kendi swipes koleksiyonuma 'dislike' olarak kaydet
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('swipes')
          .doc(targetUserId)
          .set({
        'type': 'dislike',
        'targetId': targetUserId,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Likes koleksiyonundan kaldır veya işaretle
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('likes')
          .doc(targetUserId)
          .delete();

      LogService.i("Rejected like from $targetUserId");
    } catch (e) {
      LogService.e("Reject like error", e);
    }
  }

  // --- PRIVATE HELPERS ---

  Future<UserProfile?> _getProfileSync(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserProfile.fromMap(doc.data()!);
  }

  int _calculateCompatibilityScore(UserProfile current, UserProfile other) {
    int score = 0;

    // 1. Common Interests (+10 each)
    final commonInterests = current.interests.where((i) => other.interests.contains(i)).length;
    score += commonInterests * 10;

    // 2. Profile Completeness (+5 bio, +5 many photos)
    if (other.bio != null && other.bio!.isNotEmpty) score += 5;
    if ((other.photoUrls?.length ?? 0) >= 3) score += 5;

    // 3. Activity (+5 if active in last 24h)
    final hoursSinceActive = DateTime.now().difference(other.lastActive).inHours;
    if (hoursSinceActive < 24) score += 5;

    // 4. Distance Penalty (-1 per 10km, max -30)
    if (current.latitude != null && current.longitude != null && 
        other.latitude != null && other.longitude != null) {
      // Very basic distance approximation for scoring (not for precision)
      final dLat = (current.latitude! - other.latitude!).abs();
      final dLon = (current.longitude! - other.longitude!).abs();
      final approxKm = (dLat + dLon) * 111; // 1 degree ~ 111km
      score -= (approxKm / 10).clamp(0, 30).toInt();
    }

    // 5. Premium Boost (+1000 — Öne çıkan boosted profiller en üstte gösterilir)
    if (other.isBoosted) score += 1000;

    return score;
  }

  /// Profil ziyaretini kaydet
  Future<void> trackVisit(String targetUserId) async {
    final myUid = _currentUser?.uid;
    if (myUid == null || myUid == targetUserId) return;

    try {
      final visitRef = _firestore
          .collection('users')
          .doc(targetUserId)
          .collection('visitors')
          .doc(myUid);

      await visitRef.set({
        'fromUserId': myUid,
        'visitorId': myUid,
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      LogService.d("Tracked visit from $myUid to $targetUserId");
    } catch (e) {
      LogService.e("Track visit error", e);
    }
  }

  // Search cache (2 dk TTL) — bileşik index gerektirmeden hızlı hibrit arama
  List<UserProfile> _cachedSearchPool = [];
  DateTime? _searchPoolCachedAt;
  static const Duration _searchCacheTtl = Duration(minutes: 2);

  String _foldTurkish(String input) {
    return input
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ı', 'i')
        .replaceAll('Ğ', 'g')
        .replaceAll('ğ', 'g')
        .replaceAll('Ü', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('Ş', 's')
        .replaceAll('ş', 's')
        .replaceAll('Ö', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('Ç', 'c')
        .replaceAll('ç', 'c')
        .toLowerCase()
        .trim();
  }

  /// Keşfet için hibrit profil arama (bileşik index gerektirmez).
  /// - Prefix sorgusu: `searchName >= q && searchName <= q + \uf8ff` (limit 30)
  /// - 2 dk önbellekli son 120 aktif kullanıcı üzerinde Türkçe karakter duyarsız
  ///   `contains` araması (`name`, `searchName`, `job`, `city`).
  Future<List<UserProfile>> searchUsers(String rawQuery, {int limit = 25}) async {
    final user = _currentUser;
    if (user == null) return [];

    final query = _foldTurkish(rawQuery);
    if (query.length < 2) return [];

    try {
      // Karşılıklı engelleri topla
      final Set<String> excludedIds = {user.uid};
      try {
        final myDoc = await _firestore.collection('users').doc(user.uid).get();
        if (myDoc.exists) {
          excludedIds.addAll(List<String>.from(myDoc.data()?['blockedUsers'] ?? []));
        }
      } catch (e) {
        LogService.w('searchUsers: failed to load own blockedUsers: $e');
      }
      try {
        final blockedBySnap = await _firestore
            .collection('blocks')
            .where('blockedId', isEqualTo: user.uid)
            .get();
        for (final doc in blockedBySnap.docs) {
          final blockerId = doc.data()['blockerId'];
          if (blockerId != null) excludedIds.add(blockerId.toString());
        }
      } catch (e) {
        LogService.w('searchUsers: failed to load blockedBy: $e');
      }

      final Map<String, UserProfile> byId = {};
      final Set<String> prefixIds = {};

      // 1) Prefix Firestore query (single-field index)
      final rawLower = rawQuery.trim().toLowerCase();
      for (final prefix in {query, rawLower}) {
        if (prefix.isEmpty) continue;
        try {
          final prefixSnap = await _firestore
              .collection('users')
              .where('searchName', isGreaterThanOrEqualTo: prefix)
              .where('searchName', isLessThanOrEqualTo: '$prefix\uf8ff')
              .limit(30)
              .get();
          for (final doc in prefixSnap.docs) {
            final data = doc.data();
            if (data['isDeleted'] == true) continue;
            try {
              final profile = UserProfile.fromMap(data);
              byId[profile.uid] = profile;
              prefixIds.add(profile.uid);
            } catch (_) {}
          }
        } catch (e) {
          LogService.w('searchUsers prefix query failed for "$prefix": $e');
        }
      }

      // 2) Cached recent pool (120 users, 2 dk TTL) for Turkish-folded contains()
      final now = DateTime.now();
      final cacheExpired = _searchPoolCachedAt == null ||
          now.difference(_searchPoolCachedAt!) > _searchCacheTtl ||
          _cachedSearchPool.isEmpty;
      if (cacheExpired) {
        try {
          final poolSnap = await _firestore
              .collection('users')
              .orderBy('lastActive', descending: true)
              .limit(120)
              .get();
          final parsed = <UserProfile>[];
          for (final doc in poolSnap.docs) {
            final data = doc.data();
            if (data['isDeleted'] == true) continue;
            try {
              parsed.add(UserProfile.fromMap(data));
            } catch (_) {}
          }
          _cachedSearchPool = parsed;
          _searchPoolCachedAt = now;
        } catch (e) {
          LogService.w('searchUsers pool fetch failed, trying unordered fallback: $e');
          try {
            final fallbackSnap = await _firestore.collection('users').limit(120).get();
            final parsed = <UserProfile>[];
            for (final doc in fallbackSnap.docs) {
              final data = doc.data();
              if (data['isDeleted'] == true) continue;
              try {
                parsed.add(UserProfile.fromMap(data));
              } catch (_) {}
            }
            _cachedSearchPool = parsed;
            _searchPoolCachedAt = now;
          } catch (_) {}
        }
      }

      for (final profile in _cachedSearchPool) {
        if (byId.containsKey(profile.uid)) continue;
        final nameFold = _foldTurkish(profile.name);
        final jobFold = _foldTurkish(profile.job ?? '');
        final cityFold = _foldTurkish(profile.city ?? '');
        if (nameFold.contains(query) ||
            jobFold.contains(query) ||
            cityFold.contains(query)) {
          byId[profile.uid] = profile;
          if (nameFold.startsWith(query)) {
            prefixIds.add(profile.uid);
          }
        }
      }

      final filtered = byId.values.where((p) {
        if (excludedIds.contains(p.uid)) return false;
        if (p.blockedUsers.contains(user.uid)) return false;
        if (p.isFrozen || p.isIncognitoMode) return false;
        if (p.name.trim().isEmpty) return false;
        final nameFold = _foldTurkish(p.name);
        final jobFold = _foldTurkish(p.job ?? '');
        final cityFold = _foldTurkish(p.city ?? '');
        return prefixIds.contains(p.uid) ||
            nameFold.contains(query) ||
            jobFold.contains(query) ||
            cityFold.contains(query);
      }).toList();

      filtered.sort((a, b) {
        final aPrefix = prefixIds.contains(a.uid) || _foldTurkish(a.name).startsWith(query);
        final bPrefix = prefixIds.contains(b.uid) || _foldTurkish(b.name).startsWith(query);
        if (aPrefix != bPrefix) return aPrefix ? -1 : 1;
        return b.lastActive.compareTo(a.lastActive);
      });

      return filtered.take(limit).toList();
    } catch (e) {
      LogService.e('searchUsers error', e);
      return [];
    }
  }

  /// Profilimi ziyaret edenleri getir
  Future<List<UserProfile>> getProfileVisitors() async {
    final uid = _currentUser?.uid;
    if (uid == null) return [];

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('visitors')
          .get();

      if (snapshot.docs.isEmpty) return [];

      final sortedDocs = snapshot.docs.toList()
        ..sort((a, b) {
          final tA = (a.data())['timestamp'] as Timestamp?;
          final tB = (b.data())['timestamp'] as Timestamp?;
          if (tA == null && tB == null) return 0;
          if (tA == null) return -1;
          if (tB == null) return 1;
          return tB.compareTo(tA);
        });

      final visitorIds = sortedDocs
          .map((doc) => (doc.data()['fromUserId'] as String?) ?? (doc.data()['visitorId'] as String?) ?? doc.id)
          .where((id) => id.isNotEmpty)
          .take(50)
          .toList();

      if (visitorIds.isEmpty) return [];

      final Map<String, UserProfile> profileMap = {};
      for (var i = 0; i < visitorIds.length; i += 10) {
        final chunk = visitorIds.skip(i).take(10).toList();
        final usersSnapshot = await _firestore
            .collection('users')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        for (var doc in usersSnapshot.docs) {
          profileMap[doc.id] = UserProfile.fromMap(doc.data());
        }
      }

      final List<UserProfile> visitors = [];
      for (final id in visitorIds) {
        if (profileMap.containsKey(id)) {
          visitors.add(profileMap[id]!);
        }
      }

      return visitors;
    } catch (e) {
      LogService.e("Get visitors error", e);
      return [];
    }
  }
}


