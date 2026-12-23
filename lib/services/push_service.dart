import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Registers this phone for the owner's new-order notifications.
///
/// Everything here is best effort and silent: a phone that cannot get a
/// push token must still be able to order. No method throws.
class PushService {
  PushService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  bool _started = false;
  StreamSubscription<String>? _tokenRefresh;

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

      await register();
      _tokenRefresh = FirebaseMessaging.instance.onTokenRefresh.listen(
        (_) => register(),
      );
    } catch (_) {
      // No Firebase config, no Play services, offline: stay quiet.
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
  }
}
