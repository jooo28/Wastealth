// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/release/order_write_quota.dart';
import '../../core/release/online_mutation.dart';
import '../verification/student_verification.dart';
import '../spaces/workspace_ui.dart';
import '../../core/widgets/app_preference_actions.dart';
import 'dart:async';
import '../../core/notifications/notification_event_service.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
class CheckoutScreen extends StatefulWidget {
  final String? listingId;
  final String itemTitle;
  final String quantity;
  final int price;
  final String sellerName;
  final String location;

  const CheckoutScreen({
    super.key,
    this.listingId,
    required this.itemTitle,
    required this.quantity,
    required this.price,
    required this.sellerName,
    required this.location,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen>
    with TickerProviderStateMixin {
  // ─────────────────────────────────────────────────────────────
  // MOYA / WASTE2WEALTH PALETTE
  // ─────────────────────────────────────────────────────────────

  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);

  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);

  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _warmGold => AppAppearance.color(0xFFC5A56A);

  static Color get _text => AppAppearance.color(0xFF34372E);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);

  final TextEditingController addressController =
      TextEditingController();

  String deliveryMethod = 'pickup';
  String paymentMethod = 'cash';

  bool isPlacingOrder = false;

  // Reuse the same order ID for retries of an unchanged purchase.
  String? _pendingOrderId;
  String? _pendingOrderFingerprint;

  late final AnimationController _entranceController;
  late final AnimationController _floatController;

  late final Animation<double> _pageFade;
  late final Animation<Offset> _pageSlide;
  late final Animation<double> _floatAnimation;

  int get deliveryFee =>
      deliveryMethod == 'delivery' ? 80 : 0;

  final TextEditingController purchaseQuantityController =
      TextEditingController();

  double? _availableQuantity;
  double? _originalQuantity;
  double? _listingPrice;
  bool _isUnitPrice = false;
  String _listingUnit = '';

  double get _requestedQuantity =>
      double.tryParse(purchaseQuantityController.text.trim()) ?? 0;

  int get _materialPrice {
    final original = _originalQuantity;
    final price = _listingPrice;

    if (original == null || original <= 0 || price == null) {
      return widget.price;
    }

    return (price * _requestedQuantity / (_isUnitPrice ? 1 : original)).round();
  }

  int get totalPrice => _materialPrice + deliveryFee;

  Future<void> _loadInventory() async {
    final id = widget.listingId;

    if (id == null || id.isEmpty) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('listings')
          .doc(id)
          .get();

      final data = doc.data();

      if (!mounted || data == null) return;

      final initial =
          (data['initialQuantity'] as num?)?.toDouble() ??
          (data['quantity'] as num?)?.toDouble();

      final available =
          (data['availableQuantity'] as num?)?.toDouble() ??
          (data['quantity'] as num?)?.toDouble();

      final price = (data['price'] as num?)?.toDouble();

      if (initial == null || available == null || price == null) {
        return;
      }

      setState(() {
        _originalQuantity = initial;
        _availableQuantity = available;
        _listingPrice = price;
        _isUnitPrice = data['priceType'] == 'unit';
        _listingUnit = (data['unit'] ?? '').toString();

        purchaseQuantityController.text =
            available.toStringAsFixed(
          available == available.roundToDouble() ? 0 : 2,
        );
      });
    } catch (_) {
      // Checkout validates inventory again at purchase time.
    }
  }

  @override
  void initState() {
    super.initState();

    _loadInventory();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    _pageFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(
        0,
        0.75,
        curve: Curves.easeOutCubic,
      ),
    );

    _pageSlide = Tween<Offset>(
      begin: const Offset(0, 0.025),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
      ),
    );

    _floatAnimation = Tween<double>(
      begin: -2,
      end: 2,
    ).animate(
      CurvedAnimation(
        parent: _floatController,
        curve: Curves.easeInOut,
      ),
    );

    _entranceController.forward();
    _floatController.repeat(reverse: true);
  }

  @override
  void dispose() {
    addressController.dispose();
    purchaseQuantityController.dispose();
    _entranceController.dispose();
    _floatController.dispose();

    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────
  // FEEDBACK
  // ─────────────────────────────────────────────────────────────

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: _deepOlive,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }

  // ─────────────────────────────────────────────────────────────
  // REAL ORDER CREATION
  // ─────────────────────────────────────────────────────────────

