// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/release/online_mutation.dart';
import '../../core/widgets/paged_query_panel.dart';
import '../../core/widgets/order_empty_state.dart';
import '../../core/release/cart_listing_feed.dart';
import 'dart:convert';
import '../safety/safety_screen.dart';
import '../communication/activity_hub.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/localization/ui_translations.dart';
import '../../core/localization/app_language.dart';
import 'dart:async';
import '../../core/notifications/notification_event_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

import '../reviews/review_screen.dart';
import 'order_tracking_screen.dart';

class OrdersScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final int initialTab;
  final bool lockTab;
  const OrdersScreen({super.key, this.onBack, this.initialTab = 0, this.lockTab = false});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  static Color get _primaryGreen => AppAppearance.color(0xFF596047);
  static Color get _darkGreen => AppAppearance.color(0xFF343A2B);
  static Color get _softGreen => AppAppearance.color(0xFFE8E4D5);
  static Color get _lightGreen => AppAppearance.color(0xFFD9D7C4);
  static Color get _gold => AppAppearance.color(0xFFC5A56A);
  static Color get _greyText => AppAppearance.color(0xFF777468);
  static Color get _danger => AppAppearance.color(0xFF9A5A50);

  late int selectedTab = widget.initialTab;
  String? _statusFilter;
  String? updatingOrderId;
  final Set<String> _hidingOrders = <String>{};

  Future<void> _hideOrder(_OrderItem order) async {
    final user = currentUser;
    if (user == null || _hidingOrders.contains(order.documentId)) return;
    if (order.status == 'pending' || order.status == 'accepted') {
      _showMessage((AppLanguage.isBangla ? 'ইতিহাস থেকে সরানোর আগে অর্ডারটি সম্পন্ন, বাতিল বা প্রত্যাখ্যান করুন।' : 'Complete, cancel or reject the order before hiding it.'));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLanguage.isBangla ? 'অর্ডারের ইতিহাস থেকে সরাবেন?' : 'Remove from order history?'),
        content: Text(AppLanguage.isBangla ? 'এটি শুধু আপনার অর্ডারের ইতিহাস থেকে সরানো হবে। অন্য অংশগ্রহণকারী এবং মূল অর্ডারের তথ্য অপরিবর্তিত থাকবে।' : 'This hides the order only for you. The other participant and the original order record are unaffected.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(AppLanguage.isBangla ? 'বাতিল করুন' : 'Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(AppLanguage.isBangla ? 'লুকান' : 'Hide')),
        ],
      ),
    );
    if (confirmed != true || !mounted || currentUser?.uid != user.uid ||
        !_hidingOrders.add(order.documentId)) {
      return;
    }
    try {
      final db = FirebaseFirestore.instance;
      await db.runTransaction((tx) async {
        final record = await tx.get(db.collection('orders').doc(order.documentId));
        final data = record.data();
        if (!mounted || currentUser?.uid != user.uid || data == null ||
            (data['buyerId'] != user.uid && data['sellerId'] != user.uid) ||
            !const ['completed', 'cancelled', 'rejected'].contains(data['status'])) {
          throw StateError('Order history change unavailable');
        }
        tx.set(db.collection('users').doc(user.uid).collection('hiddenOrders').doc(order.documentId),
          {'hiddenAt': FieldValue.serverTimestamp()});
      });
      if (mounted && currentUser?.uid == user.uid) {
        _showMessage(AppLanguage.isBangla ? 'আপনার ইতিহাস থেকে অর্ডারটি সরানো হয়েছে।' : 'Order removed from your history.');
      }
    } catch (_) {
      if (mounted && currentUser?.uid == user.uid) {
        _showMessage(AppLanguage.isBangla ? 'অর্ডার লুকানো নিশ্চিত হয়নি। আবার চেষ্টা করুন।' : 'Unable to confirm hiding this order. Try again.');
      }
    } finally {
      _hidingOrders.remove(order.documentId);
    }
  }


  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  User? get currentUser => FirebaseAuth.instance.currentUser;

  Query<Map<String, dynamic>>? get _currentOrdersQuery {
    final User? user = currentUser;

    if (user == null) {
      return null;
    }

    if (selectedTab == 0) {
      return FirebaseFirestore.instance
          .collection('orders')
          .where('buyerId', isEqualTo: user.uid);
    }

    return FirebaseFirestore.instance
        .collection('orders')
        .where('sellerId', isEqualTo: user.uid);
  }

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.035),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
      ),
    );

    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _deepSnackColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  Color get _deepSnackColor => _darkGreen;

  Future<void> _updateOrderStatus(
    _OrderItem order,
    String newStatus,
  ) async {
    final User? user = currentUser;

    if (user == null) {
      _showMessage('Please log in first.');
      return;
    }

    if (updatingOrderId != null) return;

    setState(() {
      updatingOrderId = order.documentId;
    });

    try {
       final db = FirebaseFirestore.instance;
       final orderRef = db.collection('orders').doc(order.documentId);
       final listingRef = db.collection('listings').doc(order.listingId);
       await OnlineMutation.run(user.uid, (transaction) async {
         final snapshot = await transaction.get(orderRef);
         if (!snapshot.exists) throw StateError('Order not found.');
         final data = snapshot.data()!;
         final oldStatus = (data['status'] ?? '').toString();
         if (oldStatus != order.status || data['listingId'] != order.listingId ||
             data['buyerId'] != order.buyerId || data['sellerId'] != order.sellerId) {
           throw StateError('Order changed. Refresh first.');
         }
         final isBuyer = data['buyerId'] == user.uid;
         final isSeller = data['sellerId'] == user.uid;
         final allowed = (isBuyer && oldStatus == 'pending' && newStatus == 'cancelled') ||
             (isSeller && oldStatus == 'pending' &&
                 (newStatus == 'accepted' || newStatus == 'rejected')) ||
             (isSeller && oldStatus == 'accepted' && newStatus == 'completed');
         if (!allowed) throw StateError('Invalid order status change.');
         final restore = newStatus == 'cancelled' || newStatus == 'rejected';
         DocumentSnapshot<Map<String, dynamic>>? listingSnap;
         if (restore) listingSnap = await transaction.get(listingRef);
         if (restore) {
           if (listingSnap == null || !listingSnap.exists) {
             throw StateError('Listing is missing. Cannot restore stock.');
           }
           final listing = listingSnap.data()!;
           final initial = listing['initialQuantity'] ?? listing['quantity'];
           final available = listing['availableQuantity'] ?? listing['quantity'];
           final qty = data['quantityValue'];
           if (initial is! num || available is! num || qty is! num ||
               qty <= 0 || available + qty > initial + 0.000001 ||
               listing['sellerId'] != data['sellerId']) {
             throw StateError('Stock cannot be restored.');
           }
           final restored = ((available + qty) * 10000).round() / 10000;
           transaction.update(listingRef, {
             'availableQuantity': restored,
             'status': listing['status'] == 'sold_out' ? 'active' : listing['status'],
             'lastOrderId': order.documentId,
             'updatedAt': FieldValue.serverTimestamp(),
           });
         }
         transaction.update(orderRef, {
           'status': newStatus,
           'updatedAt': FieldValue.serverTimestamp(),
         });
       });

      if (!mounted || currentUser?.uid != user.uid) return;
      unawaited(NotificationEventService.send(
        kind: 'order_status', documentId: order.documentId, status: newStatus,
      ));
      _showMessage(_statusSuccessMessage(newStatus));
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _showMessage(AppLanguage.isBangla
          ? 'অর্ডার হালনাগাদ করা যায়নি (${e.code})। সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।'
          : 'Order update failed (${e.code}). Check your connection and try again.');
    } catch (e) {
      if (!mounted) return;
      _showMessage(AppLanguage.isBangla
          ? 'অর্ডার হালনাগাদ করা যায়নি। আবার চেষ্টা করুন।'
          : 'Unable to update the order. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          updatingOrderId = null;
        });
      }
    }
  }

  String _statusSuccessMessage(String status) {
    switch (status) {
      case 'accepted':
        return 'Order accepted successfully.';
      case 'rejected':
        return 'Order rejected.';
      case 'cancelled':
        return 'Order cancelled.';
      case 'completed':
        return 'Order marked as completed.';
      default:
        return 'Order updated successfully.';
    }
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmText,
    bool destructive = false,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppAppearance.color(0xFFF3EBDD),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(
              color: AppAppearance.color(0xFFDCD1C1),
            ),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _darkGreen,
            ),
          ),
          content: Text(
            message,
            style: TextStyle(
              height: 1.5,
              color: _greyText,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(
            18,
            0,
            18,
            18,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: Text(
                'Back',
                style: TextStyle(
                  color: _greyText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor:
                    destructive ? _danger : _primaryGreen,
                foregroundColor: AppAppearance.color(0xFFFFFFFF),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: Text(
                confirmText,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> _cancelOrder(_OrderItem order) async {
    final bool confirmed = await _confirmAction(
      title: 'Cancel Order?',
      message: 'Are you sure you want to cancel this order?',
      confirmText: 'Cancel Order',
      destructive: true,
    );

    if (!confirmed) {
      return;
    }

    await _updateOrderStatus(order, 'cancelled');
  }

  Future<void> _rejectOrder(_OrderItem order) async {
    final bool confirmed = await _confirmAction(
      title: 'Reject Order?',
      message: 'The buyer will see this order as rejected.',
      confirmText: 'Reject',
      destructive: true,
    );

    if (!confirmed) {
      return;
    }

    await _updateOrderStatus(order, 'rejected');
  }

  Future<void> _acceptOrder(_OrderItem order) async {
    final bool confirmed = await _confirmAction(
      title: 'Accept Order?',
      message:
          'Confirm that you want to accept this buyer\'s order.',
      confirmText: 'Accept',
    );

    if (!confirmed) {
      return;
    }

    await _updateOrderStatus(order, 'accepted');
  }

  Future<void> _completeOrder(_OrderItem order) async {
    final bool confirmed = await _confirmAction(
      title: 'Complete Order?',
      message:
          'Only mark the order as completed after the material has been handed over or delivered.',
      confirmText: 'Mark Completed',
    );

    if (!confirmed) {
      return;
    }

    await _updateOrderStatus(order, 'completed');
  }

  void _openReview(_OrderItem order) {
    if (selectedTab != 0) return;
    const bool reviewingSeller = true;

    final String otherUserName = order.sellerName;

    Navigator.push(
      context,
      _smoothRoute(
        ReviewScreen(
          itemTitle: order.title,
          otherUserName: otherUserName,
          orderId: order.orderId,
          price: order.totalPrice,
          reviewingSeller: reviewingSeller,
        ),
      ),
    );
  }

  void _openOrderTracking(
    _OrderItem order, {
    required bool isBuyingOrder,
  }) {
    final String otherUserName =
        isBuyingOrder ? order.sellerName : order.buyerName;

    Navigator.push(
      context,
      _smoothRoute(
        OrderTrackingScreen(
          orderId: order.orderId,
          itemTitle: order.title,
          quantity: order.quantity,
          price: '৳${order.totalPrice}',
          otherUserName: otherUserName,
          status: _displayStatus(order.status),
          orderDate: order.date,
          isBuyingOrder: isBuyingOrder,
        ),
      ),
    );
  }

  Route<T> _smoothRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 430),
      reverseTransitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, animation, secondaryAnimation) => page,
      transitionsBuilder: (
        context,
        animation,
        secondaryAnimation,
        child,
      ) {
        final Animation<double> curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        final Animation<Offset> slide = Tween<Offset>(
          begin: const Offset(0.075, 0),
          end: Offset.zero,
        ).animate(curved);

        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: slide,
            child: child,
          ),
        );
      },
    );
  }
    void _showOrderDetails(_OrderItem order) {
    final bool isBuyingOrder = selectedTab == 0;
    final bool isCompleted = order.status == 'completed';
    final bool isPending = order.status == 'pending';
    final bool isAccepted = order.status == 'accepted';
    final bool isRejected = order.status == 'rejected';
    final bool isCancelled = order.status == 'cancelled';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _darkGreen.withValues(alpha: 0.25),
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            22,
            12,
            22,
            28,
          ),
          decoration: BoxDecoration(
            color: AppAppearance.color(0xFFF8F2E8),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(32),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 43,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppAppearance.color(0xFFF8F2E8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _buildOrderImage(
                    order,
                    size: 88,
                  ),
                  const SizedBox(height: 15),
                  Text.raw(
                    order.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: _darkGreen,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    order.displayOrderId,
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 0.3,
                      color: _greyText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildStatusBadge(order.status),
                  const SizedBox(height: 21),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppAppearance.color(0xFFF3EBDD),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: AppAppearance.color(0xFFDCD1C1),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _darkGreen.withValues(alpha: 0.035),
                          blurRadius: 18,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          'Quantity',
                          order.quantity,
                        ),
                        _buildDetailRow(
                          'Material Price',
                          '৳${order.itemPrice}',
                        ),
                        if (order.deliveryFee > 0)
                          _buildDetailRow(
                            'Delivery Fee',
                            '৳${order.deliveryFee}',
                          ),
                        _buildDetailRow(
                          'Total Price',
                          '৳${order.totalPrice}',
                        ),
                        _buildDetailRow(
                          isBuyingOrder ? 'Seller' : 'Buyer',
                          isBuyingOrder
                              ? order.sellerName
                              : order.buyerName,
                        ),
                        _buildDetailRow(
                          'Order Date',
                          order.date,
                        ),
                        _buildDetailRow(
                          'Method',
                          _displayDeliveryMethod(
                            order.deliveryMethod,
                          ),
                        ),
                        if (order.deliveryMethod == 'delivery' &&
                            order.deliveryAddress.isNotEmpty)
                          _buildDetailRow(
                            'Address',
                            order.deliveryAddress,
                          ),
                        _buildDetailRow(
                          'Payment',
                          _displayPaymentMethod(
                            order.paymentMethod,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (isPending && isBuyingOrder)
                    _actionButton(
                      text: 'Cancel Order',
                      icon: Icons.close_rounded,
                      backgroundColor: _danger,
                      onPressed: () {
                        Navigator.pop(bottomSheetContext);
                        _cancelOrder(order);
                      },
                    ),
                  if (isPending && !isBuyingOrder)
                    Row(
                      children: [
                        Expanded(
                          child: _actionButton(
                            text: 'Reject',
                            icon: Icons.close_rounded,
                            backgroundColor: _danger,
                            onPressed: () {
                              Navigator.pop(bottomSheetContext);
                              _rejectOrder(order);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _actionButton(
                            text: 'Accept',
                            icon: Icons.check_rounded,
                            backgroundColor: _primaryGreen,
                            onPressed: () {
                              Navigator.pop(bottomSheetContext);
                              _acceptOrder(order);
                            },
                          ),
                        ),
                      ],
                    ),
                  if (isAccepted && !isBuyingOrder)
                    _actionButton(
                      text: 'Mark Completed',
                      icon: Icons.task_alt_rounded,
                      backgroundColor: _primaryGreen,
                      onPressed: () {
                        Navigator.pop(bottomSheetContext);
                        _completeOrder(order);
                      },
                    ),
                  if (isCompleted && isBuyingOrder) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: _lightGreen,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                           Icon(
                            Icons.check_circle_outline_rounded,
                            size: 22,
                            color: _primaryGreen,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                 Text(
                                  'Exchange completed',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _darkGreen,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isBuyingOrder
                                      ? 'Share your experience with the seller and help the community.'
                                      : 'Share your experience with the buyer and help the community.',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    height: 1.45,
                                    color: AppAppearance.color(0xFF596047),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 11),
                    _actionButton(
                      text: 'Write a Review',
                      icon: Icons.star_rounded,
                      backgroundColor: _gold,
                      foregroundColor: _darkGreen,
                      onPressed: () {
                        Navigator.pop(bottomSheetContext);
                        _openReview(order);
                      },
                    ),
                  ],
                  if (!isRejected && !isCancelled) ...[
                    const SizedBox(height: 10),
                    _actionButton(
                      text: isCompleted
                          ? 'View Order Timeline'
                          : 'Track Order',
                      icon: Icons.route_outlined,
                      backgroundColor: _softGreen,
                      foregroundColor: _darkGreen,
                      onPressed: () {
                        Navigator.pop(bottomSheetContext);
                        _openOrderTracking(
                          order,
                          isBuyingOrder: isBuyingOrder,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _actionButton({
    required String text,
    required IconData icon,
    required Color backgroundColor,
    required VoidCallback onPressed,
    Color? foregroundColor,
  }) {
    foregroundColor ??= AppAppearance.color(0xFFFFFFFF);
    return SizedBox(
      width: double.infinity,
      height: 51,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: 19,
        ),
        label: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          shadowColor: _darkGreen.withValues(alpha: 0.12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                if (!widget.lockTab) const CommunicationEntry(view: CommunicationView.activity),
                const SizedBox(height: 20),
                if (!widget.lockTab) _buildTabs(),
                const SizedBox(height: 18),
                Expanded(
                  child: _buildOrdersStream(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        22,
        19,
        22,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.onBack != null || Navigator.of(context).canPop())
            BackButton(color: _darkGreen, onPressed: widget.onBack),
           Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLanguage.isBangla ? 'আপনার লেনদেন' : 'YOUR TRANSACTION SPACE',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w700,
                    color: _primaryGreen,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  widget.lockTab ? (selectedTab == 0 ? (AppLanguage.isBangla ? 'আমার কেনাকাটা' : 'My purchases') : (AppLanguage.isBangla ? 'বিক্রির অর্ডার' : 'Selling orders')) : 'My orders',
                  style: TextStyle(
                    fontSize: 29,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    color: _darkGreen,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  AppLanguage.isBangla ? 'আবেদন থেকে সম্পন্ন হওয়া পর্যন্ত নজর রাখুন।' : 'Track and manage your campus orders.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: _greyText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: _lightGreen,
              borderRadius: BorderRadius.circular(19),
              boxShadow: [
                BoxShadow(
                  color: _darkGreen.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Icon(
              Icons.receipt_long_rounded,
              color: _primaryGreen,
              size: 27,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersStream() {
    final User? user = currentUser;
    final Query<Map<String, dynamic>>? query =
        _currentOrdersQuery;

    if (user == null || query == null) {
      return _buildLoginState();
    }

    return PagedQueryPanel(
      uid:user.uid,scope:'orders:$selectedTab',query:query,
      builder: (context, snapshot) {
        if (currentUser?.uid != user.uid) return _buildLoginState();
        if (snapshot.connectionState ==
                ConnectionState.waiting &&
            !snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(
              color: _primaryGreen,
            ),
          );
        }

        if (snapshot.hasError) {
          return _buildErrorState();
        }

        final docs = snapshot.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        if (docs.isEmpty) return _buildEmptyState();
        final groups = cartListingGroups(docs.map((doc) => doc.id));
        return _HiddenOrderPage(
          key: ValueKey(jsonEncode([user.uid, groups])), uid: user.uid, groups: groups,
          builder: (context, hiddenSnapshot) {
            if (currentUser?.uid != user.uid) return _buildLoginState();
            if (hiddenSnapshot.hasError) return _buildErrorState();
            final hidden = hiddenSnapshot.data;
            if (hidden == null || !hidden.confirmed) {
              return Center(child: Text(AppLanguage.isBangla ? 'অর্ডারের গোপনীয়তার তথ্য নিশ্চিত হচ্ছে।' : 'Confirming order history visibility.'));
            }
            final List<_OrderItem> orders = docs.where((document) =>
              (document.data()['buyerId'] == user.uid || document.data()['sellerId'] == user.uid) &&
              !hidden.listings.containsKey(document.id))
                .map(
                  (document) =>
                      _OrderItem.fromDocument(document),
                )
                .toList();

        orders.sort(
          (a, b) => b.sortDate.compareTo(a.sortDate),
        );

        if (orders.isEmpty) {
          return _buildEmptyState();
        }

        final int pendingCount = orders
            .where(
              (order) => order.status == 'pending',
            )
            .length;

        final int activeCount = orders
            .where(
              (order) => order.status == 'accepted',
            )
            .length;

        final int completedCount = orders
            .where(
              (order) => order.status == 'completed',
            )
            .length;

        final visibleOrders = _statusFilter == null
            ? orders
            : orders.where((o) => o.status == _statusFilter).toList();

        return RefreshIndicator(
          color: _primaryGreen,
          backgroundColor: AppAppearance.color(0xFFF8F2E8),
          onRefresh: () async {
            await Future<void>.delayed(
              const Duration(milliseconds: 400),
            );
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: _buildOrderOverview(
                  total: orders.length,
                  pending: pendingCount,
                  active: activeCount,
                  completed: completedCount,
                ),
              ),
              SliverToBoxAdapter(child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 4),
                child: Row(children: [
                  for (final entry in <(String?, String, String)>[(null,'All','সব'),('pending','Pending','অপেক্ষমাণ'),('accepted','Accepted','গৃহীত'),('completed','Completed','সম্পন্ন'),('cancelled','Cancelled','বাতিল'),('rejected','Rejected','প্রত্যাখ্যাত')])
                    Padding(padding: const EdgeInsets.only(right: 7), child: ChoiceChip(label: Text(AppLanguage.isBangla ? entry.$3 : entry.$2), selected: _statusFilter == entry.$1, onSelected: (_) => setState(() => _statusFilter = entry.$1))),
                ]),
              )),
              const SliverToBoxAdapter(
                child: SizedBox(height: 21),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                  ),
                  child: Row(
                    children: [
                      Text(
                        selectedTab == 0
                            ? 'Purchase history'
                            : 'Sales activity',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _darkGreen,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppAppearance.color(0xFFE5D4BC),
                          borderRadius:
                              BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${UiTranslations.digits(visibleOrders.length.toString())} ${UiTranslations.translate('orders')}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _darkGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 12),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  22,
                  0,
                  22,
                  125,
                ),
                sliver: SliverList.separated(
                  itemCount: visibleOrders.isEmpty ? 1 : visibleOrders.length,
                  separatorBuilder: (_, _) {
                    return const SizedBox(height: 13);
                  },
                  itemBuilder: (context, index) {
                    if (visibleOrders.isEmpty) {
                      return OrderEmptyState(
                        key: ValueKey('empty-orders-$selectedTab-$_statusFilter'),
                        selling: selectedTab != 0,
                        filtered: true,
                      );
                    }
                    return _buildAnimatedOrderCard(
                      visibleOrders[index],
                      index,
                    );
                  },
                ),
              ),
            ],
          ),
        );
          },
        );
      },
    );
  }
    Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
      ),
      child: Container(
        height: 59,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: AppAppearance.color(0xFFE7DCCB),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppAppearance.color(0xFFDCD1C1),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildTabButton(
                title: 'Buying',
                subtitle: 'My purchases',
                icon: Icons.shopping_bag_outlined,
                index: 0,
              ),
            ),
            Expanded(
              child: _buildTabButton(
                title: 'Selling',
                subtitle: 'Buyer orders',
                icon: Icons.sell_outlined,
                index: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required int index,
  }) {
    final bool selected = selectedTab == index;

    return InkWell(
      onTap: () {
        if (selectedTab == index) {
          return;
        }

        setState(() {
          selectedTab = index;
          _statusFilter = null;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected
              ? AppAppearance.color(0xFFF8F2E8)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: _darkGreen.withValues(alpha: 0.08),
                    blurRadius: 13,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: selected
                    ? _softGreen
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                size: 18,
                color: selected
                    ? _primaryGreen
                    : _greyText,
              ),
            ),
            const SizedBox(width: 7),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: selected
                        ? _darkGreen
                        : _greyText,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 8.5,
                    color: selected
                        ? _primaryGreen
                        : AppAppearance.color(0xFF918D82),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderOverview({
    required int total,
    required int pending,
    required int active,
    required int completed,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final panel = dark ? const Color(0xFF302A23) : AppAppearance.moyaCard;
    final ink = dark ? const Color(0xFFF8F2E7) : AppAppearance.moyaInk;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
          18,
          18,
          18,
          17,
        ),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppAppearance.heroShadow(dark: dark),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -28,
              top: -43,
              child: Container(
                width: 135,
                height: 135,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.05,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              right: 5,
              bottom: -27,
              child: Icon(
                Icons.swap_horiz_rounded,
                size: 105,
                color: Colors.white.withValues(
                  alpha: 0.055,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                     Expanded(
                      child: Text(
                        AppLanguage.isBangla ? 'প্রতিটি বিনিময় গুরুত্বপূর্ণ।' : 'Every exchange matters.',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF453827) : _gold,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        '${UiTranslations.digits(total.toString())} ${UiTranslations.translate('total')}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: _darkGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _buildOverviewStat(
                        value: pending,
                        label: 'Pending',
                        status: 'pending',
                        icon: Icons.schedule_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildOverviewStat(
                        value: active,
                        label: 'Active',
                        status: 'accepted',
                        icon: Icons.route_outlined,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildOverviewStat(
                        value: completed,
                        label: 'Done',
                        status: 'completed',
                        icon: Icons.task_alt_rounded,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewStat({
    required int value,
    required String label,
    required String status,
    required IconData icon,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => setState(() => _statusFilter = _statusFilter == status ? null : status),
      borderRadius: BorderRadius.circular(16),
      child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: _statusFilter == status
            ? scheme.primary.withValues(alpha: .14)
            : scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _statusFilter == status
              ? _gold
              : scheme.outlineVariant,
          width: _statusFilter == status ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 17,
            color: scheme.primary,
          ),
          const SizedBox(height: 5),
          Text(
            UiTranslations.digits(value.toString()),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            UiTranslations.translate(label),
            style: TextStyle(
              fontSize: 9,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      ),
    );
  }
    Widget _buildAnimatedOrderCard(
    _OrderItem order,
    int index,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(
        milliseconds: 380 + (index * 55).clamp(0, 350),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 15 * (1 - value)),
            child: Transform.scale(
              scale: 0.985 + (0.015 * value),
              child: child,
            ),
          ),
        );
      },
      child: _buildOrderCard(order),
    );
  }

  Widget _buildOrderCard(_OrderItem order) {
    final bool isCompleted = order.status == 'completed';
    final bool isUpdating = updatingOrderId == order.documentId;

    return Material(
      color: AppAppearance.color(0xFFF8F2E8),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: isUpdating ? null : () => _showOrderDetails(order),
        borderRadius: BorderRadius.circular(24),
        splashColor: _softGreen.withValues(alpha: 0.45),
        highlightColor: _softGreen.withValues(alpha: 0.20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppAppearance.color(0xFFDCD1C1),
            ),
            boxShadow: [
              BoxShadow(
                color: _darkGreen.withValues(alpha: 0.055),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildOrderImage(order, size: 78),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text.raw(
                                order.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.2,
                                  fontWeight: FontWeight.w800,
                                  color: _darkGreen,
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            _buildStatusBadge(order.status),
                            SafetyActions(kind: 'order', target: order.documentId),
                            if (order.status != 'pending' && order.status != 'accepted')
                              PopupMenuButton<String>(
                                tooltip: UiTranslations.translate('Order history options'),
                                icon: const Icon(Icons.more_vert, size: 19),
                                onSelected: (value) {
                                  if (value == 'hide') _hideOrder(order);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'hide', child: Text('Remove from history')),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          order.displayOrderId,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: _greyText,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Row(
                          children: [
                             Icon(
                              Icons.person_outline_rounded,
                              size: 14,
                              color: _greyText,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text.raw(
                                selectedTab == 0
                                    ? order.sellerName
                                    : order.buyerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: _greyText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                             Icon(
                              Icons.calendar_today_outlined,
                              size: 12,
                              color: _greyText,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                order.date,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  color: _greyText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppAppearance.color(0xFFE8E4D5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildCardMeta(
                        'Quantity',
                        order.quantity,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 28,
                      color: AppAppearance.color(0xFFD2C9B9),
                    ),
                    Expanded(
                      child: _buildCardMeta(
                        'Method',
                        _displayDeliveryMethod(order.deliveryMethod),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 28,
                      color: AppAppearance.color(0xFFD2C9B9),
                    ),
                    Expanded(
                      child: _buildCardMeta(
                        'Total',
                        '৳${order.totalPrice}',
                        highlight: true,
                      ),
                    ),
                  ],
                ),
              ),
              if (isCompleted && selectedTab == 0) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                     Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: _gold,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      selectedTab == 0
                          ? 'Review seller'
                          : 'Review buyer',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppAppearance.color(0xFF8C713D),
                      ),
                    ),
                    const Spacer(),
                     Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: _primaryGreen,
                    ),
                  ],
                ),
              ],
              if (isUpdating) ...[
                const SizedBox(height: 10),
                 LinearProgressIndicator(
                  minHeight: 2,
                  color: _primaryGreen,
                  backgroundColor: _softGreen,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardMeta(
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 8.5,
            color: _greyText,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: highlight ? 11.5 : 10,
            fontWeight: FontWeight.w700,
            color: highlight ? _primaryGreen : _darkGreen,
          ),
        ),
      ],
    );
  }

  Widget _buildOrderImage(
    _OrderItem order, {
    required double size,
  }) {
    if (order.imageUrl.isNotEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          boxShadow: [
            BoxShadow(
              color: _darkGreen.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Image.network(
            order.imageUrl,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) {
              return _buildOrderIcon(order, size: size);
            },
          ),
        ),
      );
    }

    return _buildOrderIcon(order, size: size);
  }

  Widget _buildOrderIcon(
    _OrderItem order, {
    required double size,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: order.backgroundColor,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppAppearance.color(0xFFDCD1C1),
        ),
      ),
      child: Icon(
        order.icon,
        size: size * 0.43,
        color: _primaryGreen,
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color background;
    Color foreground;

    switch (status.toLowerCase()) {
      case 'pending':
        background = AppAppearance.color(0xFFF2E2C4);
        foreground = AppAppearance.color(0xFF8A672D);
        break;
      case 'accepted':
        background = AppAppearance.color(0xFFD9D7C4);
        foreground = _primaryGreen;
        break;
      case 'completed':
        background = AppAppearance.color(0xFFDCE2D1);
        foreground = AppAppearance.color(0xFF4C6042);
        break;
      case 'rejected':
        background = AppAppearance.color(0xFFEBD5D0);
        foreground = AppAppearance.color(0xFF954B43);
        break;
      case 'cancelled':
        background = AppAppearance.color(0xFFE3DED4);
        foreground = _greyText;
        break;
      default:
        background = AppAppearance.color(0xFFE3DED4);
        foreground = _greyText;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _displayStatus(status),
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            UiTranslations.translate(label),
            style: TextStyle(
              fontSize: 12,
              color: _greyText,
            ),
          ),
          const SizedBox(width: 20),
          const Spacer(),
          Flexible(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _darkGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 100),
        child: OrderEmptyState(
          key: ValueKey('empty-orders-$selectedTab'),
          selling: selectedTab != 0,
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          30,
          30,
          30,
          125,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 94,
              height: 94,
              decoration: BoxDecoration(
                color: AppAppearance.color(0xFFEBD5D0),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _darkGreen.withValues(alpha: 0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(
                Icons.cloud_off_outlined,
                size: 39,
                color: AppAppearance.color(0xFF954B43),
              ),
            ),
            const SizedBox(height: 18),
             Text(
              'Unable to load orders',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: _darkGreen,
              ),
            ),
            const SizedBox(height: 7),
             Text(
              'Please check your connection and Firestore permissions.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: _greyText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          30,
          30,
          30,
          125,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 94,
              height: 94,
              decoration: BoxDecoration(
                color: _lightGreen,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _darkGreen.withValues(alpha: 0.07),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(
                Icons.person_outline_rounded,
                size: 40,
                color: _primaryGreen,
              ),
            ),
            const SizedBox(height: 18),
             Text(
              'Login required',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: _darkGreen,
              ),
            ),
            const SizedBox(height: 7),
             Text(
              'Please log in to view your marketplace orders.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: _greyText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _displayStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pending';

      case 'accepted':
        return 'Accepted';

      case 'completed':
        return 'Completed';

      case 'rejected':
        return 'Rejected';

      case 'cancelled':
        return 'Cancelled';

      default:
        if (status.trim().isEmpty) {
          return 'Pending';
        }

        return status;
    }
  }

  String _displayDeliveryMethod(String method) {
    switch (method.toLowerCase()) {
      case 'delivery':
        return 'Delivery';

      case 'pickup':
        return 'Buyer Pickup';

      default:
        return method.isEmpty
            ? 'Buyer Pickup'
            : method;
    }
  }

  String _displayPaymentMethod(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return 'Cash';

      case 'wallet':
        return 'Wastealth Wallet';

      case 'mobile':
        return 'Mobile Payment';

      default:
        return method.isEmpty
            ? 'Cash'
            : method;
    }
  }
}

class _OrderItem {
  final String documentId;
  final String orderId;
  final String listingId;

  final String title;
  final String quantity;

  final int itemPrice;
  final int deliveryFee;
  final int totalPrice;

  final String buyerId;
  final String buyerName;
  final String buyerEmail;

  final String sellerId;
  final String sellerName;

  final String status;

  final String deliveryMethod;
  final String deliveryAddress;
  final String paymentMethod;

  final String location;

  final DateTime sortDate;
  final String date;

  final String imageUrl;

  final IconData icon;
  final Color backgroundColor;

  const _OrderItem({
    required this.documentId,
    required this.orderId,
    required this.listingId,
    required this.title,
    required this.quantity,
    required this.itemPrice,
    required this.deliveryFee,
    required this.totalPrice,
    required this.buyerId,
    required this.buyerName,
    required this.buyerEmail,
    required this.sellerId,
    required this.sellerName,
    required this.status,
    required this.deliveryMethod,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.location,
    required this.sortDate,
    required this.date,
    required this.imageUrl,
    required this.icon,
    required this.backgroundColor,
  });

  String get displayOrderId {
    if (orderId.trim().isEmpty) {
      final int end =
          documentId.length > 6 ? 6 : documentId.length;

      return '#W2W-${documentId.substring(0, end).toUpperCase()}';
    }

    final String clean = orderId.trim();
    final int length = clean.length;

    final String shortId =
        length > 6 ? clean.substring(length - 6) : clean;

    return '#W2W-${shortId.toUpperCase()}';
  }

  factory _OrderItem.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data = document.data();

    final Timestamp? createdTimestamp =
        data['createdAt'] is Timestamp
            ? data['createdAt'] as Timestamp
            : null;

    final DateTime createdAt =
        createdTimestamp?.toDate() ??
            DateTime.fromMillisecondsSinceEpoch(0);

    final String title =
        (data['itemTitle'] ?? 'Marketplace Material')
            .toString();

    final String category =
        (data['category'] ?? '').toString();

    final List<String> imageUrls =
        _readImageUrls(data['imageUrls']);

    final _OrderVisual visual =
        _visualForCategory(
      category,
      title,
    );

    return _OrderItem(
      documentId: document.id,
      orderId:
          (data['orderId'] ?? document.id).toString(),
      listingId:
          (data['listingId'] ?? '').toString(),
      title: title,
      quantity:
          (data['quantity'] ?? '').toString(),
      itemPrice:
          _readInt(data['itemPrice']),
      deliveryFee:
          _readInt(data['deliveryFee']),
      totalPrice:
          _readInt(data['totalPrice']),
      buyerId:
          (data['buyerId'] ?? '').toString(),
      buyerName: _safeName(
        data['buyerName'],
        'Buyer',
      ),
      buyerEmail:
          (data['buyerEmail'] ?? '').toString(),
      sellerId:
          (data['sellerId'] ?? '').toString(),
      sellerName: _safeName(
        data['sellerName'],
        'Seller',
      ),
      status:
          (data['status'] ?? 'pending')
              .toString()
              .toLowerCase(),
      deliveryMethod:
          (data['deliveryMethod'] ?? 'pickup')
              .toString()
              .toLowerCase(),
      deliveryAddress:
          (data['deliveryAddress'] ?? '').toString(),
      paymentMethod:
          (data['paymentMethod'] ?? 'cash')
              .toString()
              .toLowerCase(),
      location:
          (data['listingLocation'] ?? '').toString(),
      sortDate: createdAt,
      date: _formatDate(createdAt),
      imageUrl:
          imageUrls.isEmpty ? '' : imageUrls.first,
      icon: visual.icon,
      backgroundColor: visual.backgroundColor,
    );
  }

  static int _readInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is double) {
      return value.round();
    }

    if (value is num) {
      return value.round();
    }

    return int.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }

  static String _safeName(
    dynamic value,
    String fallback,
  ) {
    final String text =
        value?.toString().trim() ?? '';

    return text.isEmpty ? fallback : text;
  }

  static List<String> _readImageUrls(dynamic raw) {
    if (raw is! List) {
      return <String>[];
    }

    return raw
        .map(
          (item) =>
              item?.toString().trim() ?? '',
        )
        .where(
          (url) => url.isNotEmpty,
        )
        .toList();
  }

  static String _formatDate(DateTime date) {
    if (date.millisecondsSinceEpoch == 0) {
      return 'Just now';
    }

    const List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static _OrderVisual _visualForCategory(
    String category,
    String title,
  ) {
    final String value =
        '$category $title'.toLowerCase();

    if (value.contains('plastic') ||
        value.contains('pet')) {
      return _OrderVisual(
        icon: Icons.local_drink_outlined,
        backgroundColor: AppAppearance.color(0xFFD9D7C4),
      );
    }

    if (value.contains('textile') ||
        value.contains('fabric') ||
        value.contains('cotton')) {
      return _OrderVisual(
        icon: Icons.checkroom_outlined,
        backgroundColor: AppAppearance.color(0xFFE1D8D0),
      );
    }

    if (value.contains('paper') ||
        value.contains('cardboard') ||
        value.contains('newspaper')) {
      return _OrderVisual(
        icon: Icons.description_outlined,
        backgroundColor: AppAppearance.color(0xFFE5D4BC),
      );
    }

    if (value.contains('glass')) {
      return _OrderVisual(
        icon: Icons.wine_bar_outlined,
        backgroundColor: AppAppearance.color(0xFFD9DFD5),
      );
    }

    if (value.contains('metal') ||
        value.contains('aluminium') ||
        value.contains('aluminum')) {
      return _OrderVisual(
        icon: Icons.recycling_rounded,
        backgroundColor: AppAppearance.color(0xFFE0DDD3),
      );
    }

    if (value.contains('organic') ||
        value.contains('fruit') ||
        value.contains('peel')) {
      return _OrderVisual(
        icon: Icons.eco_outlined,
        backgroundColor: AppAppearance.color(0xFFDCE2D1),
      );
    }

    if (value.contains('electronic') ||
        value.contains('e-waste')) {
      return _OrderVisual(
        icon: Icons.devices_outlined,
        backgroundColor: AppAppearance.color(0xFFE1D8D0),
      );
    }

    return _OrderVisual(
      icon: Icons.recycling_rounded,
      backgroundColor: AppAppearance.color(0xFFD9D7C4),
    );
  }
}

class _OrderVisual {
  final IconData icon;
  final Color backgroundColor;

  const _OrderVisual({
    required this.icon,
    required this.backgroundColor,
  });
}
/// Scoped to the visible order page, not the entire hidden-order history.
class _HiddenOrderPage extends StatefulWidget {
  const _HiddenOrderPage({super.key, required this.uid, required this.groups, required this.builder});
  final String uid;
  final List<List<String>> groups;
  final AsyncWidgetBuilder<CartListingBatch> builder;
  @override
  State<_HiddenOrderPage> createState() => _HiddenOrderPageState();
}
class _HiddenOrderPageState extends State<_HiddenOrderPage> {
  late final _stream = watchCartListingGroups(widget.groups, (group) => FirebaseFirestore.instance
    .collection('users').doc(widget.uid).collection('hiddenOrders')
    .where(FieldPath.documentId, whereIn: group).limit(group.length)
    .snapshots(includeMetadataChanges: true).map((snapshot) => CartListingBatch(
      {for (final doc in snapshot.docs) doc.id: doc.data()},
      confirmed: !snapshot.metadata.isFromCache && !snapshot.metadata.hasPendingWrites,
    )));
  @override
  Widget build(BuildContext context) => StreamBuilder<CartListingBatch>(stream: _stream, builder: widget.builder);
}
