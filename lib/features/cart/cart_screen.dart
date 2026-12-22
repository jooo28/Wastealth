// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/widgets/campus_empty_state.dart';
import 'dart:async';
import '../../core/release/cart_listing_feed.dart';
import '../../core/release/order_write_quota.dart';
import '../../core/release/pending_operation.dart';
import '../spaces/workspace_ui.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../../core/constants/app_appearance.dart';
import '../verification/student_verification.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';
import '../../core/localization/localized_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;

import '../marketplace/item_details_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static Color get olive => AppAppearance.color(0xFF596047);
  static Color get background => AppAppearance.color(0xFFF3EBDD);
  final Set<String> _unselected = {};
  final _address = TextEditingController();
  String _fulfillment = 'pickup';
  String _paymentMethod = 'cash';
  bool _busy = false;
  late final String? _ownerUid;
  late final Stream<QuerySnapshot<Map<String, dynamic>>>? _cartStream;
  StreamSubscription<User?>? _authChanges;
  bool _accountChanged = false;
  bool _same(String uid) => mounted && !_accountChanged &&
      _ownerUid == uid && FirebaseAuth.instance.currentUser?.uid == uid;

  @override
  void initState() {
    super.initState();
    _ownerUid = FirebaseAuth.instance.currentUser?.uid;
    final uid = _ownerUid;
    _cartStream = uid == null ? null : _cart(uid).snapshots(includeMetadataChanges: true);
    _authChanges = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted && user?.uid != _ownerUid) {
        setState(() {
          _accountChanged = true;
          _unselected.clear();
          _address.clear();
        });
      }
    });
  }

  @override
  void dispose() {
    _authChanges?.cancel();
    _address.dispose();
    super.dispose();
  }

  void _message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(UiTranslations.translate(text))));
  }

  CollectionReference<Map<String, dynamic>> _cart(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('cart');

  String _qty(num value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(2);

  Future<void> _changeQuantity(String uid, CartEntry item, double next) async {
    if (_busy || !_same(uid) || next < 1 || next > item.stock) return;
    setState(() => _busy = true);
    try {
      final ref = _cart(uid).doc(item.id);
      final db = FirebaseFirestore.instance;
      await db.runTransaction((tx) async {
        final current = await tx.get(ref);
        final listing = await tx.get(db.collection('listings').doc(item.id));
        final data = listing.data();
        final stock = data?['availableQuantity'] ?? data?['quantity'];
        if (!_same(uid) || !current.exists || current.data()?['quantity'] != item.quantity ||
            current.data()?['updatedAt'] != item.updatedAt ||
            current.data()?['createdAt'] != item.createdAt ||
            stock is! num || next > stock || data?['status'] != 'active') {
          throw StateError('Cart or listing changed');
        }
        tx.update(ref, {'quantity': next, 'updatedAt': FieldValue.serverTimestamp()});
      });
    } catch (_) {
      if (_same(uid)) _message(_label('Quantity change not confirmed. Review the cart.', 'পরিমাণ পরিবর্তন নিশ্চিত হয়নি। কার্ট যাচাই করুন।'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(String uid, CartEntry item) async {
    if (_busy || !_same(uid)) return;
    setState(() => _busy = true);
    try {
      final ref = _cart(uid).doc(item.id);
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final current = await tx.get(ref);
        if (!_same(uid)) throw StateError('Account changed');
        if (!current.exists) return;
        if (current.data()?['quantity'] != item.quantity ||
            current.data()?['updatedAt'] != item.updatedAt ||
            current.data()?['createdAt'] != item.createdAt) {
          throw StateError('Cart changed');
        }
        tx.delete(ref);
      });
      if (_same(uid)) setState(() => _unselected.remove(item.id));
    } catch (_) {
      if (_same(uid)) _message(_label('Removal not confirmed. Review the cart.', 'পণ্য সরানো নিশ্চিত হয়নি। কার্ট যাচাই করুন।'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _details(CartEntry item) {
    final data = item.listing;
    if (data == null) {
      _message('Listing is unavailable');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ItemDetailsScreen(
        listingId: item.id,
        title: item.title,
        category: (data['category'] ?? '').toString(),
        quantity: '${_qty(item.stock)} ${item.unit}',
        price: (item.price).round(),
        location: (data['location'] ?? '').toString(),
        seller: (data['sellerName'] ?? 'Seller').toString(),
        condition: (data['condition'] ?? '').toString(),
        negotiable: data['negotiable'] == true,
      ),
    ));
  }

  Future<void> _confirmCheckout(String uid, List<CartEntry> items) async {
    if (_busy || !_same(uid)) return;
    if (_paymentMethod != 'cash') {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Demo payment confirmation'),
          content: const Text('This is a simulation. No real money will be charged. Confirming creates marketplace orders in Firebase.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Confirm demo')),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
    }
    await _checkout(uid, items);
  }

  Future<void> _checkout(String uid, List<CartEntry> items) async {
    if (_busy || !_same(uid) || items.isEmpty) return;
    if (_fulfillment == 'delivery' && _address.text.trim().isEmpty) {
      _message('Enter delivery address');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != uid) {
      _message('Please sign in again');
      return;
    }
    setState(() => _busy = true);
    final db = FirebaseFirestore.instance;
    var completed = 0;
    try {
      if (!await StudentGate.authorize(context) || !_same(uid)) return;
      final payment = _paymentMethod;
      final delivery = _fulfillment;
      final address = delivery == 'delivery' ? _address.text.trim() : '';
      for (final item in items) {
        if (!_same(uid)) break;
        if (!item.valid || item.quantity != item.quantity.roundToDouble()) {
          _message('Check stock and quantity for ${item.title}');
          break;
        }
        final stamp = item.createdAt;
        if (stamp is! Timestamp) {
          _message(_label('Refresh the cart before checkout.', 'চেকআউটের আগে কার্ট হালনাগাদ করুন।'));
          break;
        }
        try {
          await PendingOperation.run<void>(project: db.app.options.projectId, uid: uid,
            scope: ['cart-order', item.id, '${stamp.seconds}:${stamp.nanoseconds}'],
            newId: () => db.collection('orders').doc().id,
            submit: (id) async {
          final orderRef = db.collection('orders').doc(id);
          final listingRef = db.collection('listings').doc(item.id);
          final buyerRef = db.collection('users').doc(uid);
          final cartRef = _cart(uid).doc(item.id);
          final matched = await db.runTransaction<bool>((tx) async {
            final existing = await tx.get(orderRef);
            if (!_same(uid)) throw StateError('Account changed');
            if (existing.exists) {
              final old = existing.data()!;
              return PendingOperation.matchesExisting(old,
                  {'buyerId': uid, 'listingId': item.id, 'orderId': id},
                  {'quantityValue': item.quantity, 'deliveryMethod': delivery,
                    'deliveryAddress': address, 'paymentMethod': payment});
            }
            final cartRecord = await tx.get(cartRef);
            if (!cartRecord.exists || cartRecord.data()?['quantity'] != item.quantity ||
                cartRecord.data()?['listingId'] != item.id ||
                cartRecord.data()?['createdAt'] != item.createdAt ||
                cartRecord.data()?['updatedAt'] != item.updatedAt) {
              throw StateError('Cart changed');
            }
            final snap = await tx.get(listingRef);
            if (!snap.exists) throw StateError('Listing missing');
            final data = snap.data()!;
            final buyer = (await tx.get(buyerRef)).data() ?? <String, dynamic>{};
            if (!_same(uid)) throw StateError('Account changed');
            final sellerId = (data['sellerId'] ?? '').toString();
            final initial = data['initialQuantity'] ?? data['quantity'];
            final available = data['availableQuantity'] ?? data['quantity'];
            final price = data['price'];
            if (sellerId.isEmpty || sellerId == uid || data['status'] != 'active' ||
                initial is! num || available is! num || price is! num ||
                initial <= 0 || available < item.quantity || available > initial || price < 0) {
              throw StateError('Listing stock or price invalid');
            }
            if (price != item.price || initial != item.initial ||
                data['priceType'] != item.listing?['priceType'] ||
                sellerId != item.listing?['sellerId']) {
              throw StateError('Price or seller changed');
            }
            final count = item.quantity.round();
            final unitPrice = data['priceType'] == 'unit';
            if (!unitPrice && (price * count) % initial != 0) {
              throw StateError('Whole-Taka pricing required');
            }
            final remaining = ((available - count) * 10000).round() / 10000;
            final subtotal = (price * count / (unitPrice ? 1 : initial)).round();
            final fee = delivery == 'delivery' ? 80 : 0;
            final unit = (data['unit'] ?? 'unit').toString();
            final now = FieldValue.serverTimestamp();
            await OrderWriteQuota.attach(tx, db, uid, id);
            if (!_same(uid)) throw StateError('Account changed');
            tx.update(listingRef, {
              'initialQuantity': initial,
              'availableQuantity': remaining,
              'status': remaining == 0 ? 'sold_out' : 'active',
              'lastOrderId': id,
              'updatedAt': now,
            });
            tx.set(orderRef, {
              'orderId': id,
              'listingId': item.id,
              'buyerId': uid,
              'buyerName': (buyer['fullName'] ?? user.displayName ?? 'A buyer').toString(),
              'buyerEmail': (buyer['email'] ?? user.email ?? '').toString(),
              'sellerId': sellerId,
              'sellerName': (data['sellerName'] ?? 'Seller').toString(),
              'itemTitle': (data['title'] ?? 'Untitled listing').toString(),
              'quantity': '${count.toStringAsFixed(2)} $unit',
              'quantityValue': count,
              'quantityUnit': unit,
              'itemPrice': subtotal,
              'listingLocation': (data['location'] ?? '').toString(),
              'category': (data['category'] ?? '').toString(),
              'imageUrls': data['imageUrls'] is List ? data['imageUrls'] : <String>[],
              'deliveryMethod': delivery,
              'deliveryAddress': address,
              'deliveryFee': fee,
              'paymentMethod': payment,
              'totalPrice': subtotal + fee,
              'status': 'pending',
              'createdAt': now,
              'updatedAt': now,
            });
            // Cart consumption, stock and order are a single atomic commit.
            tx.delete(cartRef);
            return true;
          });
          if (!matched) throw const PreviousOperationCommitted();
          });
          if (!_same(uid)) break;
          completed++;
        } catch (_) {
          if (_same(uid)) _message(_label('Checkout stopped. $completed confirmed. Check order history before retrying.', 'চেকআউট থেমেছে। $completed টি নিশ্চিত। আবার চেষ্টা করার আগে অর্ডার হিস্ট্রি দেখুন।'));
          break;
        }
      }
      if (_same(uid) && completed == items.length) _message(UiTranslations.translate('${UiTranslations.digits(completed.toString())} ${completed == 1 ? (AppLanguage.isBangla ? 'টি অর্ডার সফলভাবে দেওয়া হয়েছে' : 'order placed successfully') : (AppLanguage.isBangla ? 'টি অর্ডার সফলভাবে দেওয়া হয়েছে' : 'orders placed successfully')}'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _bnDigits(String value) => AppLanguage.isBangla ? UiTranslations.digits(value) : value;
  String _money(num value) => '৳${_bnDigits(value.toStringAsFixed(2))}';
  String _unit(String unit) {
    if (!AppLanguage.isBangla) return unit;
    switch (unit.trim().toLowerCase()) {
      case 'piece': case 'pieces': case 'pcs': case 'pc': return 'পিস';
      case 'kg': case 'kilogram': case 'kilograms': return 'কেজি';
      case 'g': case 'gram': case 'grams': return 'গ্রাম';
      case 'liter': case 'litre': case 'liters': case 'litres': case 'l': return 'লিটার';
      case 'ton': case 'tons': return 'টন';
      default: return unit;
    }
  }
  String _label(String en, String bn) => AppLanguage.isBangla ? bn : en;

  Widget _itemTile(String uid, CartEntry item) {
    final selected = !_unselected.contains(item.id);
    return Card(
      color: AppAppearance.color(0xFFF8F2E8),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Checkbox(
              value: selected,
              activeColor: olive,
              onChanged: _busy ? null : (value) => setState(() {
                if (value == true) { _unselected.remove(item.id); }
                else { _unselected.add(item.id); }
              }),
            ),
            InkWell(
              onTap: () => _details(item),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 95, height: 105,
                  child: item.imageUrl == null
                      ?  ColoredBox(color: background, child: Icon(Icons.inventory_2_outlined, color: olive))
                      : Image.network(item.imageUrl!, fit: BoxFit.cover,
                          errorBuilder: (context, error, stack) =>
                               ColoredBox(color: background, child: Icon(Icons.broken_image_outlined))),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: InkWell(
              onTap: () => _details(item),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text.raw(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text.raw(item.sellerName, style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 8),
                Text(_money(item.subtotal),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: olive)),
                Text('${_money(item.unitPrice)} / ${_unit(item.unit)}',
                    style: const TextStyle(fontSize: 12)),
                Text('${_label('Available', 'মজুত')}: ${_bnDigits(_qty(item.stock))} ${_unit(item.unit)}',
                    style: TextStyle(fontSize: 12, color: item.valid ? olive : Colors.red)),
              ]),
            )),
          ]),
          Row(children: [
            IconButton(onPressed: _busy || item.quantity <= 1
                ? null : () => _changeQuantity(uid, item, item.quantity - 1),
                icon: const Icon(Icons.remove_circle_outline)),
            Text(_bnDigits(_qty(item.quantity))),
            IconButton(onPressed: _busy || !item.valid || item.quantity + 1 > item.stock
                ? null : () => _changeQuantity(uid, item, item.quantity + 1),
                icon: const Icon(Icons.add_circle_outline)),
            const Spacer(),
            TextButton.icon(onPressed: _busy ? null : () => _remove(uid, item),
                icon: const Icon(Icons.delete_outline), label: const Text('Remove')),
          ]),
          if (!item.valid) const Text('Review item before checkout',
              style: TextStyle(color: Colors.red, fontSize: 12)),
        ]),
      ),
    );
  }

  Widget _footer(String uid, List<CartEntry> items, {required bool confirmed}) {
    final selected = items.where((item) => !_unselected.contains(item.id)).toList();
    final subtotal = selected.fold<double>(0, (total, item) => total + (item.valid ? item.subtotal : 0));
    final fee = _fulfillment == 'delivery' ? selected.length * 80 : 0;
    final all = items.isNotEmpty && selected.length == items.length;
    final canCheckout = confirmed && selected.isNotEmpty && selected.every((item) => item.valid);
    return WorkspaceForm(busy:_busy,canAdvance:(step)=>step==0?canCheckout:step==1?(_fulfillment!='delivery'||_address.text.trim().isNotEmpty):true,sections:[
      (('Select items','পণ্য নির্বাচন'),Icons.shopping_cart_outlined,[
        CheckboxListTile(value:all,title:Text(_label('Select all items','সব পণ্য নির্বাচন')),onChanged:_busy?null:(value)=>setState((){if(value==true){_unselected.clear();}else{_unselected.addAll(items.map((item)=>item.id));}})),
        WorkspaceFact(label:_label('Selected items','নির্বাচিত পণ্য'),value:_bnDigits(selected.length.toString())),
        WorkspaceFact(label:_label('Subtotal','উপমোট'),value:_money(subtotal)),
        if(!confirmed)Text(_label('Reconnect to check out.','চেকআউট করতে সংযোগ দিন।'))
        else if(!canCheckout)Text(_label('Select valid listings before continuing.','এগোনোর আগে উপলভ্য পণ্য নির্বাচন করুন।')),
      ]),
      (('Collection method','সংগ্রহের পদ্ধতি'),Icons.local_shipping_outlined,[
        DropdownButtonFormField<String>(initialValue:_fulfillment,isExpanded:true,decoration:InputDecoration(labelText:_label('Fulfillment','সংগ্রহের পদ্ধতি'),border:const OutlineInputBorder()),items:[DropdownMenuItem(value:'pickup',child:Text(_label('Pickup (free)','সংগ্রহ (বিনামূল্যে)'),softWrap:true)),DropdownMenuItem(value:'delivery',child:Text(_label('Delivery (৳80 per order)','ডেলিভারি (প্রতি অর্ডার ৳৮০)'),softWrap:true))],onChanged:_busy?null:(value)=>setState(()=>_fulfillment=value??'pickup')),
        if(_fulfillment=='delivery') ...[const SizedBox(height:8),TextField(controller:_address,enabled:!_busy,decoration:InputDecoration(labelText:_label('Delivery address','ডেলিভারির ঠিকানা'),border:const OutlineInputBorder()))],
      ]),
      (('Payment method','পেমেন্ট পদ্ধতি'),Icons.payments_outlined,[
        for(final option in [('cash','Cash on Pickup / Delivery','সংগ্রহ / ডেলিভারির সময় নগদ'),('bkash_demo','bKash (Demo)','বিকাশ (ডেমো)'),('nagad_demo','Nagad (Demo)','নগদ (ডেমো)'),('card_demo','Card (Demo)','কার্ড (ডেমো)')]) Padding(padding:const EdgeInsets.only(bottom:6),child:ChoiceChip(selected:_paymentMethod==option.$1,label:Text(_label(option.$2,option.$3)),onSelected:_busy?null:(selected){if(selected)setState(()=>_paymentMethod=option.$1); })),
        Text(_label('Demo only: no real money is charged. Never enter a PIN, OTP or card number.','শুধু ডেমো: কোনো বাস্তব টাকা কাটা হবে না। পিন, ওটিপি বা কার্ড নম্বর দেবেন না।')),
      ]),
      (('Review and checkout','যাচাই ও চেকআউট'),Icons.fact_check_outlined,[
        WorkspaceFact(label:_label('Selected items','নির্বাচিত পণ্য'),value:_bnDigits(selected.length.toString())),
        WorkspaceFact(label:_label('Subtotal','উপমোট'),value:_money(subtotal)),
        WorkspaceFact(label:_label('Delivery','ডেলিভারি'),value:'৳${_bnDigits(fee.toString())}'),
        WorkspaceFact(label:_label('Total','মোট'),value:_money(subtotal+fee)),
        WorkspaceFact(label:_label('Collection','হস্তান্তর'),value:_fulfillment=='delivery'?_label('Delivery','ডেলিভারি'):_label('Pickup','সরাসরি সংগ্রহ')),
        if(_fulfillment=='delivery')WorkspaceReview(fields:[(('Delivery address','ডেলিভারির ঠিকানা'),_address)]),
        WorkspaceFact(label:_label('Payment method','পেমেন্ট পদ্ধতি'),value:switch(_paymentMethod){'cash'=>_label('Cash','নগদ'),'bkash_demo'=>_label('bKash (Demo)','বিকাশ (ডেমো)'),'nagad_demo'=>_label('Nagad (Demo)','নগদ (ডেমো)'),_=>_label('Card (Demo)','কার্ড (ডেমো)')}),
        FilledButton(onPressed:_busy||!canCheckout?null:()=>_confirmCheckout(uid,selected),child:Text(_busy?_label('Ordering...','অর্ডার হচ্ছে...'):'${_label('Checkout','চেকআউট')} (${_bnDigits(selected.length.toString())})')),
        Text(_label('Each selected listing creates a separate order. Digital payments are simulated.','প্রতিটি নির্বাচিত পণ্যে আলাদা অর্ডার তৈরি হয়। ডিজিটাল পেমেন্ট কেবল ডেমো।')),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final uid = _ownerUid;
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(title: const Text('My Cart'), backgroundColor: background,actions:const [AppPreferenceActions()]),
      body: uid == null || !_same(uid)
          ? const Center(child: Text('Please sign in to view your cart'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _cartStream,
              builder: (context, cartSnapshot) {
                if (!_same(uid)) return const SizedBox.shrink();
                if (cartSnapshot.hasError) return Center(child: Text(_label('Unable to load cart. Reopen to retry.', 'কার্ট লোড হয়নি। আবার খুলে চেষ্টা করুন।')));
                if (!cartSnapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = cartSnapshot.data!.docs;
                if (docs.isEmpty) {
                  final metadata = cartSnapshot.data!.metadata;
                  if (metadata.isFromCache || metadata.hasPendingWrites) {
                    return Center(child: Text(_label('Waiting for cart update…', 'কার্ট হালনাগাদের অপেক্ষায়…')));
                  }
                  return const Center(child: SingleChildScrollView(child: CampusEmptyState(
                    titleEn: 'Your cart is empty', titleBn: 'আপনার কার্ট খালি', icon: Icons.shopping_cart_outlined)));
                }
                return _CartListingFeed(
                  ids: docs.map((doc) => doc.id).toList(),
                  builder: (context, batch) {
                    if (!_same(uid)) return const SizedBox.shrink();
                    final items = docs.map((doc) => CartEntry(
                      doc.id,
                      (doc.data()['quantity'] as num?)?.toDouble() ?? 0,
                      batch.listings[doc.id],
                      createdAt: doc.data()['createdAt'], updatedAt: doc.data()['updatedAt'],
                    )).toList();
                    final metadata = cartSnapshot.data!.metadata;
                    final confirmed = batch.confirmed && !metadata.isFromCache && !metadata.hasPendingWrites;
                    return LayoutBuilder(builder:(context,constraints)=>Column(children: [
                      Expanded(child: ListView.builder(
                        itemCount: items.length,
                        itemBuilder: (context, index) => _itemTile(uid, items[index]),
                      )),
                      ConstrainedBox(constraints:BoxConstraints(maxHeight:constraints.maxHeight*.64),child:SingleChildScrollView(padding:const EdgeInsets.all(12),child:_footer(uid,items,confirmed:confirmed))),
                    ]));
                  },
                );
              },
            ),
    );
  }
}

/// Keep listeners stable across rebuilds and discard all previous results when
/// the cart's ID set changes. Missing listings remain visible as unavailable.
class _CartListingFeed extends StatefulWidget {
  const _CartListingFeed({required this.ids, required this.builder});
  final List<String> ids;
  final Widget Function(BuildContext, CartListingBatch) builder;
  @override
  State<_CartListingFeed> createState() => _CartListingFeedState();
}
class _CartListingFeedState extends State<_CartListingFeed> {
  late Stream<CartListingBatch> _stream;
  @override
  void initState() { super.initState(); _bind(); }
  @override
  void didUpdateWidget(covariant _CartListingFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.ids.toSet();
    final next = widget.ids.toSet();
    if (old.length != next.length || !old.containsAll(next)) _bind();
  }
  void _bind() {
    try {
      _stream = watchCartListingGroups(cartListingGroups(widget.ids), (ids) =>
        FirebaseFirestore.instance.collection('listings')
          .where(FieldPath.documentId, whereIn: ids)
          .snapshots(includeMetadataChanges: true)
          .map((snap) => CartListingBatch({for (final doc in snap.docs) doc.id: doc.data()},
            confirmed: !snap.metadata.isFromCache && !snap.metadata.hasPendingWrites)));
    } catch (e) {
      _stream = Stream.error(e);
    }
  }
  @override
  Widget build(BuildContext context) => StreamBuilder<CartListingBatch>(
    key: ObjectKey(_stream), stream: _stream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(AppLanguage.isBangla ? 'পণ্যের তথ্য লোড হয়নি।' : 'Unable to load cart listings.'),
          OutlinedButton(onPressed: () => setState(_bind), child: Text(AppLanguage.isBangla ? 'আবার চেষ্টা করুন' : 'Retry')),
        ]));
      }
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      return widget.builder(context, snapshot.data!);
    },
  );
}

class CartEntry {
  final String id;
  final double quantity;
  final Map<String, dynamic>? listing;
  final Object? createdAt, updatedAt;
  CartEntry(this.id, this.quantity, this.listing, {this.createdAt, this.updatedAt});

  String get title => (listing?['title'] ?? 'Unavailable listing').toString();
  String get sellerName => (listing?['sellerName'] ?? 'Marketplace seller').toString();
  String get unit => (listing?['unit'] ?? 'kg').toString();
  double get stock => (listing?['availableQuantity'] as num?)?.toDouble() ??
      (listing?['quantity'] as num?)?.toDouble() ?? 0;
  double get initial => (listing?['initialQuantity'] as num?)?.toDouble() ??
      (listing?['quantity'] as num?)?.toDouble() ?? 0;
  double get price => (listing?['price'] as num?)?.toDouble() ?? 0;
  double get unitPrice => initial <= 0 ? 0 :
      price / (listing?['priceType'] == 'unit' ? 1 : initial);
  double get subtotal => unitPrice * quantity;
  String? get imageUrl {
    final urls = listing?['imageUrls'];
    if (urls is! List) return null;
    for (final value in urls) {
      final url = value.toString().trim();
      if (url.startsWith('https://') || url.startsWith('http://')) return url;
    }
    return null;
  }
  bool get valid => listing != null && listing!['status'] == 'active' &&
      quantity > 0 && quantity <= stock && initial > 0 && price >= 0;
}
