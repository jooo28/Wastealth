import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/release/listing_edit_merge.dart';

void main() {
  Map<String, dynamic> listing({double stock=10, String title='Book', String status='active'}) =>
      {'status':status,'title':title,'description':'Used','location':'Campus',
       'price':100,'priceType':'unit','initialQuantity':10,'quantity':10,'availableQuantity':stock};
  Map<String,dynamic> merge(Map<String,dynamic> old,Map<String,dynamic> fresh,{double stock=10,String title='Book'}) =>
      ListingEditMerge.merge(original:old,current:fresh,title:title,description:'Used',location:'Campus',price:100,available:stock);
  test('description-only edit never restores stock consumed concurrently', () {
    final result=merge(listing(),listing(stock:7),title:'Textbook');
    expect(result['availableQuantity'],7);expect(result['initialQuantity'],10);
  });
  test('explicit stock edit rejects a concurrent order', () {
    expect(()=>merge(listing(),listing(stock:7),stock:12),throwsStateError);
  });
  test('stock change preserves already sold units', () {
    final result=merge(listing(stock:7),listing(stock:7),stock:12);
    expect(result['initialQuantity'],15);expect(result['availableQuantity'],12);
  });
  test('remote-only title survives and divergent concurrent edit is rejected', () {
    expect(merge(listing(),listing(title:'Remote'))['title'],'Remote');
    expect(()=>merge(listing(),listing(title:'Remote'),title:'Local'),throwsStateError);
  });
  test('closed listing or malformed inventory fails closed', () {
    expect(()=>merge(listing(),listing(status:'sold_out',stock:0)),throwsStateError);
    expect(()=>merge(listing(),listing(stock:double.nan)),throwsStateError);
  });
}
