/// Resolve a listing edit against the canonical transaction read. Never restore
/// stock consumed by an order while an editor is open.
class ListingEditMerge {
  static T resolve<T>(T original, T current, T proposed) {
    if (proposed == original) return current;
    if (current == original || current == proposed) return proposed;
    throw StateError('Listing changed on another device. Reopen and review.');
  }

  static double unitPrice(Map<String, dynamic> data) {
    final price = (data['price'] as num?)?.toDouble() ?? 0;
    final initial = (data['initialQuantity'] ?? data['quantity']) as num?;
    return data['priceType'] == 'unit' || initial == null || initial <= 0
        ? price : price / initial;
  }

  static ({double initial, double available}) stock(Map<String, dynamic> data) {
    final initial = (data['initialQuantity'] as num?)?.toDouble() ??
        (data['quantity'] as num?)?.toDouble() ?? 0;
    final available = (data['availableQuantity'] as num?)?.toDouble() ?? initial;
    if (!initial.isFinite || !available.isFinite || initial <= 0 ||
        available < 0 || available > initial) {
      throw StateError('Invalid listing inventory.');
    }
    return (initial: initial, available: available);
  }

  static Map<String, dynamic> merge({required Map<String, dynamic> original,
      required Map<String, dynamic> current, required String title,
      required String description, required String location,
      required double price, required double available}) {
    if (original['status'] != 'active' || current['status'] != 'active') {
      throw StateError('Listing status changed. Reopen and review.');
    }
    final old = stock(original), fresh = stock(current);
    if (!price.isFinite || price <= 0 || !available.isFinite || available <= 0) {
      throw StateError('Invalid price or stock.');
    }
    // An explicit stock edit must be reconciled by the seller if any stock
    // changed, even if the intended number coincidentally matches the new stock.
    if (available != old.available && fresh != old) {
      throw StateError('Stock changed. Reopen and review the remaining quantity.');
    }
    final remaining = available == old.available ? fresh.available : available;
    final initial = remaining == fresh.available ? fresh.initial : fresh.initial - fresh.available + remaining;
    if (!initial.isFinite || remaining <= 0) throw StateError('No editable stock.');
    String text(String key, String value) => resolve(
        (original[key] ?? '').toString(), (current[key] ?? '').toString(), value);
    final mergedPrice = resolve(unitPrice(original), unitPrice(current), price);
    if (!mergedPrice.isFinite || mergedPrice <= 0) throw StateError('Invalid price.');
    return {'title': text('title', title), 'description': text('description', description),
      'location': text('location', location), 'price': mergedPrice, 'priceType': 'unit',
      'quantity': initial, 'initialQuantity': initial, 'availableQuantity': remaining};
  }
}
