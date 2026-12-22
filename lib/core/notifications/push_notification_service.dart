import '../release/online_mutation.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Client-side FCM registration and foreground display.
/// No Firebase service-account credentials belong in the Android app.
class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<String>? _tokenSubscription;
  String? _registeredUserId;
  String? _registeredToken;
  bool _started = false;
  bool _signingOut = false;
  int _tokenGeneration = 0;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'wastealth_updates',
    'Wastealth updates',
    description: 'Marketplace orders and chat messages',
    importance: Importance.high,
  );

  Future<void> start() async {
    if (_started) return;
    _started = true;
    // Web push needs a messaging service worker and VAPID key that this
    // project does not ship; do not prompt browser users for permission.
    if (kIsWeb) return;
    try {
      await _local.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);

      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      FirebaseMessaging.onMessage.listen((message) async {
        final notification = message.notification;
        if (notification == null) return;
        await _local.show(
          message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
          notification.title ?? 'Wastealth',
          notification.body ?? '',
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'wastealth_updates',
              'Wastealth updates',
              channelDescription: 'Marketplace orders and chat messages',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
        );
      });

      _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
        (user) async {
          if (user == null) {
            _signingOut = false;
            _registeredUserId = null;
            _registeredToken = null;
            return;
          }
          await _registerToken(user);
        },
      );
      _tokenSubscription = _messaging.onTokenRefresh.listen((token) async {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) await _registerToken(user, token: token);
      });
    } catch (error) {
      _started = false;
      debugPrint('FCM initialization unavailable: $error');
    }
  }

  Future<void> _registerToken(User user, {String? token}) async {
    final generation = ++_tokenGeneration;
    try {
      if (_signingOut || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      final permission = await _messaging.getNotificationSettings();
      if (permission.authorizationStatus != AuthorizationStatus.authorized &&
          permission.authorizationStatus != AuthorizationStatus.provisional) {
        return;
      }
      final value = token ?? await _messaging.getToken();
      if (value == null || value.isEmpty || _signingOut ||
          FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }
      if (_registeredUserId == user.uid && _registeredToken == value) return;
      final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
      await OnlineMutation.run(user.uid, (tx) async {
        final old = await tx.get(ref);
        if (!old.exists || _signingOut || generation != _tokenGeneration) {
          throw StateError('Token registration changed');
        }
        tx.update(ref, {
          'fcmToken': value,
          'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        });
      });
      if (_signingOut || generation != _tokenGeneration ||
          FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }
      _registeredUserId = user.uid;
      _registeredToken = value;
    } catch (error) {
      debugPrint('FCM token registration failed: $error');
    }
  }

  /// Best effort: detach the old account's device token before sign-out.
  /// Do not delete a token registered by another device in the meantime.
  Future<void> prepareSignOut() async {
    if (!_started) return;
    _signingOut = true;
    _tokenGeneration++;
    final user = FirebaseAuth.instance.currentUser;
    try {
      final token = _registeredToken ?? await _messaging.getToken().timeout(const Duration(seconds: 4));
      if (user != null && token != null) {
        final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
        await FirebaseFirestore.instance.runTransaction((tx) async {
          final snap = await tx.get(ref);
          if (snap.data()?['fcmToken'] == token) {
            tx.update(ref, {
              'fcmToken': FieldValue.delete(),
              'fcmTokenUpdatedAt': FieldValue.delete(),
            });
          }
        }).timeout(const Duration(seconds: 4));
      }
    } catch (_) {
      // Never prevent logout due to a network failure.
    }
    try {
      await _messaging.deleteToken().timeout(const Duration(seconds: 4));
    } catch (_) {
      // Push payloads contain no private message or transaction content.
    }
    _registeredUserId = null;
    _registeredToken = null;
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _tokenSubscription?.cancel();
  }
}
