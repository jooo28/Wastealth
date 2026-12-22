import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/release/online_mutation.dart';

void main() {
  test('Online mutation account guard fails closed on sign-out and account switch', () {
    expect(() => OnlineMutation.requireAccount('a','a'), returnsNormally);
    expect(() => OnlineMutation.requireAccount('a','b'), throwsStateError);
    expect(() => OnlineMutation.requireAccount('a',null), throwsStateError);
    expect(() => OnlineMutation.requireAccount('',''), throwsStateError);
  });
}
