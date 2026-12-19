import 'dart:async';
import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../utils/log_service.dart';
import '../../features/auth/services/profile_service.dart';
import '../../features/chats/screens/chat_detail_screen.dart';
import '../../features/ads/screens/watch_and_earn_screen.dart';
import '../../features/main/main_scaffold.dart';
import '../../main.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  StreamSubscription? _firestoreSubscription;
  StreamSubscription? _tokenSubscription;
  StreamSubscription? _messageSubscription;
  StreamSubscription? _messageOpenedSubscription;
  final Set<String> _notifiedIds = {};

  bool _isInitialized = false;
  bool _isMainUiReady = false;
  String? _pendingPayload;

  Future<void> initialize() async {
    if (_isInitialized) {
      await refreshAfterLogin();
      return;
    }
    _isInitialized = true;

    // 1. Android/iOS Local Notification Setup
    if (!kIsWeb) {
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@drawable/ic_stat_name');
      const InitializationSettings initializationSettings = InitializationSettings(
        android: initializationSettingsAndroid,
      );
      await _localNotifications.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          _handleNotificationClick(response.payload);
        },
      );

      // High-priority message notification channel
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'dengim_messages_channel',
        'Mesaj ve Sohbet Bildirimleri',
        description: 'Anlık mesajlaşma ve bildirim ulaşımları için yüksek öncelikli kanal',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      // Cold-start tap on a local notification
      try {
        final launchDetails = await _localNotifications.getNotificationAppLaunchDetails();
        if (launchDetails?.didNotificationLaunchApp == true) {
          final payload = launchDetails?.notificationResponse?.payload;
          if (payload != null && payload.isNotEmpty) {
            _pendingPayload = payload;
            LogService.i('Queued cold-start local notification payload');
          }
        }
      } catch (e) {
        LogService.w('getNotificationAppLaunchDetails warning: $e');
      }
    }

    // 2. Register background/cold-start FCM tap handlers unconditionally
    await _messageOpenedSubscription?.cancel();
    _messageOpenedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationClick(jsonEncode(message.data));
    });

    try {
      final initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null && initialMessage.data.isNotEmpty) {
        _pendingPayload = jsonEncode(initialMessage.data);
        LogService.i('Queued cold-start FCM notification payload');
      }
    } catch (e) {
      LogService.w('getInitialMessage warning: $e');
    }

    // 3. Request Notification Permissions
    final NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      LogService.i('User granted FCM permission');

      // 4. Foreground FCM Listener
      await _messageSubscription?.cancel();
      _messageSubscription = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        LogService.i('FCM Received: ${message.notification?.title}');

        final data = message.data;
        final chatId = data['chatId'];
        final messageId = data['messageId'];
        final dedupKey = messageId?.toString() ?? message.messageId;
        if (dedupKey != null) {
          if (_notifiedIds.contains(dedupKey)) return;
          _notifiedIds.add(dedupKey);
          if (_notifiedIds.length > 200) _notifiedIds.remove(_notifiedIds.first);
        }

        if (chatId != null && messageId != null) {
          _firestore
              .collection('conversations')
              .doc(chatId)
              .collection('messages')
              .doc(messageId)
              .update({'isDelivered': true})
              .catchError((e) {
            LogService.e("Failed to update message delivered status from FCM: $e");
          });
        }

        if (!kIsWeb) {
          _showLocalNotification(
            id: message.hashCode,
            title: message.notification?.title ?? data['senderName']?.toString() ?? "Yeni Bildirim",
            body: message.notification?.body ?? "",
            payload: jsonEncode(message.data),
          );
        }
      });

      await refreshAfterLogin();
    } else {
      LogService.w('User declined permission');
    }
  }

  /// MainScaffold mount edildikten sonra çağrılır; bekleyen cold-start bildirimini açar.
  void markMainUiReady() {
    _isMainUiReady = true;
    final pending = _pendingPayload;
    if (pending != null && pending.isNotEmpty) {
      _pendingPayload = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleNotificationClick(pending);
      });
    }
  }

  void resetUiReady() {
    _isMainUiReady = false;
  }

  /// Giriş sonrası token ve Firestore bildirim dinleyicisini yeniler (mevcut tap listener'larını bozmaz).
  Future<void> refreshAfterLogin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final String? token = await _fcm.getToken();
      if (token != null) {
        await ProfileService().updateFcmToken(token);
      }
    } catch (e) {
      LogService.w("FCM Token fetch warning: $e");
    }

    await _tokenSubscription?.cancel();
    _tokenSubscription = _fcm.onTokenRefresh.listen((token) {
      ProfileService().updateFcmToken(token);
    });

    _startFirestoreListener();
  }

  void _startFirestoreListener() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _firestoreSubscription?.cancel();
    _firestoreSubscription = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .listen(
      (snapshot) {
        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final data = change.doc.data();
            if (data != null && data['isRead'] == false && data['isNotified'] != true) {
              final dedupKey = data['messageId']?.toString() ?? change.doc.id;
              if (_notifiedIds.contains(dedupKey)) {
                change.doc.reference.update({'isNotified': true}).catchError((_) {});
                continue;
              }
              _notifiedIds.add(dedupKey);
              if (_notifiedIds.length > 200) _notifiedIds.remove(_notifiedIds.first);

              final nestedData = data['data'] is Map
                  ? Map<String, dynamic>.from(data['data'] as Map)
                  : <String, dynamic>{};

              _showLocalNotification(
                id: change.doc.id.hashCode,
                title: data['title']?.toString() ?? 'Yeni Bildirim',
                body: data['body']?.toString() ?? '',
                payload: jsonEncode({
                  ...nestedData,
                  'type': data['type'],
                  'chatId': data['chatId'] ?? nestedData['chatId'],
                  'senderId': data['senderId'] ?? nestedData['senderId'],
                  'senderName': data['senderName'] ?? nestedData['senderName'] ?? data['otherUserName'],
                  'senderAvatar': data['senderAvatar'] ?? nestedData['senderAvatar'] ?? data['otherUserAvatar'],
                  'otherUserName': data['otherUserName'] ?? data['senderName'] ?? nestedData['senderName'],
                  'otherUserAvatar': data['otherUserAvatar'] ?? data['senderAvatar'] ?? nestedData['senderAvatar'],
                }),
              );

              if (data['type'] == 'message' && data['chatId'] != null && data['messageId'] != null) {
                _firestore
                    .collection('conversations')
                    .doc(data['chatId'])
                    .collection('messages')
                    .doc(data['messageId'])
                    .update({'isDelivered': true})
                    .catchError((e) {
                  LogService.e("Failed to update message delivered status: $e");
                });
              }

              change.doc.reference.update({'isNotified': true}).catchError((_) {});
            }
          }
        }
      },
      onError: (e) {
        LogService.w("Notification Firestore listener error: $e");
      },
    );
  }

  Future<void> _showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb) return;

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'dengim_messages_channel',
      'Mesaj ve Sohbet Bildirimleri',
      channelDescription: 'Anlık mesajlaşma ve bildirim ulaşımları için yüksek öncelikli kanal',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@drawable/ic_stat_name',
      playSound: true,
      enableVibration: true,
      showWhen: true,
      visibility: NotificationVisibility.public,
      category: AndroidNotificationCategory.message,
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _localNotifications.show(
      id,
      title,
      body,
      platformChannelSpecifics,
      payload: payload,
    );
  }

  Future<void> _handleNotificationClick(String? payload) async {
    if (payload == null || payload.isEmpty) return;

    // MainScaffold henüz hazır değilse (Splash ekranı / cold start), kuyrukta tut
    if (!_isMainUiReady || navigatorKey.currentState == null) {
      _pendingPayload = payload;
      return;
    }

    try {
      final Map<String, dynamic> data = Map<String, dynamic>.from(jsonDecode(payload) as Map);
      final String? type = data['type']?.toString();
      final String? chatId = data['chatId']?.toString();
      final String senderId = (data['senderId'] ?? data['otherUserId'] ?? '').toString();
      String senderName = (data['otherUserName'] ?? data['senderName'] ?? '').toString();
      String senderAvatar = (data['otherUserAvatar'] ?? data['senderAvatar'] ?? '').toString();

      final navState = navigatorKey.currentState;
      if (navState == null) return;

      if (chatId != null && chatId.isNotEmpty) {
        if ((senderName.isEmpty || senderName == 'Kullanıcı' || senderAvatar.isEmpty) &&
            senderId.isNotEmpty) {
          try {
            final userDoc = await _firestore
                .collection('users')
                .doc(senderId)
                .get()
                .timeout(const Duration(seconds: 2));
            if (userDoc.exists && userDoc.data() != null) {
              final u = userDoc.data()!;
              final fetchedName = (u['name'] ?? u['fullName'] ?? '').toString().trim();
              if (fetchedName.isNotEmpty) senderName = fetchedName;
              final photos = u['photoUrls'];
              if (photos is List && photos.isNotEmpty && photos.first != null) {
                senderAvatar = photos.first.toString();
              } else if (u['imageUrl'] != null) {
                senderAvatar = u['imageUrl'].toString();
              }
            }
          } catch (_) {}
        }

        navState.push(
          MaterialPageRoute(
            builder: (_) => ChatDetailScreen(
              chatId: chatId,
              otherUserId: senderId,
              otherUserName: senderName.isNotEmpty ? senderName : 'Kullanıcı',
              otherUserAvatar: senderAvatar,
            ),
          ),
        );
      } else if (type == 'match' || type == 'like' || type == 'super_like') {
        final ctx = navigatorKey.currentContext;
        if (ctx != null) {
          MainScaffold.navigateToTabByName(ctx, 'likes');
        }
      } else if (type == 'referral') {
        navState.push(
          MaterialPageRoute(builder: (_) => const WatchAndEarnScreen()),
        );
      }
    } catch (e) {
      LogService.e('Navigation from notification failed', e);
    }
  }

  static Future<void> updateToken() async {
    if (FirebaseAuth.instance.currentUser != null) {
      await NotificationService().refreshAfterLogin();
    }
  }

  /// Push bildirimleri Cloud Functions Firestore Trigger (onNotificationCreated) tarafından gönderilir.
  Future<void> sendPushNotification({
    required String targetUid,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    LogService.d("Push notification handled via Firebase Cloud Functions Firestore trigger.");
  }

  void dispose() {
    _firestoreSubscription?.cancel();
    _tokenSubscription?.cancel();
    _messageSubscription?.cancel();
    _messageOpenedSubscription?.cancel();
  }
}
