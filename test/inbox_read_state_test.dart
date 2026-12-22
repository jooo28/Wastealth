import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/release/inbox_read_state.dart';
void main(){
 test('Unread thread indicators are based on a confirmed latest timestamp',(){
  expect(unreadConversation(uid:'a',sender:'b',latestMicros:20,readMicros:null),isTrue);
  expect(unreadConversation(uid:'a',sender:'b',latestMicros:20,readMicros:19),isTrue);
  expect(unreadConversation(uid:'a',sender:'b',latestMicros:20,readMicros:20),isFalse);
  expect(unreadConversation(uid:'a',sender:'a',latestMicros:20,readMicros:null),isFalse);
  expect(unreadConversation(uid:'a',sender:null,latestMicros:20,readMicros:null),isNull);
  expect(unreadConversation(uid:'a',sender:'b',latestMicros:null,readMicros:null),isNull);
 });
 test('Cross-inbox scan deduplicates and never treats inconsistent metadata as read',(){
  final scan=InboxUnreadScan();
  scan.add('sale/one',true);scan.add('sale/one',true);
  scan.add('loan/two',false);scan.add('context/three',null);
  expect(scan.conversations,3);expect(scan.unread,1);expect(scan.unknown,1);
  scan.add('sale/one',false);expect(scan.unread,0);expect(scan.unknown,2);
  expect(()=>scan.add('',true),throwsArgumentError);
 });
}
