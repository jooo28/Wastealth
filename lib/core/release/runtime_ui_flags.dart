import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Only cosmetic capabilities are remotely configurable. No permissions,
/// identity verification, transaction checks or data collection are controlled.
class RuntimeUiFlags {
  const RuntimeUiFlags({this.workspaceHaptics = true, this.notificationSwipe = true});
  final bool workspaceHaptics;
  final bool notificationSwipe;
  static const remoteEnabled = bool.fromEnvironment('WASTEALTH_REMOTE_UI_FLAGS');
  static const defaults = RuntimeUiFlags();
  static final current = ValueNotifier<RuntimeUiFlags>(defaults);
  static int _generation = 0;
  static StreamSubscription<User?>? _auth;
  static void start() {
    if (!remoteEnabled || _auth != null) return;
    _auth = FirebaseAuth.instance.authStateChanges().listen((_) {
      current.value = defaults;
      unawaited(refresh());
    });
  }
  static Future<void> stop() async {
    ++_generation;
    final subscription = _auth;
    _auth = null;
    current.value = defaults;
    await subscription?.cancel();
  }

  static RuntimeUiFlags parse(Map<String, dynamic>? data) {
    if (data == null || data.length != 3 || data['version'] != 1 ||
        data['workspaceHaptics'] is! bool || data['notificationSwipe'] is! bool) {
      return defaults;
    }
    return RuntimeUiFlags(workspaceHaptics: data['workspaceHaptics'] as bool,
        notificationSwipe: data['notificationSwipe'] as bool);
  }

  static Future<void> refresh() async {
    final generation = ++_generation;
    if (!remoteEnabled) return;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        current.value = defaults;
        return;
      }
      final snap = await FirebaseFirestore.instance.collection('runtime_ui_flags')
          .doc('current').get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 5));
      if (generation == _generation && FirebaseAuth.instance.currentUser?.uid == uid) {
        current.value = parse(snap.data());
      }
    } catch (_) {
      if (generation == _generation) current.value = defaults;
    }
  }
}
