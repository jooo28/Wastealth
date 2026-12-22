import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A local recovery record contains an operation ID, never the message,
/// address, PIN, photo or other payload. The server remains authoritative.
abstract class PendingOperationStore {
  Future<String> reserve(String key, String proposedId);
  Future<void> confirm(String key, String id);
}

class DevicePendingOperationStore implements PendingOperationStore {
  static const channel = MethodChannel('wastealth/pending_operation_v1');
  static bool get usesNativeStorage =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Read without creating or clearing a recovery record.
  Future<String?> peek(String key) async {
    if (usesNativeStorage) {
      return channel.invokeMethod<String>('peek', {'key': key});
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs.getString(key);
  }

  @override
  Future<String> reserve(String key, String proposedId) async {
    if (usesNativeStorage) {
      final id = await channel.invokeMethod<String>('reserve', {
        'key': key, 'id': proposedId,
      });
      if (id == null) throw StateError('Recovery storage unavailable');
      return id;
    }
    // Non-Android targets retain the existing preference dependency. This
    // fallback does not promise Android's synchronous disk durability.
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final existing = prefs.getString(key);
    if (existing != null) return existing;
    if (!await prefs.setString(key, proposedId)) {
      throw StateError('Recovery storage unavailable');
    }
    return proposedId;
  }

  @override
  Future<void> confirm(String key, String id) async {
    if (usesNativeStorage) {
      if (await channel.invokeMethod<bool>('confirm', {'key': key, 'id': id}) != true) {
        throw StateError('Recovery confirmation could not be saved');
      }
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    if (prefs.getString(key) != id || !await prefs.remove(key)) {
      throw StateError('Recovery confirmation could not be saved');
    }
  }
}

/// Thrown only after the old operation is confirmed on the server and its
/// immutable identity belongs to the same account and resource. Do not
/// automatically submit the different payload: ask the user to review/retry.
class PreviousOperationCommitted implements Exception {
  const PreviousOperationCommitted();
  @override
  String toString() => 'A previous attempt was confirmed. Review it before retrying.';
}

class PendingOperation {
  static final _active = <String>{};
  static final _validId = RegExp(r'^[A-Za-z0-9]{20}$');
  // Registered inventory can contain legacy IDs accepted by the swap rules.
  // Other recovery scopes still require a Firestore-generated 20-character ID.
  static final _inventoryId = RegExp(r'^[A-Za-z0-9_-]{1,100}$');

  static bool validId(String id, {bool inventory = false}) =>
      (inventory ? _inventoryId : _validId).hasMatch(id);

  static Future<String?> peekInventory(String project, String uid,
      List<String> scope) async {
    final id = await DevicePendingOperationStore().peek(storageKey(project, uid, scope));
    if (id != null && !validId(id, inventory: true)) {
      throw StateError('Invalid recovery record');
    }
    return id;
  }

  static String storageKey(String project, String uid, List<String> scope) {
    if (project.isEmpty || uid.isEmpty || scope.isEmpty || scope.any((s) => s.isEmpty)) {
      throw ArgumentError('Invalid operation scope');
    }
    return 'wastealth.pending.v1.${base64Url.encode(utf8.encode(jsonEncode([project, uid, ...scope])))}';
  }

  /// Use the same ID across route recreation and app restart. The record is
  /// removed only after a server-confirmed transaction (or verified existing
  /// immutable document). On error, never rotate the ID or auto-replay.
  static Future<T> run<T>({required String project, required String uid,
    required List<String> scope, required String Function() newId,
    required Future<T> Function(String id) submit,
    PendingOperationStore? store, bool inventory = false}) async {
    final key = storageKey(project, uid, scope);
    if (!_active.add(key)) throw StateError('Operation already in progress');
    try {
      final storage = store ?? DevicePendingOperationStore();
      final proposed = newId();
      if (!validId(proposed, inventory: inventory)) throw StateError('Invalid operation ID');
      final id = await storage.reserve(key, proposed);
      if (!validId(id, inventory: inventory)) throw StateError('Invalid recovery record');
      late final T result;
      try {
        result = await submit(id);
      } on PreviousOperationCommitted {
        await storage.confirm(key, id);
        rethrow;
      }
      await storage.confirm(key, id);
      return result;
    } finally {
      _active.remove(key);
    }
  }

  /// Call exclusively on a server transaction read. Verify the owner and
  /// scope even when the user's current payload differs from the prior send.
  static bool matchesExisting(Map<String, dynamic> existing,
      Map<String, Object?> identity, Map<String, Object?> payload) {
    if (existing['createdAt'] == null ||
        identity.entries.any((e) => !existing.containsKey(e.key) || existing[e.key] != e.value)) {
      throw StateError('Operation identity conflict');
    }
    return payload.entries.every((e) => existing.containsKey(e.key) && existing[e.key] == e.value);
  }

  /// Prefer matchesExisting inside transactions. Report a differing previous
  /// commit AFTER the transaction finishes, rather than depending on the
  /// platform SDK to preserve a custom exception across the transaction bridge.
  static void verifyExisting(Map<String, dynamic> existing,
      Map<String, Object?> identity, Map<String, Object?> payload) {
    if (!matchesExisting(existing, identity, payload)) {
      throw const PreviousOperationCommitted();
    }
  }
}
