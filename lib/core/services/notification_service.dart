import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import '../../firebase_options.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import 'auth_service.dart';

/// Top-level background handler required by Firebase Messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {}
  debugPrint('[FCM Background] Message: ${message.messageId}');
}

class NotificationService extends GetxService {
  static const String defaultChannelId = 'flamepay_default_channel';
  static const String defaultChannelName = 'FlamePay Alerts';
  static const String defaultChannelDesc = 'Transaction, KYC, bill reminder, and security alerts';

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final RxString fcmToken = ''.obs;

  Future<NotificationService> init() async {
    try {
      await _initLocalNotifications();
      await _requestPermissions();
      await _configureMessageListeners();
      await refreshAndSyncToken();
    } catch (e) {
      debugPrint('[NotificationService] Init warning: $e');
    }
    return this;
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) {
        if (details.payload != null && details.payload!.isNotEmpty) {
          debugPrint('[Notification Tap] Payload: ${details.payload}');
        }
      },
    );

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      const channel = AndroidNotificationChannel(
        defaultChannelId,
        defaultChannelName,
        description: defaultChannelDesc,
        importance: Importance.high,
      );
      final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(channel);
    }
  }

  Future<void> _requestPermissions() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    debugPrint('[FCM Permission]: ${settings.authorizationStatus}');

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> _configureMessageListeners() async {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _showForegroundNotification(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('[FCM OpenedApp]: ${message.data}');
    });

    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('[FCM InitialMessage]: ${initialMessage.data}');
    }

    _messaging.onTokenRefresh.listen((newToken) {
      fcmToken.value = newToken;
      syncTokenToBackend(newToken);
    });
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString() ?? 'FlamePay';
    final body = notification?.body ?? message.data['body']?.toString() ?? '';
    if (body.isEmpty && title.isEmpty) return;

    const androidDetails = AndroidNotificationDetails(
      defaultChannelId,
      defaultChannelName,
      channelDescription: defaultChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_flamepay',
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      color: Color(0xFFFF6B00),
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: details,
      payload: jsonEncode(message.data),
    );
  }

  Future<String?> refreshAndSyncToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        fcmToken.value = token;
        debugPrint('[FCM Token]: $token');
        await syncTokenToBackend(token);
      }
      return token;
    } catch (e) {
      debugPrint('[FCM getToken warning]: $e');
      return null;
    }
  }

  Future<void> syncTokenToBackend([String? explicitToken]) async {
    final token = explicitToken ?? fcmToken.value;
    if (token.isEmpty) return;
    if (!Get.isRegistered<AuthService>() || !Get.find<AuthService>().isAuthenticated.value) {
      return;
    }
    try {
      await ApiClient.instance.post(
        ApiEndpoints.fcmToken,
        data: {
          'fcmToken': token,
          'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
        },
      );
    } catch (e) {
      debugPrint('[FCM sync warning]: $e');
    }
  }
}
