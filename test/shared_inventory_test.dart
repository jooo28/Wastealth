import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:waste2wealth/features/inventory/shared_inventory.dart';

void main() {
  test('Publication recovery scopes separate target, lost and found', () {
    expect(SharedInventory.publicationScope('listings'), ['inventory-publication','listings']);
    expect(SharedInventory.publicationScope('campus_posts',kind:'kit'), SharedInventory.publicationScope('campus_posts',kind:'giveaway'));
    expect(SharedInventory.publicationScope('campus_posts',kind:'lost'), isNot(SharedInventory.publicationScope('campus_posts',kind:'found')));
  });
  test('Inventory receipt must have correct owner and server timestamp', () {
    final created = Timestamp.fromMillisecondsSinceEpoch(1000);
    final old = {'sellerId':'alice','createdAt':created,'status':'sold'};
    expect(() => SharedInventory.verifyReceipt('listings','alice',old), returnsNormally);
    expect(() => SharedInventory.verifyReceipt('listings','bob',old), throwsStateError);
    expect(() => SharedInventory.verifyReceipt('listings','alice',{'sellerId':'alice'}), throwsStateError);
    expect(() => SharedInventory.verifyReceipt('swap_items','alice',old), throwsStateError);
    expect(() => SharedInventory.verifyReceipt('swap_items','alice',{'ownerId':'alice','createdAt':created}),returnsNormally);
  });
  test('Only inactive full-stock sales can move', () {
    expect(SharedInventory.canMove('listings', {'status':'inactive','quantity':1,'initialQuantity':1,'availableQuantity':1}), isTrue);
    expect(SharedInventory.canMove('listings', {'status':'inactive','quantity':2,'initialQuantity':2,'availableQuantity':1}), isFalse);
    expect(SharedInventory.canMove('listings', {'status':'active','quantity':1}), isFalse);
    expect(SharedInventory.canMove('listings', {'status':'sold','quantity':1}), isFalse);
    expect(SharedInventory.canMove('listings', {'status':'inactive','quantity':1}), isFalse);
    expect(SharedInventory.canMove('listings', {'status':'inactive'}), isFalse);
  });
  test('Lending must be disabled and have no active loan', () {
    expect(SharedInventory.canMove('lending_items', {'available':false,'activeLoanId':''}), isTrue);
    expect(SharedInventory.canMove('lending_items', {'available':false,'activeLoanId':'loan'}), isFalse);
    expect(SharedInventory.canMove('lending_items', {'available':true,'activeLoanId':''}), isFalse);
  });
  test('Swap only moves after withdrawal, never after completion', () {
    expect(SharedInventory.canMove('swap_items', {'status':'withdrawn','swapId':''}), isTrue);
    expect(SharedInventory.canMove('swap_items', {'status':'swapped','swapId':''}), isFalse);
    expect(SharedInventory.canMove('swap_items', {'status':'reserved','swapId':'offer'}), isFalse);
  });
  test('Cancelled kit or giveaway can move; lost or transferred property cannot', () {
    for (final kind in ['giveaway','kit']) {
      expect(SharedInventory.canMove('campus_posts', {'kind':kind,'status':'cancelled'}), isTrue);
      expect(SharedInventory.canMove('campus_posts', {'kind':kind,'status':'completed'}), isFalse);
    }
    expect(SharedInventory.canMove('campus_posts', {'kind':'lost','status':'cancelled'}), isFalse);
    expect(SharedInventory.canMove('unknown', {}), isFalse);
  });
  test('Picker verifies all known channels and refuses cross-owner or conflicting records', () {
    final sale={'sellerId':'u','status':'inactive','initialQuantity':2,'availableQuantity':2};
    expect(SharedInventory.canSelect('lending_items','u',{'listings':sale}),isTrue);
    expect(SharedInventory.canSelect('listings','u',{'listings':sale}),isFalse);
    expect(SharedInventory.canSelect('swap_items','other',{'listings':sale}),isFalse);
    expect(SharedInventory.canSelect('swap_items','u',{'listings':sale,'lending_items':{'ownerId':'u','available':true,'activeLoanId':''}}),isFalse);
    expect(SharedInventory.canSelect('swap_items','u',{}),isFalse);
  });
}
