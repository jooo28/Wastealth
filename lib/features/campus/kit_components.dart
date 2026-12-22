/// Structured contents of an indivisible starter kit. The parent reservation
/// controls every component; this is not a separate sale or component lock.
class KitComponent {
  const KitComponent(this.name, this.quantity);
  final String name;
  final int quantity;
  Map<String, Object> toMap() => {'name': name, 'quantity': quantity};

  static List<KitComponent> parse(String text) {
    if (text.trim().isEmpty) return const [];
    final lines = text.trim().split('\n');
    if (lines.length > 5) throw const FormatException('Too many components');
    final names = <String>{};
    return List.unmodifiable(lines.map((line) {
      final parts = line.split('|');
      if (parts.length != 2) throw const FormatException('Invalid component');
      final name = parts[0].trim();
      final count = int.tryParse(parts[1].trim().replaceAllMapped(
        RegExp('[০-৯]'), (m) => '০১২৩৪৫৬৭৮৯'.indexOf(m[0]!).toString()));
      if (name.isEmpty || name.runes.length > 80 || count == null ||
          count < 1 || count > 100 || !names.add(name.toLowerCase())) {
        throw const FormatException('Invalid component');
      }
      return KitComponent(name, count);
    }));
  }

  static List<KitComponent> fromRecord(Object? value) {
    if (value is! List || value.isEmpty || value.length > 5) return const [];
    final result = <KitComponent>[];
    for (final entry in value) {
      if (entry is! Map || entry.length != 2) return const [];
      final name = entry['name'];
      final quantity = entry['quantity'];
      if (name is! String || name.trim().isEmpty || name.runes.length > 80 ||
          quantity is! int || quantity < 1 || quantity > 100) {
        return const [];
      }
      result.add(KitComponent(name, quantity));
    }
    return List.unmodifiable(result);
  }
}
