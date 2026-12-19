import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/chat_models.dart';
import '../../auth/models/user_profile.dart'; // UserProfile için
import '../../../core/utils/log_service.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/services/block_service.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/services/notification_service.dart';

class ChatService {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  // Profile cache to avoid repetitive fetches (N+1 problem)
  static final Map<String, UserProfile> _profileCache = {};

  /// Sohbet Listesini Getir (Realtime - Optimizasyonlu)
  Stream<List<ChatConversation>> getConversations() {
    final user = currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('conversations')
        .where('userIds', arrayContains: user.uid)
        .snapshots()
        .asyncMap((snapshot) async {
          List<String> blockedUsers = [];
          try {
            final userDoc = await _firestore.collection('users').doc(user.uid).get();
            if (userDoc.exists) {
              blockedUsers = List<String>.from(userDoc.data()?['blockedUsers'] ?? []);
            }
          } catch (e) {
            LogService.e("Failed to load blockedUsers list: $e");
          }

          final chats = <ChatConversation>[];
          
          for (var doc in snapshot.docs) {
            final data = doc.data();
            final deletedFor = List<String>.from(data['deletedFor'] ?? []);
            
            // Skip if current user deleted this conversation
            if (deletedFor.contains(user.uid)) {
              continue;
            }
            
            var chat = ChatConversation.fromFirestore(doc, user.uid);
            
            // Engellenen kullanıcı ile olan sohbetleri listede gösterme
            if (chat.otherUserId.isNotEmpty && blockedUsers.contains(chat.otherUserId)) {
              continue;
            }
            
            if (chat.otherUserId.isNotEmpty) {
              if (_profileCache.containsKey(chat.otherUserId)) {
                final cachedProfile = _profileCache[chat.otherUserId]!;
                chat = chat.copyWithDetails(
                  name: chat.otherUserName.isEmpty ? cachedProfile.name : chat.otherUserName,
                  avatar: chat.otherUserAvatar.isEmpty ? cachedProfile.imageUrl : chat.otherUserAvatar,
                  isOnline: cachedProfile.isOnline,
                  tier: cachedProfile.subscriptionTier,
                  isPremium: cachedProfile.isPremium,
                );
              } else {
                _loadAndCacheProfile(chat.otherUserId, doc.id);
              }
            }
            chats.add(chat);
          }
          
          // Son mesaj zamanına göre sıralama
          chats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
          return chats;
        });
  }

