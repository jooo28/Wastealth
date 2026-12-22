import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/release/pending_operation.dart';

const first = 'AAAAAAAAAAAAAAAAAAAA';
const second = 'BBBBBBBBBBBBBBBBBBBB';

class _Store implements PendingOperationStore {
  final entries = <String, String>{};
  bool failReserve = false;
  bool failConfirm = false;
  @override
  Future<String> reserve(String key, String proposedId) async {
    if (failReserve) throw StateError('Disk full');
    return entries.putIfAbsent(key, () => proposedId);
  }
  @override
  Future<void> confirm(String key, String id) async {
    if (failConfirm || entries[key] != id) throw StateError('Disk failure');
    entries.remove(key);
  }
}

Future<T> attempt<T>(PendingOperationStore store, String id,
    Future<T> Function(String) submit, {String account = 'alice',
    String project = 'demo-isolated', List<String> scope = const ['chat','thread']}) =>
    PendingOperation.run<T>(project: project, uid: account, scope: scope,
      newId: () => id, submit: submit, store: store);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Inventory recovery preserves selected registered ID across retries', () async {
    final storage = _Store();
    const scope = ['inventory-publication','listings'];
    Future<String> publish(String id, {bool fail = false}) => PendingOperation.run<String>(
      project: 'demo-isolated', uid: 'alice', scope: scope, inventory: true,
      newId: () => id, store: storage, submit: (actual) async {
        if (fail) throw StateError('Lost acknowledgement');
        return actual;
      });
    await expectLater(publish('legacy_item-1', fail: true), throwsStateError);
    expect(await publish(second), 'legacy_item-1');
    expect(storage.entries, isEmpty);
    expect(PendingOperation.validId('legacy_item-1'), isFalse);
    expect(PendingOperation.validId('a/b', inventory: true), isFalse);
  });

  test('Inventory peek is read-only and validates corrupt records', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    SharedPreferences.setMockInitialValues({});
    const scope = ['inventory-publication','listings'];
    const project = 'demo-isolated', user = 'alice';
    final key = PendingOperation.storageKey(project,user,scope);
    final store = DevicePendingOperationStore();
    expect(await PendingOperation.peekInventory(project,user,scope), isNull);
    await store.reserve(key, first);
    expect(await PendingOperation.peekInventory(project,user,scope), first);
    expect(await PendingOperation.peekInventory(project,user,scope), first);
    expect(await PendingOperation.peekInventory(project,'bob',scope), isNull);
    await store.confirm(key,first);
    expect(await PendingOperation.peekInventory(project,user,scope), isNull);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key,'a/b');
    await expectLater(PendingOperation.peekInventory(project,user,scope),throwsStateError);
  });

  test('Android recovery peek never reserves or confirms an ID', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(DevicePendingOperationStore.channel,(call) async {
      calls.add(call);
      return first;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(DevicePendingOperationStore.channel,null);
      debugDefaultTargetPlatformOverride = null;
    });
    expect(await PendingOperation.peekInventory('demo-isolated','alice',['inventory-publication','listings']),first);
    expect(calls.single.method,'peek');
    expect((calls.single.arguments as Map).keys.toSet(),{'key'});
  });

  test('Lost acknowledgement retains ID across a new attempt; commit clears it', () async {
    final storage = _Store();
    await expectLater(attempt<void>(storage, first, (_) async {
      throw StateError('Connection lost');
    }), throwsStateError);
    expect(storage.entries.values.single, first);
    expect(await attempt(storage, second, (id) async => id), first);
    expect(storage.entries, isEmpty);
    expect(await attempt(storage, second, (id) async => id), second);
  });

  test('Two simultaneous routes cannot reserve or send the same scope', () async {
    final storage = _Store();
    final started = Completer<void>(), finish = Completer<void>();
    final operation = attempt<void>(storage, first, (_) async {
      started.complete();
      await finish.future;
    });
    await started.future;
    await expectLater(attempt(storage, second, (id) async => id), throwsStateError);
    finish.complete();
    await operation;
    expect(storage.entries, isEmpty);
  });

  test('Disk failure before reserve never initiates a network mutation', () async {
    final storage = _Store()..failReserve = true;
    var invoked = false;
    await expectLater(attempt<void>(storage, first, (_) async { invoked = true; }), throwsStateError);
    expect(invoked, isFalse);
  });

  test('Failed local confirmation retains committed ID for server reconciliation', () async {
    final storage = _Store()..failConfirm = true;
    await expectLater(attempt(storage, first, (id) async => id), throwsStateError);
    expect(storage.entries.values.single, first);
    storage.failConfirm = false;
    expect(await attempt(storage, second, (id) async => id), first);
    expect(storage.entries, isEmpty);
  });

  test('Different confirmed payload clears old ID but never submits new content automatically', () async {
    final storage = _Store();
    await expectLater(attempt<void>(storage, first, (_) async {
      throw StateError('Lost reply');
    }), throwsStateError);
    var writes = 0;
    await expectLater(attempt<void>(storage, second, (id) async {
      expect(id, first);
      PendingOperation.verifyExisting({'senderId':'alice','createdAt':1,'text':'old'},
        {'senderId':'alice'}, {'text':'new'});
      writes++;
    }), throwsA(isA<PreviousOperationCommitted>()));
    expect(writes, 0);
    expect(storage.entries, isEmpty);
  });

  test('Wrong owner or missing timestamp cannot clear ambiguous record', () async {
    final storage = _Store();
    await expectLater(attempt<void>(storage, first, (_) async {
      PendingOperation.verifyExisting({'senderId':'bob','createdAt':1,'text':'old'},
        {'senderId':'alice'}, {'text':'old'});
    }), throwsStateError);
    expect(storage.entries.values.single, first);
    expect(() => PendingOperation.verifyExisting({'senderId':'alice','text':'old'},
      {'senderId':'alice'}, {'text':'old'}), throwsStateError);
  });

  test('Account, backend project, operation type and resource scope are isolated', () async {
    final storage = _Store();
    await expectLater(attempt<void>(storage, first, (_) async {
      throw StateError('Offline');
    }), throwsStateError);
    expect(await attempt(storage, second, (id) async => id, account:'bob'), second);
    expect(await attempt(storage, second, (id) async => id, project:'other-demo'), second);
    expect(await attempt(storage, second, (id) async => id, scope:['loan-chat','thread']), second);
    expect(await attempt(storage, second, (id) async => id, scope:['chat','other']), second);
    expect(storage.entries.values.single, first);
    expect(PendingOperation.storageKey('a','b:c',['d']),
      isNot(PendingOperation.storageKey('a:b','c',['d'])));
  });

  test('Corrupt ID cannot be sent or silently replaced', () async {
    final storage = _Store();
    storage.entries[PendingOperation.storageKey('demo-isolated','alice',['chat','thread'])] = 'bad';
    var sent = false;
    await expectLater(attempt<void>(storage, first, (_) async {sent = true;}), throwsStateError);
    expect(sent, isFalse);
    expect(storage.entries.values.single, 'bad');
  });

  test('Android channel uses reserve/confirm and stores no message or address', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final calls = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(DevicePendingOperationStore.channel, (call) async {
      calls.add(call);
      return call.method == 'reserve' ? first : true;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(DevicePendingOperationStore.channel, null);
      debugDefaultTargetPlatformOverride = null;
    });
    final result = await attempt(DevicePendingOperationStore(), second, (id) async => id);
    expect(result, first);
    expect(calls.map((c) => c.method), ['reserve','confirm']);
    expect((calls.first.arguments as Map).keys.toSet(), {'key','id'});
    expect((calls.last.arguments as Map)['id'], first);
  });

  test('Non-Android preferences retain the ID when store is recreated', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    SharedPreferences.setMockInitialValues({});
    await expectLater(attempt<void>(DevicePendingOperationStore(), first, (_) async {
      throw StateError('Network unavailable');
    }), throwsStateError);
    expect(await attempt(DevicePendingOperationStore(), second, (id) async => id), first);
    expect(await attempt(DevicePendingOperationStore(), second, (id) async => id), second);
  });
}