Future<void> _placeOrder() async {
  if (isPlacingOrder) return;

  if (deliveryMethod == 'delivery' &&
      addressController.text.trim().isEmpty) {
    _showMessage(
      'Please enter your delivery address.',
    );
    return;
  }

  final double requestedQuantity = _requestedQuantity;

  if (!requestedQuantity.isFinite ||
      requestedQuantity <= 0 ||
      _availableQuantity == null ||
      requestedQuantity > _availableQuantity!) {
    _showMessage(
      'Choose a valid quantity within available stock.',
    );
    return;
  }

  if (!['cash', 'bkash_demo', 'nagad_demo', 'card_demo'].contains(paymentMethod)) {
    _showMessage(
      'Select a payment method.',
    );
    return;
  }

  final User? user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    _showMessage(
      'Please log in before placing an order.',
    );
    return;
  }

  final String listingId = widget.listingId?.trim() ?? '';

  if (listingId.isEmpty) {
    _showMessage(
      'This item is not connected to a marketplace listing. '
      'Please go back and open the listing again.',
    );
    return;
  }

  if (!await StudentGate.authorize(context) || !mounted) return;
  setState(() {
    isPlacingOrder = true;
  });

  try {
    final FirebaseFirestore firestore =
        FirebaseFirestore.instance;

    // A timed-out callable may already have committed the order.
    // Reusing its ID makes an unchanged retry idempotent.
    final String fingerprint = [
      user.uid,
      listingId,
      requestedQuantity.toStringAsFixed(4),
      deliveryMethod,
      deliveryMethod == 'delivery' ? addressController.text.trim() : '',
      paymentMethod,
    ].join('\u001f');

    if (_pendingOrderFingerprint != fingerprint || _pendingOrderId == null) {
      _pendingOrderId = firestore.collection('orders').doc().id;
      _pendingOrderFingerprint = fingerprint;
    }
    final String orderId = _pendingOrderId!;

     final orderRef = firestore.collection('orders').doc(orderId);
     final listingRef = firestore.collection('listings').doc(listingId);
     final buyerRef = firestore.collection('users').doc(user.uid);

     await firestore.runTransaction((transaction) async {
       final existing = await transaction.get(orderRef);
       OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
       if (existing.exists) {
         final data = existing.data()!;
         if (data['buyerId'] == user.uid &&
             data['listingId'] == listingId &&
             data['quantityValue'] == requestedQuantity &&
             data['deliveryMethod'] == deliveryMethod &&
             data['deliveryAddress'] ==
                 (deliveryMethod == 'delivery' ? addressController.text.trim() : '') &&
             data['paymentMethod'] == paymentMethod) {
           return;
         }
         throw StateError('This order ID is already in use.');
       }
       final listingSnap = await transaction.get(listingRef);
       if (!listingSnap.exists) throw StateError('Listing no longer exists.');
       final listing = listingSnap.data()!;
       final buyerSnap = await transaction.get(buyerRef);
       final buyer = buyerSnap.data() ?? <String, dynamic>{};
       final sellerId = (listing['sellerId'] ?? '').toString();
       if (sellerId.isEmpty || sellerId == user.uid) {
         throw StateError('You cannot purchase this listing.');
       }
       if (listing['status'] != 'active') {
         throw StateError('Listing is not available.');
       }
       final initial = (listing['initialQuantity'] ?? listing['quantity'] as num);
       final available = (listing['availableQuantity'] ?? listing['quantity'] as num);
       final price = listing['price'];
       if (initial is! num || available is! num || price is! num ||
           initial <= 0 || available < requestedQuantity ||
           available > initial || price < 0) {
         throw StateError('Invalid stock or quantity.');
       }
       if (requestedQuantity != requestedQuantity.roundToDouble()) {
         throw StateError('Spark checkout currently supports whole-number quantities only.');
       }
       final roundedQuantity = requestedQuantity.round();
       final isUnit = listing['priceType'] == 'unit';
        if (!isUnit && (price * roundedQuantity) % initial != 0) {
         throw StateError('This listing needs a whole-Taka unit price for Spark checkout.');
       }
       final remaining = ((available - roundedQuantity) * 10000).round() / 10000;
       final itemPrice = (price * roundedQuantity / (isUnit ? 1 : initial)).round();
       final fee = deliveryMethod == 'delivery' ? 80 : 0;
       final unit = (listing['unit'] ?? 'unit').toString();
       final title = (listing['title'] ?? 'Untitled listing').toString();
       final buyerName = (buyer['fullName'] ?? user.displayName ?? 'A buyer').toString();
       final sellerName = (listing['sellerName'] ?? 'Seller').toString();
       final address = deliveryMethod == 'delivery' ? addressController.text.trim() : '';
       final timestamp = FieldValue.serverTimestamp();
       OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
       await OrderWriteQuota.attach(transaction, firestore, user.uid, orderId);
       OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
       transaction.update(listingRef, {
         'initialQuantity': initial,
         'availableQuantity': remaining,
         'status': remaining == 0 ? 'sold_out' : 'active',
         'lastOrderId': orderId,
         'updatedAt': timestamp,
       });
       transaction.set(orderRef, {
         'orderId': orderId,
         'listingId': listingId,
         'buyerId': user.uid,
         'buyerName': buyerName,
         'buyerEmail': (buyer['email'] ?? user.email ?? '').toString(),
         'sellerId': sellerId,
         'sellerName': sellerName,
         'itemTitle': title,
         'quantity': '${double.parse(roundedQuantity.toString()).toStringAsFixed(2)} $unit',
         'quantityValue': roundedQuantity,
         'quantityUnit': unit,
         'itemPrice': itemPrice,
         'listingLocation': (listing['location'] ?? '').toString(),
         'category': (listing['category'] ?? '').toString(),
         'imageUrls': listing['imageUrls'] is List ? listing['imageUrls'] : <String>[],
         'deliveryMethod': deliveryMethod,
         'deliveryAddress': address,
         'deliveryFee': fee,
         'paymentMethod': paymentMethod,
         'totalPrice': itemPrice + fee,
         'status': 'pending',
         'createdAt': timestamp,
         'updatedAt': timestamp,
       });
     });

    if (!mounted) return;

    unawaited(NotificationEventService.send(
      kind: 'order_created', documentId: orderId,
    ));
    // The order is confirmed. A later purchase must get a new ID.
    _pendingOrderId = null;
    _pendingOrderFingerprint = null;
    await _showOrderPlacedDialog();
   } on FirebaseException catch (e) {
     if (!mounted) return;
     _showMessage(e.code == 'permission-denied'
         ? 'Order blocked by Firestore security rules.'
         : ((AppLanguage.isBangla ? 'Unable to place order.' : (e.message ?? 'Unable to place order.'))));
  } on StateError catch (e) {
    if (!mounted) return;

    _showMessage(e.message);
  } catch (_) {
    if (!mounted) return;

    _showMessage(
      'Unable to place the order. Please try again.',
    );
  } finally {
    if (mounted) {
      setState(() {
        isPlacingOrder = false;
      });
    }
  }
}

  
  // ─────────────────────────────────────────────────────────────
  // ORDER SUCCESS DIALOG
  // ─────────────────────────────────────────────────────────────

  Future<void> _showOrderPlacedDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: _deepOlive.withValues(
        alpha: 0.38,
      ),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 26,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              24,
              28,
              24,
              22,
            ),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: _border,
              ),
              boxShadow: [
                BoxShadow(
                  color: _deepOlive.withValues(
                    alpha: 0.16,
                  ),
                  blurRadius: 36,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _floatAnimation,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(
                        0,
                        _floatAnimation.value,
                      ),
                      child: child,
                    );
                  },
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: _softOlive,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _surface,
                        width: 6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _deepOlive.withValues(
                            alpha: 0.08,
                          ),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 39,
                      color: _olive,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                 Text(
                  'Order placed',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 9),
                 Text(
                  'Your order was created. Digital payment, if selected, was simulated only. Track your order in My Orders.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.55,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: _background,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: _paleOlive,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.receipt_long_outlined,
                          size: 18,
                          color: _olive,
                        ),
                      ),
                      const SizedBox(width: 11),
                       Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order total',
                              style: TextStyle(
                                fontSize: 9,
                                color: _mutedText,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Request successfully created',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: _text,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '৳$totalPrice',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _olive,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _PressableScale(
                  onTap: () {
                    Navigator.pop(dialogContext);
                    Navigator.pop(context);
                  },
                  pressedScale: 0.975,
                  child: Container(
                    width: double.infinity,
                    height: 53,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _olive,
                      borderRadius: BorderRadius.circular(17),
                      boxShadow: [
                        BoxShadow(
                          color: _olive.withValues(
                            alpha: 0.18,
                          ),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Text(
                      'Done',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _surface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────
  // PAGE
  // ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(automaticallyImplyLeading: false, title: Text.raw(workspaceText(context,'Checkout','চেকআউট')), actions: const [AppPreferenceActions()]),
      body: SafeArea(
        child: FadeTransition(
          opacity: _pageFade,
          child: SlideTransition(
            position: _pageSlide,
            child: Column(
              children: [
                _staggeredSection(
                  start: 0.02,
                  child: _buildTopBar(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      38,
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        _staggeredSection(
                          start: 0.08,
                          child: _buildHero(),
                        ),
                        const SizedBox(height: 25),

                        WorkspaceForm(busy:isPlacingOrder,
                          canAdvance:(step)=>step!=1||deliveryMethod!='delivery'||addressController.text.trim().isNotEmpty,
                          sections:[
                            (('Order summary','অর্ডারের সারাংশ'),Icons.shopping_bag_outlined,[_buildOrderSummary()]),
                            (('Collection method','সংগ্রহের পদ্ধতি'),Icons.local_shipping_outlined,[_buildDeliveryMethod(),if(deliveryMethod=='delivery') ...[const SizedBox(height:12),_buildAddressField()]]),
                            (('Payment method','পেমেন্ট পদ্ধতি'),Icons.payments_outlined,[_buildPaymentMethods()]),
                            (('Review and order','যাচাই ও অর্ডার'),Icons.fact_check_outlined,[
                              WorkspaceFact(label:workspaceText(context,'Collection method','সংগ্রহের পদ্ধতি'),value:deliveryMethod=='delivery'?workspaceText(context,'Delivery','ডেলিভারি'):workspaceText(context,'Pickup','সরাসরি সংগ্রহ')),
                              if(deliveryMethod=='delivery') WorkspaceReview(fields:[(('Delivery address','ডেলিভারির ঠিকানা'),addressController)]),
                              WorkspaceFact(label:workspaceText(context,'Payment method','পেমেন্ট পদ্ধতি'),value:switch(paymentMethod){'cash'=>workspaceText(context,'Cash','নগদ'),'bkash_demo'=>workspaceText(context,'bKash (Demo)','বিকাশ (ডেমো)'),'nagad_demo'=>workspaceText(context,'Nagad (Demo)','নগদ (ডেমো)'),_=>workspaceText(context,'Card (Demo)','কার্ড (ডেমো)')}),
                              _buildPriceSummary(),const SizedBox(height:12),_buildSafetyCard(),const SizedBox(height:12),_buildBottomBar(),
                            ]),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // STAGGERED REVEAL
  // ─────────────────────────────────────────────────────────────

  Widget _staggeredSection({
    required double start,
    required Widget child,
  }) {
    final double end =
        (start + 0.28).clamp(0.0, 1.0);

    final Animation<double> fade =
        CurvedAnimation(
      parent: _entranceController,
      curve: Interval(
        start,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    final Animation<Offset> slide =
        Tween<Offset>(
      begin: const Offset(0, 0.075),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Interval(
          start,
          end,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: child,
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // TOP BAR
  // ─────────────────────────────────────────────────────────────

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        14,
        12,
        20,
        8,
      ),
      child: Row(
        children: [
          _PressableScale(
            onTap: isPlacingOrder
                ? () {}
                : () {
                    Navigator.pop(context);
                  },
            child: Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: _surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _deepOlive.withValues(
                      alpha: 0.05,
                    ),
                    blurRadius: 13,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                size: 21,
                color: _deepOlive,
              ),
            ),
          ),
          const SizedBox(width: 12),
           Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'FINAL STEP',
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Checkout',
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
              ],
            ),
          ),
          AnimatedBuilder(
            animation: _floatAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(
                  0,
                  _floatAnimation.value * 0.55,
                ),
                child: child,
              );
            },
            child: Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: _softOlive,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _border,
                ),
              ),
              child: Icon(
                Icons.shopping_bag_outlined,
                size: 20,
                color: _olive,
              ),
            ),
          ),
        ],
      ),
    );
  }
    // ─────────────────────────────────────────────────────────────
  // HERO
  // ─────────────────────────────────────────────────────────────

  Widget _buildHero() {
    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            _floatAnimation.value * 0.35,
          ),
          child: child,
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
          20,
          20,
          18,
          20,
        ),
        decoration: BoxDecoration(
          color: _deepOlive,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: _deepOlive,
          ),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.14,
              ),
              blurRadius: 26,
              offset: const Offset(0, 11),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -28,
              bottom: -42,
              child: Icon(
                Icons.eco_outlined,
                size: 135,
                color: _surface.withValues(
                  alpha: 0.045,
                ),
              ),
            ),
            Positioned(
              right: 52,
              top: -32,
              child: Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _warmGold.withValues(
                    alpha: 0.055,
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _surface.withValues(
                            alpha: 0.09,
                          ),
                          borderRadius:
                              BorderRadius.circular(30),
                          border: Border.all(
                            color: _surface.withValues(
                              alpha: 0.07,
                            ),
                          ),
                        ),
                        child: Text(
                          'CIRCULAR PURCHASE',
                          style: TextStyle(
                            fontSize: 8,
                            letterSpacing: 1,
                            fontWeight:
                                FontWeight.w700,
                            color: _softOlive,
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                       Text(
                        'Almost there.',
                        style: TextStyle(
                          fontSize: 26,
                          height: 1.02,
                          fontWeight: FontWeight.w800,
                          color: _surface,
                        ),
                      ),
                      const SizedBox(height: 8),
                       Text(
                        'Review your choices and send the order directly to the seller.',
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.5,
                          color: AppAppearance.color(0xFFD4CFBF),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: _surface.withValues(
                      alpha: 0.08,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _surface.withValues(
                        alpha: 0.12,
                      ),
                    ),
                  ),
                  child: Icon(
                    Icons.eco_outlined,
                    color: _softOlive,
                    size: 31,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // SECTION HEADER
  // ─────────────────────────────────────────────────────────────

    Widget _buildOrderSummary() {
    return _PressableScale(
      onTap: () {},
      pressedScale: 0.99,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _border),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(alpha: 0.045),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 94,
              height: 108,
              decoration: BoxDecoration(
                color: _softOlive,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(color: _border),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    right: -14,
                    bottom: -16,
                    child: Icon(
                      Icons.eco_outlined,
                      size: 72,
                      color: _olive.withValues(alpha: 0.065),
                    ),
                  ),
                  Positioned(
                    left: -17,
                    top: -18,
                    child: Container(
                      width: 55,
                      height: 55,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _warmGold.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  Container(
                    width: 51,
                    height: 51,
                    decoration: BoxDecoration(
                      color: _surface.withValues(alpha: 0.84),
                      shape: BoxShape.circle,
                      border: Border.all(color: _surface),
                    ),
                    child: Icon(
                      Icons.recycling_rounded,
                      size: 25,
                      color: _olive,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                     Text(
                      'MATERIAL',
                      style: TextStyle(
                        fontSize: 7.5,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                        color: _olive,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text.raw(
                      widget.itemTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.18,
                        fontWeight: FontWeight.w800,
                        color: _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildSummaryMeta(
                      icon: Icons.scale_outlined,
                      value: _availableQuantity == null
                          ? widget.quantity
                          : (AppLanguage.isBangla ? '${UiTranslations.digits(_availableQuantity!.toStringAsFixed(2))} ${UiTranslations.translate(_listingUnit)} উপলব্ধ' : '${_availableQuantity!.toStringAsFixed(2)} $_listingUnit available'),
                    ),
                    const SizedBox(height: 5),
                    _buildSummaryMeta(
                      icon: Icons.person_outline_rounded,
                      value: widget.sellerName,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '৳$_materialPrice',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: _olive,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryMeta({
    required IconData icon,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 12, color: _mutedText),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              color: _mutedText,
            ),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // DELIVERY METHOD
  // ─────────────────────────────────────────────────────────────

  Widget _buildDeliveryMethod() {
    return Column(
      children: [
        _selectionCard(
          selected: deliveryMethod == 'pickup',
          icon: Icons.storefront_outlined,
          title: 'Buyer pickup',
          subtitle:
              (AppLanguage.isBangla ? '${widget.location} থেকে উপকরণ সংগ্রহ করুন।' : 'Collect the material from ${widget.location}.'),
          badge: 'No fee',
          onTap: () {
            if (isPlacingOrder) return;

            setState(() {
              deliveryMethod = 'pickup';
            });
          },
        ),
        const SizedBox(height: 10),
        _selectionCard(
          selected: deliveryMethod == 'delivery',
          icon: Icons.local_shipping_outlined,
          title: 'Delivery',
          subtitle:
              'Send the material to your provided address.',
          badge: '+৳80',
          onTap: () {
            if (isPlacingOrder) return;

            setState(() {
              deliveryMethod = 'delivery';
            });
          },
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // DELIVERY ADDRESS
  // ─────────────────────────────────────────────────────────────

  Widget _buildAddressField() {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 15),
      decoration: BoxDecoration(
        color: _paleOlive,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _deepOlive.withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 17,
                color: _olive,
              ),
              SizedBox(width: 7),
              Text(
                'Delivery address',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _deepOlive,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
           Text(
            'Tell the seller where this material should be delivered.',
            style: TextStyle(
              fontSize: 9,
              height: 1.4,
              color: _mutedText,
            ),
          ),
          const SizedBox(height: 11),
          TextField(
            controller: addressController,
            enabled: !isPlacingOrder,
            maxLines: 3,
            textCapitalization:
                TextCapitalization.sentences,
            style: TextStyle(
              fontSize: 12,
              height: 1.45,
              color: _text,
            ),
            cursorColor: _olive,
            decoration: InputDecoration(
              hintText: UiTranslations.translate('Enter your full delivery address'),
              hintStyle: TextStyle(
                fontSize: 10.5,
                color: _mutedText.withValues(alpha: 0.72),
              ),
              filled: true,
              fillColor: _surface,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: _border),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: _border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: _olive,
                  width: 1.35,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // PAYMENT
  // ─────────────────────────────────────────────────────────────

  Widget _buildPaymentMethods() {
    final methods = <({String id, IconData icon, String title, String subtitle})>[
      (id: 'bkash_demo', icon: Icons.phone_android, title: 'bKash (Demo)', subtitle: 'Simulated payment — no money transferred'),
      (id: 'nagad_demo', icon: Icons.account_balance_wallet_outlined, title: 'Nagad (Demo)', subtitle: 'Simulated payment — no money transferred'),
      (id: 'card_demo', icon: Icons.credit_card_outlined, title: 'Card (Demo)', subtitle: 'No card number, PIN or OTP required'),
      (id: 'cash', icon: Icons.payments_outlined, title: 'Cash on Pickup / Delivery', subtitle: 'Pay directly when receiving the material'),
    ];
    return Column(
      children: [
        for (final method in methods) ...[
          _selectionCard(
            selected: paymentMethod == method.id,
            icon: method.icon,
            title: method.title,
            subtitle: method.subtitle,
            badge: paymentMethod == method.id ? 'Selected' : null,
            onTap: () {
              if (!isPlacingOrder) setState(() => paymentMethod = method.id);
            },
          ),
          const SizedBox(height: 10),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _sand.withValues(alpha: 0.50),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 17, color: _olive),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'DEMO ONLY: Digital payment is simulated. No real money is charged. Do not enter payment credentials.',
                  style: TextStyle(fontSize: 10, height: 1.45, color: _mutedText),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDemoPayment() async {
    if (paymentMethod == 'cash') {
      await _placeOrder();
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm demo payment'),
        content: Text(
          '${UiTranslations.translate('Payment method')}: ${UiTranslations.translate(paymentMethod == 'bkash_demo' ? 'bKash' : paymentMethod == 'nagad_demo' ? 'Nagad' : 'Card')}\n'
          '${UiTranslations.translate('Total')}: ${UiTranslations.digits('৳$totalPrice')}\n\n'
          '${UiTranslations.translate('This is a simulated payment. No real money will be transferred. ')}'
          '${UiTranslations.translate('Confirming will create a real marketplace order in Firebase.')}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Confirm demo')),
        ],
      ),
    );
    if (confirmed == true && mounted) await _placeOrder();
  }

  // ─────────────────────────────────────────────────────────────
  // SELECTION CARD
  // ─────────────────────────────────────────────────────────────

  Widget _selectionCard({
    required bool selected,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? badge,
  }) {
    return _PressableScale(
      onTap: onTap,
      pressedScale: 0.985,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? _paleOlive : _surface,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(
            color: selected ? _olive : _border,
            width: selected ? 1.2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: selected ? 0.055 : 0.03,
              ),
              blurRadius: selected ? 17 : 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: selected ? _softOlive : _background,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: _border,
                ),
              ),
              child: Icon(
                icon,
                size: 21,
                color: selected ? _olive : _mutedText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w800,
                            color: _deepOlive,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? _softOlive
                                : _background,
                            borderRadius:
                                BorderRadius.circular(20),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              color: _olive,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 9.5,
                      height: 1.4,
                      color: _mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 21,
              height: 21,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? _olive : Colors.transparent,
                border: Border.all(
                  color: selected ? _olive : _border,
                  width: 1.5,
                ),
              ),
              child: selected
                  ?  Icon(
                      Icons.check_rounded,
                      size: 13,
                      color: _surface,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // PRICE SUMMARY
  // ─────────────────────────────────────────────────────────────

  Widget _buildPriceSummary() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _deepOlive.withValues(alpha: 0.04),
            blurRadius: 17,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          if (_availableQuantity != null) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Purchase quantity ($_listingUnit)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _deepOlive,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: purchaseQuantityController,
              enabled: !isPlacingOrder,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) {
                setState(() {});
              },
              decoration: InputDecoration(
                hintText: UiTranslations.translate('Enter quantity'),
                suffixText: _listingUnit,
                filled: true,
                fillColor: _background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _olive),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                (AppLanguage.isBangla ? 'উপলব্ধ: ${_availableQuantity!.toStringAsFixed(2)} ${UiTranslations.translate(_listingUnit)}' : 'Available: ${_availableQuantity!.toStringAsFixed(2)} $_listingUnit'),
                style: TextStyle(
                  fontSize: 9.5,
                  color: _mutedText,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          _priceRow(
            title: 'Material price',
            value: '৳$_materialPrice',
          ),
          const SizedBox(height: 13),
          _priceRow(
            title: 'Collection fee',
            value: deliveryFee == 0 ? 'Free' : '৳$deliveryFee',
            valueColor: deliveryFee == 0 ? _olive : null,
          ),
          const SizedBox(height: 15),
          Container(
            height: 1,
            color: _border,
          ),
          const SizedBox(height: 15),
          Row(
            children: [
               Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total amount',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _deepOlive,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Cash on pickup / delivery',
                      style: TextStyle(
                        fontSize: 9,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '৳$totalPrice',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: _olive,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _priceRow({
    required String title,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 11,
              color: _mutedText,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: valueColor ?? _deepOlive,
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // SAFETY CARD
  // ─────────────────────────────────────────────────────────────

  Widget _buildSafetyCard() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _paleOlive,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 37,
            height: 37,
            decoration: BoxDecoration(
              color: _softOlive,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.verified_user_outlined,
              size: 19,
              color: _olive,
            ),
          ),
          const SizedBox(width: 11),
           Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A safer circular exchange',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Review the listing, confirm collection details, and communicate with the seller before exchanging materials or money.',
                  style: TextStyle(
                    fontSize: 9.5,
                    height: 1.5,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
    // ─────────────────────────────────────────────────────────────
  // BOTTOM BAR
  // ─────────────────────────────────────────────────────────────

  Widget _buildBottomBar() {
    return FilledButton.icon(
      onPressed: isPlacingOrder ? null : _confirmDemoPayment,
      icon: isPlacingOrder ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.arrow_forward_rounded),
      label: Text.raw(workspaceText(context,isPlacingOrder?'Placing order…':'Place order',isPlacingOrder?'অর্ডার হচ্ছে…':'অর্ডার করুন')),
    );
  }

}

// ─────────────────────────────────────────────────────────────
// PRESS / TAP MICRO-INTERACTION
// ─────────────────────────────────────────────────────────────

class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double pressedScale;

  const _PressableScale({
    required this.child,
    required this.onTap,
    this.pressedScale = 0.96,
  });

  @override
  State<_PressableScale> createState() =>
      _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted) return;

    setState(() {
      _pressed = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        _setPressed(true);
      },
      onTapCancel: () {
        _setPressed(false);
      },
      onTapUp: (_) {
        _setPressed(false);
      },
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: const Duration(milliseconds: 125),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}