  /// Profil bilgilerini asenkron olarak arka planda önbelleğe al ve eksikse konuşma belgesine yaz
  Future<void> _loadAndCacheProfile(String userId, [String? chatId]) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final data = userDoc.data();
      if (userDoc.exists && data != null) {
        final userProfile = UserProfile.fromMap(data);
        _profileCache[userId] = userProfile;

        if (chatId != null && chatId.isNotEmpty) {
          await _firestore.collection('conversations').doc(chatId).set({
            'userProfiles': {
              userId: {
                'name': userProfile.name,
                'avatar': userProfile.imageUrl,
                'subscriptionTier': userProfile.subscriptionTier,
                'isPremium': userProfile.isPremium,
              }
            }
          }, SetOptions(merge: true));
        }
      }
    } catch (e) {
      LogService.e("Failed to cache profile for $userId: $e");
    }
  }

  /// Mesajları Getir (Realtime)
  Stream<List<ChatMessage>> getMessages(String chatId) {
    final user = currentUser;
    if (user != null) {
      _markIncomingMessagesAsDelivered(chatId);
    }
    return _firestore
        .collection('conversations')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList();
    });
  }

  /// Karşı taraftan gelen mesajları iletildi olarak işaretle
  Future<void> _markIncomingMessagesAsDelivered(String chatId) async {
    final user = currentUser;
    if (user == null) return;
    try {
      final query = await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .where('senderId', isNotEqualTo: user.uid)
          .where('isDelivered', isEqualTo: false)
          .get();

      if (query.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (var doc in query.docs) {
        batch.update(doc.reference, {'isDelivered': true});
      }
      await batch.commit();
    } catch (e) {
      LogService.e("Failed to mark messages as delivered: $e");
    }
  }

  /// Mesaj Gönder
  Future<void> sendMessage(
    String chatId, 
    String content, 
    String receiverId, { 
    MessageType type = MessageType.text,
    Map<String, dynamic>? storyReply,
    bool incrementUnread = true,
  }) async {
    final user = currentUser;
    if (user == null) return;

    final timestamp = Timestamp.now();
    
    // Last Message Preview logic
    String lastMessagePreview = content;
    if (type == MessageType.image) {
      lastMessagePreview = "📷 Fotoğraf";
    } else if (type == MessageType.audio) {
      lastMessagePreview = "🎤 Ses";
    } else if (storyReply != null) {
      lastMessagePreview = "💬 Hikayeye yanıt";
    }

    // Grubun veya sohbetin bilgilerini al
    final convDoc = await _firestore.collection('conversations').doc(chatId).get();
    final convData = convDoc.data() ?? {};
    final bool isGroup = convData['isGroup'] == true || convData['type'] == 'group';
    final List<String> memberIds = List<String>.from(convData['userIds'] ?? []);

    // Alıcının activeChatId'sini kontrol et (1v1 ise)
    bool isReceiverInChat = false;
    if (!isGroup && receiverId.isNotEmpty) {
      try {
        final receiverDoc = await _firestore.collection('users').doc(receiverId).get();
        if (receiverDoc.exists) {
          final receiverActiveChatId = receiverDoc.data()?['activeChatId'];
          isReceiverInChat = receiverActiveChatId == chatId;
        }
      } catch (e) {
        LogService.e("Failed to check receiver activeChatId: $e");
      }
    }

    // Sender profile info
    String senderName = 'Kullanıcı';
    String senderAvatar = '';
    try {
      final senderDoc = await _firestore.collection('users').doc(user.uid).get();
      if (senderDoc.exists) {
        final senderData = senderDoc.data() ?? {};
        senderName = senderData['name'] ?? senderData['fullName'] ?? 'Kullanıcı';
        senderAvatar = (senderData['photoUrls'] as List?)?.firstOrNull ?? senderData['imageUrl'] ?? '';
      }
    } catch (e) {
      LogService.w("Failed to load sender info for message: $e");
    }

    // 1. Mesajı alt koleksiyona ekle
    final messageData = <String, dynamic>{
      'senderId': user.uid,
      'senderName': senderName,
      'senderAvatar': senderAvatar,
      'content': content,
      'timestamp': timestamp,
      'isRead': isReceiverInChat,
      'isDelivered': isReceiverInChat, 
      'type': type.name,
    };
    
    if (storyReply != null) {
      messageData['storyReply'] = storyReply;
    }

    final messageRef = await _firestore
        .collection('conversations')
        .doc(chatId)
        .collection('messages')
        .add(messageData);
    final messageId = messageRef.id;

    // 2. Ana sohbet belgesini güncelle (son mesaj, okunmamış sayısı vb.)
    final Map<String, dynamic> updateData = {
      'lastMessage': lastMessagePreview,
      'lastMessageTime': timestamp,
      'lastMessageSenderId': user.uid,
      'deletedFor': isGroup
          ? FieldValue.arrayRemove(memberIds)
          : FieldValue.arrayRemove([user.uid, receiverId]),
    };

    if (incrementUnread) {
      if (isGroup) {
        for (var memberId in memberIds) {
          if (memberId != user.uid) {
            updateData['unreadCounts.$memberId'] = FieldValue.increment(1);
          }
        }
      } else if (receiverId.isNotEmpty && !isReceiverInChat) {
        updateData['unreadCounts.$receiverId'] = FieldValue.increment(1);
      }
    }

    await _firestore.collection('conversations').doc(chatId).update(updateData);

    // 3. Update Sender message count
    await _firestore.collection('users').doc(user.uid).update({
      'messageCount': FieldValue.increment(1),
    });

    // 4. Send Push Notification
    if (isGroup) {
      for (var memberId in memberIds) {
        if (memberId != user.uid) {
          await _sendChatNotification(memberId, lastMessagePreview, chatId, messageId);
        }
      }
    } else if (receiverId.isNotEmpty && !isReceiverInChat) {
      await _sendChatNotification(receiverId, lastMessagePreview, chatId, messageId);
    }
  }

  /// Fotoğraf Gönder
  Future<void> sendImage(String chatId, XFile imageFile, String receiverId) async {
    try {
      final imageUrl = await CloudinaryService.uploadImage(imageFile);
      if (imageUrl != null) {
        await sendMessage(chatId, imageUrl, receiverId, type: MessageType.image);
      } else {
        throw Exception("Fotoğraf yüklenemedi");
      }
    } catch (e) {
      LogService.e("Send image error", e);
      rethrow;
    }
  }

  /// Ses Mesajı Gönder
  Future<void> sendVoiceMessage(String chatId, String audioUrl, String receiverId, {int? durationSeconds}) async {
    try {
      // Ses dosyası URL'ini ve süresini gönder
      // İçerik formatı: "audioUrl|duration" şeklinde saklanır
      final content = durationSeconds != null ? '$audioUrl|$durationSeconds' : audioUrl;
      await sendMessage(chatId, content, receiverId, type: MessageType.audio);
      LogService.i("Voice message sent: $audioUrl");
    } catch (e) {
      LogService.e("Send voice message error", e);
      rethrow;
    }
  }

  /// Yeni Sohbet Başlat veya Mevcut Olanı Getir
  /// Deterministic ID kullanır: iki UID'nin alfabetik sıralı halleriyle
  /// tek bir doküman ID'si üretir. Bu sayede her startChat'te tüm
  /// sohbetleri taramak yerine .doc(id).get() ile O(1) erişim sağlanır.
  Future<String> startChat(String receiverId) async {
    final user = currentUser;
    if (user == null) throw Exception("Giriş yapılmamış");
    if (receiverId.isEmpty || receiverId == user.uid) {
      throw Exception("Geçersiz alıcı");
    }

    // Deterministic ID: küçük_uid_büyük_uid
    final ids = [user.uid, receiverId]..sort();
    final deterministicId = '${ids[0]}_${ids[1]}';

    final convRef = _firestore.collection('conversations').doc(deterministicId);
    final existing = await convRef.get();

    if (existing.exists) {
      final deletedFor = List<String>.from(existing.data()?['deletedFor'] ?? []);
      if (deletedFor.contains(user.uid)) {
        await convRef.update({
          'deletedFor': FieldValue.arrayRemove([user.uid]),
        });
      }
      return deterministicId;
    }

    final Map<String, dynamic> userProfiles = {};
    for (final uid in ids) {
      try {
        final uDoc = await _firestore.collection('users').doc(uid).get();
        if (uDoc.exists) {
          final uData = uDoc.data()!;
          final photos = uData['photoUrls'] as List?;
          userProfiles[uid] = {
            'name': (uData['name'] ?? uData['displayName'] ?? 'Kullanıcı').toString(),
            'avatar': (photos != null && photos.isNotEmpty)
                ? photos.first.toString()
                : (uData['imageUrl'] ?? '').toString(),
            'subscriptionTier': (uData['subscriptionTier'] ?? 'free').toString(),
            'isPremium': uData['isPremium'] == true,
          };
        }
      } catch (e) {
        LogService.w("startChat profile preload warning for $uid: $e");
      }
    }

    await convRef.set({
      'userIds': ids,
      'userProfiles': userProfiles,
      'lastMessage': '',
      'lastMessageTime': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      'unreadCount': {ids[0]: 0, ids[1]: 0},
      'unreadCounts': {ids[0]: 0, ids[1]: 0},
      'deletedFor': <String>[],
    }, SetOptions(merge: true));

    return deterministicId;
  }
  
  
  /// Mesajları okundu olarak işaretle
  Future<void> markAsRead(String chatId) async {
    final user = currentUser;
    if (user == null) return;

    try {
      // 1. Sohbet belgesindeki okunmamış sayısını sıfırla
      await _firestore.collection('conversations').doc(chatId).update({
        'unreadCount.${user.uid}': 0,
        'unreadCounts.${user.uid}': 0,
      });

      // 2. Karşı tarafın gönderdiği okunmamış mesajları güncelle.
      //    Sadece gerekli alanları update et; tüm belgeyi çekme.
      final unreadQuery = await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .where('isRead', isEqualTo: false)
          .get();

      if (unreadQuery.docs.isEmpty) return;

      final batch = _firestore.batch();
      bool hasUpdates = false;

      for (var doc in unreadQuery.docs) {
        final senderId = doc.data()['senderId'];
        if (senderId != user.uid) {
          batch.update(doc.reference, {
            'isRead': true,
            'isDelivered': true,
            'readAt': FieldValue.serverTimestamp(),
          });
          hasUpdates = true;
        }
      }

      if (hasUpdates) {
        await batch.commit();
      }
    } catch (e) {
      LogService.e("markAsRead error", e);
    }
  }

  /// Mesaj Sil (Soft Delete - sadece kendi tarafında)
  Future<void> deleteMessage(String chatId, String messageId) async {
    final user = currentUser;
    if (user == null) return;

    try {
      await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({
        'deletedFor': FieldValue.arrayUnion([user.uid]),
      });
      LogService.i("Message deleted for user: ${user.uid}");
    } catch (e) {
      LogService.e("Delete message error", e);
      rethrow;
    }
  }

  /// Sohbet Sil (Conversation'ı kullanıcı için gizle)
  Future<void> deleteConversation(String chatId) async {
    final user = currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('conversations').doc(chatId).update({
        'deletedFor': FieldValue.arrayUnion([user.uid]),
      });
      LogService.i("Conversation deleted for user: ${user.uid}");
    } catch (e) {
      LogService.e("Delete conversation error", e);
      rethrow;
    }
  }

  /// Kullanıcıyı Engelle (Merkezi BlockService üzerinden)
  Future<void> blockUser(String blockedUserId) async {
    await BlockService().blockUser(blockedUserId);
  }

  /// Mesaja tepki ekle/güncelle (Instagram DM like)
  Future<void> addReaction(String chatId, String messageId, String emoji) async {
    final user = currentUser;
    if (user == null) return;

    try {
      await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({
        'reactions.${user.uid}': emoji,
      });
      LogService.i("Reaction added: $emoji to message $messageId");
    } catch (e) {
      LogService.e("Add reaction error", e);
    }
  }

  /// Tepkiyi kaldır
  Future<void> removeReaction(String chatId, String messageId) async {
    final user = currentUser;
    if (user == null) return;

    try {
      await _firestore
          .collection('conversations')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({
        'reactions.${user.uid}': FieldValue.delete(),
      });
      LogService.i("Reaction removed from message $messageId");
    } catch (e) {
      LogService.e("Remove reaction error", e);
    }
  }

  /// Yanıtlı mesaj gönder
  Future<void> sendReplyMessage(
    String chatId,
    String content,
    String receiverId,
    String replyToId,
    String replyToContent,
  ) async {
    final user = currentUser;
    if (user == null) return;

    final timestamp = FieldValue.serverTimestamp();
    String senderName = 'Kullanıcı';
    String senderAvatar = '';
    bool isReceiverInChat = false;

    try {
      final senderDoc = await _firestore.collection('users').doc(user.uid).get();
      if (senderDoc.exists) {
        final sData = senderDoc.data()!;
        senderName = (sData['name'] ?? 'Kullanıcı').toString();
        final photos = sData['photoUrls'] as List?;
        senderAvatar = (photos != null && photos.isNotEmpty)
            ? photos.first.toString()
            : (sData['imageUrl'] ?? '').toString();
      }
      if (receiverId.isNotEmpty) {
        final receiverDoc = await _firestore.collection('users').doc(receiverId).get();
        if (receiverDoc.exists) {
          isReceiverInChat = receiverDoc.data()?['activeChatId'] == chatId;
        }
      }
    } catch (_) {}

    final messageData = {
      'senderId': user.uid,
      'senderName': senderName,
      'senderAvatar': senderAvatar,
      'content': content,
      'timestamp': timestamp,
      'isRead': false,
      'isDelivered': isReceiverInChat,
      'type': 'text',
      'replyToId': replyToId,
      'replyToContent': replyToContent.length > 50
          ? '${replyToContent.substring(0, 50)}...'
          : replyToContent,
    };

    final messageRef = await _firestore
        .collection('conversations')
        .doc(chatId)
        .collection('messages')
        .add(messageData);

    final updates = <String, dynamic>{
      'lastMessage': content,
      'lastMessageTime': timestamp,
      'lastMessageSenderId': user.uid,
      'deletedFor': FieldValue.arrayRemove([user.uid, receiverId]),
    };
    if (!isReceiverInChat && receiverId.isNotEmpty) {
      updates['unreadCounts.$receiverId'] = FieldValue.increment(1);
    }

    await _firestore.collection('conversations').doc(chatId).update(updates);

    if (!isReceiverInChat && receiverId.isNotEmpty) {
      await _sendChatNotification(receiverId, content, chatId, messageRef.id);
    }
    LogService.i("Reply message sent successfully");
  }

  /// Typing indicator güncelle
  Future<void> setTyping(String chatId, bool isTyping) async {
    final user = currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('conversations').doc(chatId).update({
        'typing.${user.uid}': isTyping,
      });
    } catch (e) {
      // Hata olursa sessizce geç
    }
  }

  /// Mesaj bildirimlerini yollayan yardımcı fonksiyon
  Future<void> _sendChatNotification(String targetUid, String bodyPreview, String chatId, String messageId) async {
    final user = currentUser;
    if (user == null || targetUid.isEmpty) return;

    try {
      // 1. Alıcının activeChatId'sini kontrol et. Eğer alıcı o sohbet ekranındaysa push/bildirim ATMİYORUZ.
      final receiverDoc = await _firestore.collection('users').doc(targetUid).get();
      final activeChatId = receiverDoc.data()?['activeChatId'] as String?;
      
      if (activeChatId == chatId) {
        // Alıcı sohbette olduğu için mesaj anında iletildi ve okundu oldu, push göndermeye gerek yok.
        return;
      }

      // Gönderen bilgisini bildirim belgesine ekle (lokal bildirim tıklamasında sohbet başlığı dolu gelsin)
      String senderName = 'Kullanıcı';
      String senderAvatar = '';
      try {
        final senderDoc = await _firestore.collection('users').doc(user.uid).get();
        if (senderDoc.exists && senderDoc.data() != null) {
          final sData = senderDoc.data()!;
          senderName = (sData['name'] ?? sData['fullName'] ?? 'Kullanıcı').toString();
          final photos = sData['photoUrls'];
          if (photos is List && photos.isNotEmpty && photos.first != null) {
            senderAvatar = photos.first.toString();
          } else if (sData['imageUrl'] != null) {
            senderAvatar = sData['imageUrl'].toString();
          }
        }
      } catch (_) {}

      await _firestore.collection('users').doc(targetUid).collection('notifications').add({
        'type': 'message',
        'title': senderName,
        'body': bodyPreview,
        'senderId': user.uid,
        'senderName': senderName,
        'senderAvatar': senderAvatar,
        'otherUserName': senderName,
        'otherUserAvatar': senderAvatar,
        'chatId': chatId,
        'messageId': messageId,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
        'isNotified': false,
      });

      // REAL PUSH NOTIFICATION VIA NEXT.JS
      await NotificationService().sendPushNotification(
        targetUid: targetUid,
        title: senderName,
        body: bodyPreview,
        data: {
          'type': 'chat',
          'chatId': chatId,
          'messageId': messageId,
          'senderId': user.uid,
          'clickAction': 'FLUTTER_NOTIFICATION_CLICK'
        }
      );

    } catch (e) {
      LogService.e("Chat notification delivery failed", e);
    }
  }

  /// Yeni Grup Sohbeti Oluştur
  Future<String> createGroupConversation({
    required String groupName,
    required List<String> memberIds,
    String? groupAvatar,
  }) async {
    final user = currentUser;
    if (user == null) throw Exception("Oturum açık değil");

    final docRef = _firestore.collection('conversations').doc();
    final now = DateTime.now();

    final Map<String, dynamic> userProfiles = {};
    for (String uid in memberIds) {
      try {
        final uDoc = await _firestore.collection('users').doc(uid).get();
        if (uDoc.exists) {
          final uData = uDoc.data()!;
          userProfiles[uid] = {
            'name': uData['name'] ?? uData['fullName'] ?? 'Üye',
            'avatar': (uData['photoUrls'] as List?)?.firstOrNull ?? uData['imageUrl'] ?? '',
          };
        }
      } catch (e) {
        LogService.e("Failed to load user profile for group creation: $e");
      }
    }

    await docRef.set({
      'isGroup': true,
      'groupName': groupName,
      'groupAvatar': groupAvatar ?? 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?w=400',
      'adminId': user.uid,
      'userIds': memberIds,
      'userProfiles': userProfiles,
      'lastMessage': '$groupName grubu oluşturuldu.',
      'lastMessageTime': Timestamp.fromDate(now),
      'lastSenderId': user.uid,
      'unreadCount': { for (var id in memberIds) id : 0 },
      'unreadCounts': { for (var id in memberIds) id : 0 },
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });

    return docRef.id;
  }

  /// Tüm sohbetleri, gelen okunmamış mesajları ve mesaj bildirimlerini güvenli şekilde okundu işaretler.
  Future<int> markAllConversationsAsRead() async {
    final user = currentUser;
    if (user == null) return 0;

    int updatedConversations = 0;
    try {
      final conversations = await _firestore
          .collection('conversations')
          .where('userIds', arrayContains: user.uid)
          .get();

      final unreadConvIds = <String>[];
      WriteBatch batch = _firestore.batch();
      int ops = 0;

      Future<void> flush() async {
        if (ops > 0) {
          await batch.commit();
          batch = _firestore.batch();
          ops = 0;
        }
      }

      for (final doc in conversations.docs) {
        final data = doc.data();
        final deletedFor = List<String>.from(data['deletedFor'] ?? []);
        if (deletedFor.contains(user.uid)) continue;

        final Map<String, dynamic> updates = {};
        bool needsUpdate = false;

        final rawCounts = data['unreadCounts'];
        if (rawCounts is Map) {
          final currentCount = (rawCounts[user.uid] as num?)?.toInt() ?? 0;
          if (currentCount > 0) {
            updates['unreadCounts.${user.uid}'] = 0;
            needsUpdate = true;
          }
        } else if (rawCounts == null) {
          updates['unreadCounts'] = {user.uid: 0};
        }

        // Legacy: yalnızca Map ise dot-notation güncelle (int ise crash etmesin)
        final rawLegacy = data['unreadCount'];
        if (rawLegacy is Map) {
          final currentLegacy = (rawLegacy[user.uid] as num?)?.toInt() ?? 0;
          if (currentLegacy > 0) {
            updates['unreadCount.${user.uid}'] = 0;
            needsUpdate = true;
          }
        }

        if (needsUpdate) {
          batch.update(doc.reference, updates);
          ops++;
          updatedConversations++;
          unreadConvIds.add(doc.id);
          if (ops >= 400) await flush();
        }
      }
      await flush();

      // Alt koleksiyonlardaki okunmamış gelen mesajları da okundu işaretle
      for (final convId in unreadConvIds) {
        try {
          final msgSnap = await _firestore
              .collection('conversations')
              .doc(convId)
              .collection('messages')
              .where('isRead', isEqualTo: false)
              .limit(100)
              .get();

          WriteBatch msgBatch = _firestore.batch();
          int msgOps = 0;
          for (final msgDoc in msgSnap.docs) {
            if (msgDoc.data()['senderId'] != user.uid) {
              msgBatch.update(msgDoc.reference, {
                'isRead': true,
                'isDelivered': true,
                'readAt': FieldValue.serverTimestamp(),
              });
              msgOps++;
            }
          }
          if (msgOps > 0) await msgBatch.commit();
        } catch (e) {
          LogService.w("markAllConversationsAsRead message update warning for $convId: $e");
        }
      }

      // İlgili mesaj bildirimlerini de okundu işaretle (Discover'daki bildirim noktası temizlensin)
      try {
        final notifSnap = await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('notifications')
            .where('isRead', isEqualTo: false)
            .get();

        WriteBatch notifBatch = _firestore.batch();
        int notifOps = 0;
        for (final doc in notifSnap.docs) {
          final type = doc.data()['type']?.toString();
          if (type == 'message' || type == 'chat') {
            notifBatch.update(doc.reference, {'isRead': true, 'read': true});
            notifOps++;
            if (notifOps >= 400) {
              await notifBatch.commit();
              notifBatch = _firestore.batch();
              notifOps = 0;
            }
          }
        }
        if (notifOps > 0) await notifBatch.commit();
      } catch (e) {
        LogService.w("markAllConversationsAsRead notifications warning: $e");
      }
    } catch (e) {
      LogService.e("markAllConversationsAsRead error", e);
    }
    return updatedConversations;
  }
}
