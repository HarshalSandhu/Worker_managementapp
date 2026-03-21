import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  static NotificationService get instance => _instance;

  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  Future<void> initialize() async {
    if (kIsWeb) {
      await _initializeWebNotifications();
      return;
    }
    await _requestPermissions();
    await _initializeLocalNotifications();
    await _configureFCM();
    _fcmToken = await _messaging.getToken();
    debugPrint('FCM Token: $_fcmToken');
  }

  Future<void> _initializeWebNotifications() async {
    try {
      final supported = await _messaging.isSupported();
      if (!supported) {
        debugPrint('Web notifications not supported');
        return;
      }

      final settings = await _messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: true,
        sound: true,
      );

      debugPrint(
          'Web notification permission status: ${settings.authorizationStatus}');

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        _fcmToken = await _messaging.getToken(
          vapidKey:
              'BAIRsOcXiryBJ1V5_xEKBggOGcITzJVzJOp3E5eug79_6x3xKXvFfLVOyz8W4ugyS8ZjpB1U8LinDIsS6MLL530',
        );
        debugPrint('Web FCM Token: $_fcmToken');

        FirebaseMessaging.onMessage.listen(_handleWebForegroundMessage);
        FirebaseMessaging.onMessageOpenedApp
            .listen(_handleWebBackgroundMessageTap);
      }
    } catch (e) {
      debugPrint('Web notification initialization error: $e');
    }
  }

  void _handleWebForegroundMessage(RemoteMessage message) {
    debugPrint('Web foreground message received: ${message.messageId}');

    final notification = message.notification;
    if (notification != null) {
      _showWebNotification(
        title: notification.title ?? 'Notification',
        body: notification.body ?? '',
        data: message.data.map((k, v) => MapEntry(k, v.toString())),
      );
    }
  }

  void _handleWebBackgroundMessageTap(RemoteMessage message) {
    debugPrint('Web background message tapped: ${message.messageId}');
  }

  void _showWebNotification({
    required String title,
    required String body,
    Map<String, String> data = const {},
  }) {
    if (kIsWeb && _webNotificationSupported) {
      _displayNotification(title, body, data);
    }
  }

  bool _webNotificationSupported = true;

  Future<void> _displayNotification(
      String title, String body, Map<String, String> data) async {
    try {
      if (_webNotificationSupported) {
        await _requestWebNotificationPermission();
      }
    } catch (e) {
      debugPrint('Error showing web notification: $e');
    }
  }

  Future<void> _requestWebNotificationPermission() async {
    if (kIsWeb && _webNotificationSupported) {
      try {
        final permission = await FirebaseMessaging.instance.requestPermission(
          alert: true,
          announcement: false,
          badge: true,
          carPlay: false,
          criticalAlert: false,
          provisional: true,
          sound: true,
        );
        if (permission.authorizationStatus == AuthorizationStatus.denied) {
          _webNotificationSupported = false;
        }
      } catch (e) {
        _webNotificationSupported = false;
      }
    }
  }

  Future<void> _requestPermissions() async {
    if (kIsWeb) return;
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint(
          'Notification permission status: ${settings.authorizationStatus}');
    } catch (e) {
      debugPrint('Notification permission error: $e');
    }
  }

  Future<void> _initializeLocalNotifications() async {
    if (kIsWeb) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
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
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        'high_importance_channel',
        'High Importance Notifications',
        description: 'Channel for important notifications',
        importance: Importance.high,
        playSound: true,
      ),
    );
  }

  Future<void> _configureFCM() async {
    if (kIsWeb) return;
    try {
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessageTap);

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleBackgroundMessageTap(initialMessage);
      }

      _messaging.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
        debugPrint('FCM Token refreshed: $newToken');
      });
    } catch (e) {
      debugPrint('FCM configuration error: $e');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('Foreground message received: ${message.messageId}');

    final notification = message.notification;
    final android = message.notification?.android;

    if (notification != null && android != null && !kIsWeb) {
      _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel',
            'High Importance Notifications',
            channelDescription: 'Channel for important notifications',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: message.data['taskId'],
      );
    }
  }

  void _handleBackgroundMessageTap(RemoteMessage message) {
    debugPrint('Background message tapped: ${message.messageId}');
  }

  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped with payload: ${response.payload}');
  }

  Future<String?> getToken() async {
    if (kIsWeb) {
      try {
        _fcmToken = await _messaging.getToken(
          vapidKey:
              'BAIRsOcXiryBJ1V5_xEKBggOGcITzJVzJOp3E5eug79_6x3xKXvFfLVOyz8W4ugyS8ZjpB1U8LinDIsS6MLL530',
        );
      } catch (e) {
        debugPrint('Error getting web FCM token: $e');
      }
      return _fcmToken;
    }
    _fcmToken = await _messaging.getToken();
    return _fcmToken;
  }

  Future<void> subscribeToTopic(String topic) async {
    await _messaging.subscribeToTopic(topic);
    debugPrint('Subscribed to topic: $topic');
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    await _messaging.unsubscribeFromTopic(topic);
    debugPrint('Unsubscribed from topic: $topic');
  }

  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _localNotifications.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'high_importance_channel',
          'High Importance Notifications',
          channelDescription: 'Channel for important notifications',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }

  Future<void> cancelNotification(int id) async {
    await _localNotifications.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await _localNotifications.cancelAll();
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Background message: ${message.messageId}');
}
