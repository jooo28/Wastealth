import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/features/discovery/smart_match.dart';
void main(){
 test('Bengali aliases and digits',(){expect(SmartMatch.tokens('ক্যালকুলেটর ৯৯১'),{'calculator','991'});expect(SmartMatch.score('ক্যালকুলেটর','Scientific calculator',''),100);});
 test('Token boundaries and weak description match',(){expect(SmartMatch.score('pen','pencil',''),0);expect(SmartMatch.score('calculator','book','calculator'),55);});
 test('Legacy total and current unit price',(){expect(SmartMatch.unitPrice({'price':900,'priceType':'total','quantity':3}),300);expect(SmartMatch.unitPrice({'price':900,'priceType':'unit','quantity':3}),900);expect(SmartMatch.unitPrice({'price':900,'quantity':0}),isNull);});
 test('Explicit special modes never become free market matches',(){
   bool match(String mode,String special)=>SmartMatch.matches({'query':'calculator','mode':mode,'budget':0},source:special=='swap'?'swap_items':'campus_posts',matchMode:special,price:0,title:'Calculator',description:'Public description');
   expect(match('swap','swap'),isTrue);expect(match('lost','lost'),isTrue);expect(match('found','found'),isTrue);
   for(final mode in ['any','free','buy','borrow']) { expect(match(mode,'lost'),isFalse);expect(match(mode,'swap'),isFalse); }
   expect(match('found','lost'),isFalse);
 });
}
