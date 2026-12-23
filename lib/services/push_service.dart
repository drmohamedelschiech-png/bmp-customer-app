import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Android channel the owner's alerts are posted on.
const String bmpOwnerChannelId = 'bmp_owner';
const String bmpOwnerChannelName = 'تنبيهات الأونر';
const String bmpOwnerChannelDescription =
    'طلبات وروشتات جديدة في تطبيق صيدليات BMP';

const AndroidNotificationChannel _ownerChannel = AndroidNotificationChannel(
  bmpOwnerChannelId,
  bmpOwnerChannelName,
  description: bmpOwnerChannelDescription,
  importance: Importance.high,
);

const AndroidNotificationDetails _ownerDetails = AndroidNotificationDetails(
  bmpOwnerChannelId,
  bmpOwnerChannelName,
  channelDescription: bmpOwnerChannelDescription,
  importance: Importance.high,
  priority: Priority.high,
  icon: '@mipmap/ic_launcher',
);

const NotificationDetails _ownerNotification =
    NotificationDetails(android: _ownerDetails);

final FlutterLocalNotificationsPlugin _local =
    FlutterLocalNotificationsPlugin();

int _nextNotificationId = 0;

/// Shows the owner alert for one push message.
///
/// Used for foreground messages and for background ones, so the same alert
/// appears whether the app is open, in the background or closed.
Future<void> bmpShowOwnerNotification(RemoteMessage message) async {
  final title = message.notification?.title ??
      '${message.data['title'] ?? 'تنبيه جديد من BMP'}';
  final body = message.notification?.body ??
      '${message.data['body'] ?? 'افتح التطبيق للمتابعة.'}';
  _nextNotificationId = (_nextNotificationId + 1) % 100000;
  try {
    await _local.show(
      _nextNotificationId,
      title,
      body,
      _ownerNotification,
      payload: 'owner',
    );
  } catch (_) {
    // A phone that refuses the notification must still be able to order.
  }
}

/// Runs when a push arrives while the app is in the background or closed.
@pragma('vm:entry-point')
Future<void> bmpBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _local.initialize(settings);
    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_ownerChannel);
    await bmpShowOwnerNotification(message);
  } catch (_) {
    // Never throw from a background isolate.
  }
}

/// Registers this phone for the owner's new-order notifications.
///
/// Everything here is best effort and silent: a phone that cannot get a
/// push token must still be able to order. No method throws.
class PushService {
  PushService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Called when the owner taps a BMP alert, so the app can open his tab.
  static void Function()? onOpenOwner;

  bool _started = false;
  StreamSubscription<String>? _tokenRefresh;
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    try {
      await Firebase.initializeApp();

      try {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      } catch (_) {
        // Older Android versions do not ask; nothing to do.
      }

      await _initLocalNotifications();

      _foreground = FirebaseMessaging.onMessage.listen(
        (message) => bmpShowOwnerNotification(message),
      );
      _opened = FirebaseMessaging.onMessageOpenedApp.listen(
        (_) => onOpenOwner?.call(),
      );

      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) {
        onOpenOwner?.call();
      }

      await register();
      _tokenRefresh = FirebaseMessaging.instance.onTokenRefresh.listen(
        (_) => register(),
      );
    } catch (_) {
      // No Firebase config, no Play services, offline: stay quiet.
    }
  }

  Future<void> _initLocalNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _local.initialize(
      settings,
      onDidReceiveNotificationResponse: (_) => onOpenOwner?.call(),
    );
    final androidPlugin = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_ownerChannel);
    try {
      await androidPlugin?.requestNotificationsPermission();
    } catch (_) {
      // Android below 13 does not ask.
    }
  }

  /// Called again whenever the signed-in customer changes.
  Future<void> register() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;

      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;

      await _client.rpc(
        'register_device_token',
        params: {
          'p_token': token,
          'p_platform': 'android',
        },
      );
    } catch (_) {
      // The database decides whether this device belongs to the owner.
    }
  }

  void dispose() {
    _tokenRefresh?.cancel();
    _tokenRefresh = null;
    _foreground?.cancel();
    _foreground = null;
    _opened?.cancel();
    _opened = null;
  }
}
