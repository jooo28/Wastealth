import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:waste2wealth/core/release/online_mutation.dart';
import 'package:waste2wealth/core/release/chat_read_conflict.dart';
import 'package:waste2wealth/core/release/message_retry_key.dart';

void main() {
  test('A stale status or participant blocks the action', () {
    const old = {'status':'open','selectedUid':'','ownerId':'a'};
    expect(() => OnlineMutation.expectFields(old, old, old.keys), returnsNormally);
    expect(() => OnlineMutation.expectFields({...old,'status':'reserved','selectedUid':'b'}, old, old.keys), throwsStateError);
    expect(() => OnlineMutation.expectFields({...old,'ownerId':'c'}, old, old.keys), throwsStateError);
  });
  test('Recycled wishlist slot cannot be deleted from an old view', () {
    final old = {'createdAt':Timestamp(1, 5),'query':'books'};
    final fresh = {'createdAt':Timestamp(1, 6),'query':'books'};
    expect(() => OnlineMutation.expectFields(fresh, old, old.keys), throwsStateError);
  });
  test('Missing version and explicit null do not compare equal', () {
    expect(() => OnlineMutation.expectFields({}, {'updatedAt':null}, ['updatedAt']), throwsStateError);
  });
  test('Only the displayed message is acknowledged, including nanosecond precision', () {
    final shown = {'createdAt':Timestamp(10, 1),'senderId':'s','text':'hello'};
    final current = {'lastMessageAt':Timestamp(10, 1),'lastMessageSenderId':'s','lastMessage':'hello'};
    expect(ChatReadConflict.matchesDisplayed(current, shown), isTrue);
    expect(ChatReadConflict.matchesDisplayed({...current,'lastMessageAt':Timestamp(10,2)}, shown), isFalse);
    expect(ChatReadConflict.matchesDisplayed({...current,'lastMessage':'new'}, shown), isFalse);
    expect(ChatReadConflict.matchesDisplayed({...current,'lastMessageSenderId':'b'}, shown), isFalse);
    expect(ChatReadConflict.matchesDisplayed(current, {...shown,'createdAt':null}), isFalse);
  });
  test('Retry reuses ID until confirmation, then a deliberate new send gets a new ID', () {
    final key = MessageRetryKey();
    var sequence = 0;
    String next() => '${++sequence}';
    final first = key.forAttempt('a','thread','text',next);
    expect(key.forAttempt('a','thread','text',next), first);
    key.confirmed('unrelated');
    expect(key.forAttempt('a','thread','text',next), first);
    key.confirmed(first);
    expect(key.forAttempt('a','thread','text',next), isNot(first));
  });
  test('Retry IDs never transfer across account, thread or message text', () {
    final key = MessageRetryKey();
    var sequence = 0;
    String next() => '${++sequence}';
    expect(key.forAttempt('a','one','x',next), '1');
    expect(key.forAttempt('b','one','x',next), '2');
    expect(key.forAttempt('b','two','x',next), '3');
    expect(key.forAttempt('b','two','y',next), '4');
  });
  test('A recovered immutable message must have the exact sender and content', () {
    final data = {'senderId':'a','text':'hello','createdAt':Timestamp(1,0)};
    expect(() => MessageRetryKey.verify(data,'a','hello'), returnsNormally);
    expect(() => MessageRetryKey.verify(data,'b','hello'), throwsStateError);
    expect(() => MessageRetryKey.verify(data,'a','changed'), throwsStateError);
    expect(() => MessageRetryKey.verify({...data,'createdAt':null},'a','hello'), throwsStateError);
  });
}
