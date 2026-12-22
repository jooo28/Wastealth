import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/features/campus/kit_components.dart';

void main() {
  test('structured kit quantities support Bengali numbers', () {
    final parts = KitComponent.parse('Book | 2\nকলম | ৩');
    expect(parts.map((p) => p.toMap()).toList(), [
      {'name': 'Book', 'quantity': 2}, {'name': 'কলম', 'quantity': 3}
    ]);
    expect(KitComponent.fromRecord(parts.map((p) => p.toMap()).toList()).length, 2);
  });
  test('invalid or duplicate components fail before publishing', () {
    for (final input in ['Book | 0', 'Book | 101', 'Book | 1\nbook | 2', 'Book', 'A|1\nB|1\nC|1\nD|1\nE|1\nF|1']) {
      expect(() => KitComponent.parse(input), throwsFormatException);
    }
    expect(KitComponent.fromRecord([{'name':'A','quantity':-1}]), isEmpty);
    expect(KitComponent.parse(''), isEmpty);
  });
}
