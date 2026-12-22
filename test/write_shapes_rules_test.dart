import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/release/write_shapes.dart';

// The app and firestore.rules must be released together. These tests read the
// key lists straight from firestore.rules and compare them with the payloads
// the app sends, so a change to either side alone fails here.
final String rules = File('firestore.rules').readAsStringSync();

List<String> keyList(String function, String kind) {
  final start = rules.indexOf(function);
  expect(start, isNot(-1), reason: '$function not found in firestore.rules');
  final match = RegExp('keys\\(\\)\\.$kind\\(\\[([^\\]]*)\\]\\)').firstMatch(rules.substring(start));
  expect(match, isNotNull, reason: '$kind list for $function');
  return RegExp(r"'([A-Za-z]+)'").allMatches(match!.group(1)!).map((m) => m.group(1)!).toList();
}

const ts = 'SERVER_TIMESTAMP';
const photo = 'https://res.cloudinary.com/amt41zp1/image/upload/v1/wastealth_public_0123456789abcdef0123456789abcdef.jpg';

void main() {
  test('listing create payload matches validListingCreate exactly', () {
    final listing = WriteShapes.listingCreate(
      listingId: 'L1', sellerId: 'u1', sellerName: 'A' * 300, title: 'Lamp', category: 'Electronics',
      description: 'Desk lamp', quantity: 2, unit: 'piece', price: 150, condition: 'Used',
      location: 'Campus', negotiable: true, pickupAvailable: true, deliveryAvailable: false,
      imageUrls: [photo], timestamp: ts,
    );
    final allowed = keyList('function validListingCreate', 'hasOnly');
    final required = keyList('function validListingCreate', 'hasAll');
    expect(listing.keys.toSet(), allowed.toSet(), reason: 'app writes exactly the keys the rules allow');
    expect(listing.keys, containsAll(required));
    expect(listing.keys, isNot(contains('sellerEmail')));
    expect(listing.keys, isNot(contains('sellerPhone')));
    expect((listing['sellerName'] as String).length, WriteShapes.maxSellerName);
    expect(listing['initialQuantity'], listing['quantity']);
    expect(listing['availableQuantity'], listing['quantity']);
    expect(listing['priceType'], 'unit');
    expect(listing['status'], 'active');
    expect(listing['createdAt'], ts);
    expect(listing['updatedAt'], ts);
  });

  test('conversation create payload matches validConversationCreate exactly', () {
    final id = WriteShapes.conversationId('L1', 'seller', 'buyer');
    expect(id, 'L1_buyer_seller', reason: 'rules require <listingId>_<sorted pair>');
    final fields = WriteShapes.conversationMessageFields(
        text: 'Hi', senderId: 'buyer', buyerUnreadCount: 0, sellerUnreadCount: 1, timestamp: ts);
    final convo = WriteShapes.conversationCreate(
      conversationId: id, listingId: 'L1', buyerId: 'buyer', buyerName: 'B' * 500, sellerId: 'seller',
      sellerName: 'Seller', itemTitle: 'T' * 400, itemPrice: 150, category: 'C' * 90,
      imageUrls: List.filled(9, photo), timestamp: ts, messageFields: fields,
    );
    expect(convo.keys.toSet(), keyList('function validConversationCreate', 'hasOnly').toSet());
    expect(convo.keys, containsAll(keyList('function validConversationCreate', 'hasAll')));
    expect((convo['buyerName'] as String).length, 120);
    expect((convo['itemTitle'] as String).length, 150);
    expect((convo['category'] as String).length, 60);
    expect((convo['imageUrls'] as List).length, 5);
    expect(convo['participantIds'], ['buyer', 'seller']);
  });

  test('conversation reply fields are all allowed by the sender update rule', () {
    final fields = WriteShapes.conversationMessageFields(
        text: 'Hi', senderId: 'u', buyerUnreadCount: 0, sellerUnreadCount: 1, timestamp: ts);
    final allowed = keyList('function validConversationCreate', 'hasOnly');
    expect(allowed, containsAll(fields.keys));
    final start = rules.indexOf('function validConversationCreate');
    final block = rules.substring(start, rules.indexOf('match /messages/', start));
    for (final key in fields.keys) {
      expect(block, contains("'$key'"), reason: '$key must appear in the conversation rules');
    }
  });

  test('message payload matches the message create rule exactly', () {
    final message = WriteShapes.messageCreate(
        messageId: 'm1', conversationId: 'c1', senderId: 'a', receiverId: 'b', text: 'Hi', timestamp: ts);
    // The marketplace messages subcollection sits under /conversations.
    final start = rules.indexOf('match /messages/', rules.indexOf('function validConversationCreate'));
    expect(start, isNot(-1));
    final match = RegExp(r'keys\(\)\.hasOnly\(\[([^\]]*)\]\)').firstMatch(rules.substring(start))!;
    final allowed = RegExp(r"'([A-Za-z]+)'").allMatches(match.group(1)!).map((m) => m.group(1)!).toSet();
    expect(message.keys.toSet(), allowed);
    expect(message['type'], 'text');
  });

  test('item photo URLs from the signed upload satisfy trustedPhoto()', () {
    final pattern = RegExp(r"function trustedPhoto\(u\) \{[\s\S]*?matches\('([^']+)'\)").firstMatch(rules)!.group(1)!;
    final re = RegExp(pattern);
    expect(re.hasMatch(photo), isTrue);
    expect(re.hasMatch('https://res.cloudinary.com/amt41zp1/image/upload/v1/sample.jpg'), isFalse);
    final server = File('supabase/functions/public-item-upload/index.ts').readAsStringSync();
    expect(server, contains(r'publicId=`wastealth_public_${id}`'));
  });
}
