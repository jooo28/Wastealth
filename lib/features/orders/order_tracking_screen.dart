import '../../core/widgets/adaptive_feed.dart';
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;
  final String itemTitle;
  final String quantity;
  final String price;
  final String otherUserName;
  final String status;
  final String orderDate;
  final bool isBuyingOrder;

  const OrderTrackingScreen({
    super.key,
    required this.orderId,
    required this.itemTitle,
    required this.quantity,
    required this.price,
    required this.otherUserName,
    required this.status,
    required this.orderDate,
    required this.isBuyingOrder,
  });

  @override
  State<OrderTrackingScreen> createState() =>
      _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen>
    with TickerProviderStateMixin {
  late Stream<DocumentSnapshot<Map<String,dynamic>>> _detailStream = _orderStream();
  Stream<DocumentSnapshot<Map<String,dynamic>>> _orderStream() => FirebaseFirestore.instance.collection('orders').doc(widget.orderId.trim()).snapshots(includeMetadataChanges: true);
  void _retryDetails() => setState(() => _detailStream = _orderStream());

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

  static Color get _danger => AppAppearance.color(0xFF9C514B);
  static Color get _dangerLight => AppAppearance.color(0xFFF1D9D3);

  late final AnimationController _entranceController;
  late final AnimationController _floatController;

  late final Animation<double> _pageFade;
  late final Animation<Offset> _pageSlide;
  late final Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2700),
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
    _entranceController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final String cleanOrderId = widget.orderId.trim();

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            _staggeredSection(
              start: 0.02,
              child: _buildTopBar(),
            ),
            Expanded(
              child: cleanOrderId.isEmpty
                  ? _buildFallbackError(
                      'Order information is missing.',
                    )
                  : StreamBuilder<
                      DocumentSnapshot<Map<String, dynamic>>>(
                      stream: _detailStream,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                          return _buildLoading();
                        }

                        if (snapshot.hasError) {
                          return _buildFallbackError(
                            _firestoreErrorMessage(
                              snapshot.error,
                            ),
                          );
                        }

                        final document = snapshot.data;

                        if (document == null ||
                            !document.exists ||
                            document.data() == null) {
                          return _buildFallbackError(
                            'This order could not be found.',
                          );
                        }

                        final _TrackingOrder order =
                            _TrackingOrder.fromDocument(
                          document,
                          fallbackItemTitle: widget.itemTitle,
                          fallbackQuantity: widget.quantity,
                          fallbackPrice: widget.price,
                          fallbackOtherUserName:
                              widget.otherUserName,
                          fallbackStatus: widget.status,
                          fallbackOrderDate: widget.orderDate,
                          isBuyingOrder: widget.isBuyingOrder,
                        );

                        final User? user =
                            FirebaseAuth.instance.currentUser;

                        if (user == null) {
                          return _buildFallbackError(
                            'Please log in to view this order.',
                          );
                        }

                        final bool belongsToUser =
                            order.buyerId == user.uid ||
                                order.sellerId == user.uid;

                        if (!belongsToUser) {
                          return _buildFallbackError(
                            'You do not have access to this order.',
                          );
                        }

                        if (document.metadata.isFromCache || document.metadata.hasPendingWrites) {
                          return CachedTransactionView(title: AppLanguage.isBangla ? 'অর্ডারের বিস্তারিত' : 'Order details', pending: document.metadata.hasPendingWrites, onRetry: _retryDetails);
                        }
                        return FadeTransition(
                          opacity: _pageFade,
                          child: SlideTransition(
                            position: _pageSlide,
                            child: _buildTrackingBody(order),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _staggeredSection({
    required double start,
    required Widget child,
  }) {
    final double end =
        (start + 0.28).clamp(0.0, 1.0);

    final Animation<double> fade = CurvedAnimation(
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
            onTap: () => Navigator.pop(context),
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
                    blurRadius: 14,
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
                  'ORDER JOURNEY',
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Track order',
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
                Icons.route_rounded,
                size: 20,
                color: _olive,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingBody(
    _TrackingOrder order,
  ) {
    return RefreshIndicator(
      color: _olive,
      backgroundColor: _surface,
      onRefresh: () async {
        await Future<void>.delayed(
          const Duration(milliseconds: 350),
        );
      },
      child: SingleChildScrollView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          20,
          10,
          20,
          38,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _staggeredSection(
              start: 0.08,
              child: _buildStatusHero(order),
            ),
            const SizedBox(height: 21),

            _staggeredSection(
              start: 0.16,
              child: _buildOrderSummary(order),
            ),

            const SizedBox(height: 28),

            _staggeredSection(
              start: 0.25,
              child: _sectionHeading(
                'Order timeline',
                order.isStopped
                    ? 'This order is no longer progressing.'
                    : 'Follow the live progress of your material exchange.',
              ),
            ),

            const SizedBox(height: 14),

            _staggeredSection(
              start: 0.31,
              child: order.isStopped
                  ? _buildStoppedTimeline(order)
                  : _buildTimeline(order),
            ),

            const SizedBox(height: 28),

            _staggeredSection(
              start: 0.43,
              child: _sectionHeading(
                'Exchange details',
                'Pickup, delivery and payment information',
              ),
            ),

            const SizedBox(height: 12),

            _staggeredSection(
              start: 0.49,
              child: _buildDeliveryCard(order),
            ),

            const SizedBox(height: 18),

            _staggeredSection(
              start: 0.58,
              child: _buildPersonCard(order),
            ),

            const SizedBox(height: 18),

            _staggeredSection(
              start: 0.66,
              child: _buildSafetyNotice(),
            ),

            const SizedBox(height: 14),

            _staggeredSection(
              start: 0.72,
              child: _buildLiveNotice(order),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeading(
    String title,
    String subtitle,
  ) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _softOlive,
            shape: BoxShape.circle,
            border: Border.all(
              color: _border,
            ),
          ),
          child: Icon(
            Icons.eco_outlined,
            size: 15,
            color: _olive,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _deepOlive,
                ),
              ),
              const SizedBox(height: 2),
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
      ],
    );
  }

  Widget _buildStatusHero(
    _TrackingOrder order,
  ) {
    final bool stopped = order.isStopped;
    final bool completed =
        order.status == 'completed';

    final IconData icon = stopped
        ? Icons.cancel_outlined
        : completed
            ? Icons.check_circle_rounded
            : order.status == 'accepted'
                ? Icons.handshake_outlined
                : Icons.schedule_rounded;

    final Color accent = stopped
        ? AppAppearance.color(0xFFF0C6C0)
        : completed
            ? _softOlive
            : _warmGold;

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
        padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          color: stopped
              ? AppAppearance.color(0xFF714742)
              : _deepOlive,
          borderRadius: BorderRadius.circular(29),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.15,
              ),
              blurRadius: 28,
              offset: const Offset(0, 11),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -32,
              bottom: -48,
              child: Icon(
                Icons.eco_outlined,
                size: 154,
                color: _surface.withValues(
                  alpha: 0.045,
                ),
              ),
            ),
            Positioned(
              right: 45,
              top: -36,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(
                    alpha: 0.06,
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 59,
                      height: 59,
                      decoration: BoxDecoration(
                        color: _surface.withValues(
                          alpha: 0.09,
                        ),
                        borderRadius:
                            BorderRadius.circular(19),
                        border: Border.all(
                          color: _surface.withValues(
                            alpha: 0.08,
                          ),
                        ),
                      ),
                      child: Icon(
                        icon,
                        size: 29,
                        color: accent,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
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
                        order.displayStatus
                            .toUpperCase(),
                        style: TextStyle(
                          fontSize: 8.5,
                          letterSpacing: 0.8,
                          fontWeight:
                              FontWeight.w800,
                          color: _surface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  _statusHeadline(order),
                  style: TextStyle(
                    fontSize: 25,
                    height: 1.03,
                    fontWeight: FontWeight.w800,
                    color: _surface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _statusDescription(order),
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.55,
                    color: AppAppearance.color(0xFFD4CFBF),
                  ),
                ),
                const SizedBox(height: 19),
                Row(
                  children: [
                    Icon(
                      Icons.tag_rounded,
                      size: 14,
                      color: accent,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        order.displayOrderId,
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight:
                              FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                    if (!stopped) ...[
                       Icon(
                        Icons.sync_rounded,
                        size: 14,
                        color: _softOlive,
                      ),
                      const SizedBox(width: 4),
                       Text(
                        'LIVE',
                        style: TextStyle(
                          fontSize: 7.5,
                          letterSpacing: 1,
                          fontWeight:
                              FontWeight.w800,
                          color: _softOlive,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _statusHeadline(
    _TrackingOrder order,
  ) {
    switch (order.status) {
      case 'pending':
        return 'Waiting for seller';
      case 'accepted':
        return 'Order accepted';
      case 'completed':
        return 'Exchange completed';
      case 'rejected':
        return 'Order rejected';
      case 'cancelled':
        return 'Order cancelled';
      default:
        return 'Order status updated';
    }
  }

  String _statusDescription(
    _TrackingOrder order,
  ) {
    switch (order.status) {
      case 'pending':
        return widget.isBuyingOrder
            ? 'Your order was placed successfully and is waiting for the seller to accept it.'
            : 'A buyer placed this order and it is waiting for your response.';

      case 'accepted':
        return widget.isBuyingOrder
            ? 'The seller accepted your order. Coordinate the pickup or delivery details before the exchange.'
            : 'You accepted this order. Prepare the material and complete the agreed handover.';

      case 'completed':
        return 'The material exchange has been marked as completed.';

      case 'rejected':
        return widget.isBuyingOrder
            ? 'The seller rejected this order, so the exchange will not continue.'
            : 'This order was rejected and is now closed.';

      case 'cancelled':
        return widget.isBuyingOrder
            ? 'You cancelled this order before it was accepted.'
            : 'The buyer cancelled this order before you accepted it.';

      default:
        return 'The latest order information is shown below.';
    }
  }

  Widget _buildOrderSummary(
    _TrackingOrder order,
  ) {
    return _PressableScale(
      onTap: () {},
      pressedScale: 0.99,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _border,
          ),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.04,
              ),
              blurRadius: 17,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 84,
                  height: 91,
                  decoration: BoxDecoration(
                    color: _softOlive,
                    borderRadius:
                        BorderRadius.circular(18),
                    border: Border.all(
                      color: _border,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        right: -12,
                        bottom: -15,
                        child: Icon(
                          Icons.eco_outlined,
                          size: 65,
                          color: _olive.withValues(
                            alpha: 0.06,
                          ),
                        ),
                      ),
                      Container(
                        width: 47,
                        height: 47,
                        decoration: BoxDecoration(
                          color: _surface.withValues(
                            alpha: 0.82,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.recycling_rounded,
                          size: 24,
                          color: _olive,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                       Text(
                        'MATERIAL',
                        style: TextStyle(
                          fontSize: 7.5,
                          letterSpacing: 1.1,
                          fontWeight:
                              FontWeight.w800,
                          color: _olive,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text.raw(
                        order.itemTitle,
                        maxLines: 2,
                        overflow:
                            TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.2,
                          fontWeight:
                              FontWeight.w800,
                          color: _deepOlive,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _localizedQuantity(order.quantity),
                        style: TextStyle(
                          fontSize: 9.5,
                          color: _mutedText,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.isBuyingOrder
                            ? '${AppLanguage.isBangla ? 'বিক্রেতা' : 'Seller'} · ${order.sellerName}'
                            : '${AppLanguage.isBangla ? 'ক্রেতা' : 'Buyer'} · ${order.buyerName}',
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          color: _mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '৳${UiTranslations.digits(order.totalPrice.toString())}',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _olive,
                  ),
                ),
              ],
            ),
             Padding(
              padding: EdgeInsets.symmetric(
                vertical: 14,
              ),
              child: Divider(
                height: 1,
                color: _border,
              ),
            ),
            _infoRow(
              'Material price',
              '৳${UiTranslations.digits(order.itemPrice.toString())}',
            ),
            if (order.deliveryFee > 0) ...[
              const SizedBox(height: 9),
              _infoRow(
                'Delivery fee',
                '৳${UiTranslations.digits(order.deliveryFee.toString())}',
              ),
            ],
            const SizedBox(height: 9),
            _infoRow(
              'Order date',
              _localizedDate(order.orderDate),
            ),
            const SizedBox(height: 9),
            _infoRow(
              'Order ID',
              order.displayOrderId,
            ),
            if (order.updatedDate.isNotEmpty) ...[
              const SizedBox(height: 9),
              _infoRow(
                'Last updated',
                _localizedDate(order.updatedDate),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTimeline(
    _TrackingOrder order,
  ) {
    final List<_TrackingStep> steps = [
      const _TrackingStep(
        title: 'Order placed',
        subtitle:
            'The marketplace order was created successfully.',
        icon: Icons.receipt_long_outlined,
      ),
      _TrackingStep(
        title: 'Seller accepted',
        subtitle: widget.isBuyingOrder
            ? 'The seller accepted your order.'
            : 'You accepted the buyer\'s order.',
        icon: Icons.handshake_outlined,
      ),
      _TrackingStep(
        title: order.deliveryMethod == 'delivery'
            ? 'Exchange in progress'
            : 'Ready for exchange',
        subtitle:
            order.deliveryMethod == 'delivery'
                ? 'Coordinate delivery and material handover details.'
                : 'Coordinate pickup and material handover details.',
        icon: order.deliveryMethod == 'delivery'
            ? Icons.local_shipping_outlined
            : Icons.storefront_outlined,
      ),
      const _TrackingStep(
        title: 'Completed',
        subtitle:
            'The material exchange has been completed.',
        icon: Icons.check_circle_outline_rounded,
      ),
    ];

    final int currentStep;

    switch (order.status) {
      case 'pending':
        currentStep = 0;
        break;
      case 'accepted':
        currentStep = 2;
        break;
      case 'completed':
        currentStep = 3;
        break;
      default:
        currentStep = 0;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(
        17,
        20,
        17,
        7,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _border,
        ),
        boxShadow: [
          BoxShadow(
            color: _deepOlive.withValues(
              alpha: 0.035,
            ),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: List.generate(
          steps.length,
          (index) {
            final bool completed =
                order.status == 'completed'
                    ? index <= currentStep
                    : index < currentStep;

            final bool current =
                order.status != 'completed' &&
                    index == currentStep;

            return _timelineStep(
              step: steps[index],
              completed: completed,
              current: current,
              last: index == steps.length - 1,
            );
          },
        ),
      ),
    );
  }

  Widget _buildStoppedTimeline(
    _TrackingOrder order,
  ) {
    final bool cancelled =
        order.status == 'cancelled';

    return Container(
      padding: const EdgeInsets.fromLTRB(
        17,
        20,
        17,
        7,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _border,
        ),
        boxShadow: [
          BoxShadow(
            color: _deepOlive.withValues(
              alpha: 0.035,
            ),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          _timelineStep(
            step: const _TrackingStep(
              title: 'Order placed',
              subtitle:
                  'The marketplace order was created successfully.',
              icon: Icons.receipt_long_outlined,
            ),
            completed: true,
            current: false,
            last: false,
          ),
          _timelineStep(
            step: _TrackingStep(
              title: cancelled
                  ? 'Order cancelled'
                  : 'Order rejected',
              subtitle: cancelled
                  ? 'The buyer cancelled the order before seller acceptance.'
                  : 'The seller rejected the order.',
              icon: cancelled
                  ? Icons.cancel_outlined
                  : Icons.block_outlined,
            ),
            completed: false,
            current: true,
            last: true,
            stopped: true,
          ),
        ],
      ),
    );
  }

  Widget _timelineStep({
    required _TrackingStep step,
    required bool completed,
    required bool current,
    required bool last,
    bool stopped = false,
  }) {
    final bool active = completed || current;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 43,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(
                    milliseconds: 280,
                  ),
                  curve: Curves.easeOutCubic,
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: stopped && current
                        ? _danger
                        : completed
                            ? _olive
                            : current
                                ? _warmGold
                                : _paleOlive,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active
                          ? Colors.transparent
                          : _border,
                    ),
                    boxShadow: current
                        ? [
                            BoxShadow(
                              color: (stopped
                                      ? _danger
                                      : _warmGold)
                                  .withValues(
                                alpha: 0.18,
                              ),
                              blurRadius: 12,
                              offset:
                                  const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    completed
                        ? Icons.check_rounded
                        : step.icon,
                    size: 18,
                    color: active
                        ? _surface
                        : _mutedText.withValues(
                            alpha: 0.60,
                          ),
                  ),
                ),
                if (!last)
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(
                        milliseconds: 280,
                      ),
                      width: 2,
                      margin:
                          const EdgeInsets.symmetric(
                        vertical: 4,
                      ),
                      color: completed
                          ? _olive
                          : _border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: 2,
                bottom: last ? 15 : 27,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          step.title,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: active
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: active
                                ? _deepOlive
                                : _mutedText
                                    .withValues(
                                    alpha: 0.65,
                                  ),
                          ),
                        ),
                      ),
                      if (current)
                        Container(
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: stopped
                                ? _dangerLight
                                : _sand.withValues(
                                    alpha: 0.72,
                                  ),
                            borderRadius:
                                BorderRadius.circular(
                              20,
                            ),
                          ),
                          child: Text(
                            stopped
                                ? 'CLOSED'
                                : 'CURRENT',
                            style: TextStyle(
                              fontSize: 7.5,
                              letterSpacing: 0.5,
                              fontWeight:
                                  FontWeight.w800,
                              color: stopped
                                  ? _danger
                                  : AppAppearance.color(0xFF806A3E),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    step.subtitle,
                    style: TextStyle(
                      fontSize: 9.5,
                      height: 1.5,
                      color: active
                          ? _mutedText
                          : _mutedText.withValues(
                              alpha: 0.62,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryCard(
    _TrackingOrder order,
  ) {
    final bool delivery =
        order.deliveryMethod == 'delivery';

    final String locationText;

    if (delivery &&
        order.deliveryAddress.isNotEmpty) {
      locationText = order.deliveryAddress;
    } else if (order.listingLocation.isNotEmpty) {
      locationText = order.listingLocation;
    } else {
      locationText = 'Location not provided';
    }

    return _PressableScale(
      onTap: () {},
      pressedScale: 0.99,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(23),
          border: Border.all(
            color: _border,
          ),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.035,
              ),
              blurRadius: 15,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 49,
                  height: 49,
                  decoration: BoxDecoration(
                    color: _softOlive,
                    borderRadius:
                        BorderRadius.circular(16),
                    border: Border.all(
                      color: _border,
                    ),
                  ),
                  child: Icon(
                    delivery
                        ? Icons
                            .local_shipping_outlined
                        : Icons.storefront_outlined,
                    color: _olive,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        delivery
                            ? 'Delivery'
                            : 'Buyer pickup',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              FontWeight.w800,
                          color: _deepOlive,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        delivery
                            ? 'Material delivery to the selected address.'
                            : 'Material collection from the pickup location.',
                        style: TextStyle(
                          fontSize: 9.5,
                          height: 1.4,
                          color: _mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
             Padding(
              padding: EdgeInsets.symmetric(
                vertical: 14,
              ),
              child: Divider(
                height: 1,
                color: _border,
              ),
            ),
            _infoRow(
              delivery
                  ? 'Delivery address'
                  : 'Pickup location',
              locationText,
            ),
            if (delivery &&
                order.listingLocation.isNotEmpty) ...[
              const SizedBox(height: 10),
              _infoRow(
                'Seller location',
                order.listingLocation,
              ),
            ],
            const SizedBox(height: 10),
            _infoRow(
              'Exchange with',
              widget.isBuyingOrder
                  ? order.sellerName
                  : order.buyerName,
            ),
            const SizedBox(height: 10),
            _infoRow(
              'Payment',
              _displayPaymentMethod(
                order.paymentMethod,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonCard(
    _TrackingOrder order,
  ) {
    final String name = widget.isBuyingOrder
        ? order.sellerName
        : order.buyerName;

    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            _floatAnimation.value * 0.25,
          ),
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: _deepOlive,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.12,
              ),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: _surface.withValues(
                  alpha: 0.09,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _surface.withValues(
                    alpha: 0.08,
                  ),
                ),
              ),
              child: Icon(
                Icons.person_outline_rounded,
                color: _warmGold,
                size: 23,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isBuyingOrder
                        ? 'SELLER'
                        : 'BUYER',
                    style: TextStyle(
                      fontSize: 7.5,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w800,
                      color: _softOlive,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name.isEmpty
                        ? widget.otherUserName
                        : name,
                    maxLines: 1,
                    overflow:
                        TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _surface,
                    ),
                  ),
                  const SizedBox(height: 3),
                   Text(
                    'Marketplace participant',
                    style: TextStyle(
                      fontSize: 9,
                      color: AppAppearance.color(0xFFD4CFBF),
                    ),
                  ),
                ],
              ),
            ),
             Icon(
              Icons.handshake_outlined,
              color: _softOlive,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyNotice() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _paleOlive,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _border,
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.health_and_safety_outlined,
            size: 21,
            color: _olive,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Safe exchange',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Confirm the material, quantity and handover details before completing an exchange. Never share passwords, PINs or OTP codes.',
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

  Widget _buildLiveNotice(
    _TrackingOrder order,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _sand.withValues(
          alpha: 0.52,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _warmGold.withValues(
            alpha: 0.22,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            order.isStopped
                ? Icons.lock_outline_rounded
                : Icons.sync_rounded,
            size: 19,
            color: AppAppearance.color(0xFF806A3E),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              order.isStopped
                  ? 'This order is closed. Its final status is synchronized with Firebase.'
                  : 'This screen is synchronized with Firebase. Status changes made from My Orders appear here automatically.',
              style: TextStyle(
                fontSize: 9.5,
                height: 1.5,
                color: AppAppearance.color(0xFF74613C),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Localize presentation only; stored Firestore values stay unchanged.
  String _localizedQuantity(String value) {
    if (!AppLanguage.isBangla) return value;
    final units = <String, String>{
      'piece': 'পিস', 'pieces': 'পিস', 'pcs': 'পিস', 'pc': 'পিস',
      'kg': 'কেজি', 'kilogram': 'কেজি', 'kilograms': 'কেজি',
      'g': 'গ্রাম', 'gram': 'গ্রাম', 'grams': 'গ্রাম',
      'litre': 'লিটার', 'litres': 'লিটার',
      'liter': 'লিটার', 'liters': 'লিটার',
      'ton': 'টন', 'tons': 'টন',
    };
    final translated = value.replaceAllMapped(
      RegExp(r'\b(pieces?|pcs?|kilograms?|kg|grams?|g|litres?|liters?|tons?)\b', caseSensitive: false),
      (match) => units[match.group(0)!.toLowerCase()] ?? match.group(0)!,
    );
    return UiTranslations.digits(translated);
  }

  String _localizedDate(String value) {
    if (!AppLanguage.isBangla) return value;
    const months = <String, String>{
      'Jan': 'জানু', 'Feb': 'ফেব্রু', 'Mar': 'মার্চ',
      'Apr': 'এপ্রিল', 'May': 'মে', 'Jun': 'জুন',
      'Jul': 'জুলাই', 'Aug': 'আগস্ট', 'Sep': 'সেপ্টে',
      'Oct': 'অক্টো', 'Nov': 'নভে', 'Dec': 'ডিসে',
    };
    var result = value;
    for (final entry in months.entries) {
      result = result.replaceAll(RegExp('\\b${entry.key}\\b'), entry.value);
    }
    result = result.replaceAll(RegExp(r'\bAM\b'), 'পূর্বাহ্ণ');
    result = result.replaceAll(RegExp(r'\bPM\b'), 'অপরাহ্ণ');
    if (result == 'Just now') result = 'এইমাত্র';
    return UiTranslations.digits(result);
  }

  Widget _infoRow(
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            color: _mutedText,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 9.8,
              fontWeight: FontWeight.w700,
              color: _text,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return Center(
      child: AnimatedBuilder(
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
          width: 68,
          height: 68,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: _border,
            ),
            boxShadow: [
              BoxShadow(
                color: _deepOlive.withValues(
                  alpha: 0.07,
                ),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: _olive,
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackError(
    String message,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 94,
              height: 94,
              decoration: BoxDecoration(
                color: _dangerLight,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _danger.withValues(
                    alpha: 0.12,
                  ),
                ),
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 42,
                color: _danger,
              ),
            ),
            const SizedBox(height: 20),
             Text(
              'Unable to track order',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _deepOlive,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.5,
                color: _mutedText,
              ),
            ),
            const SizedBox(height: 21),
            _PressableScale(
              onTap: () => Navigator.pop(context),
              child: Container(
                height: 49,
                padding: const EdgeInsets.symmetric(
                  horizontal: 19,
                ),
                decoration: BoxDecoration(
                  color: _olive,
                  borderRadius:
                      BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: _olive.withValues(
                        alpha: 0.16,
                      ),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment:
                      MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.arrow_back_rounded,
                      size: 17,
                      color: _surface,
                    ),
                    SizedBox(width: 7),
                    Text(
                      'Back to orders',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _surface,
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

  String _firestoreErrorMessage(
    Object? error,
  ) {
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'Firestore permission denied. Please make sure you are logged in with the buyer or seller account for this order.';
      }

      return error.message ??
          'Unable to load the latest order information.';
    }

    return 'Unable to load the latest order information.';
  }

  String _displayPaymentMethod(
    String method,
  ) {
    switch (method.toLowerCase()) {
      case 'cash':
        return 'Cash on Pickup / Delivery';
      case 'wallet':
        return 'Wastealth Wallet';
      case 'mobile':
        return 'Mobile Payment';
      default:
        return method.trim().isEmpty
            ? 'Cash on Pickup / Delivery'
            : method;
    }
  }
}

class _TrackingOrder {
  final String documentId;
  final String orderId;
  final String listingId;

  final String buyerId;
  final String buyerName;
  final String buyerEmail;

  final String sellerId;
  final String sellerName;

  final String itemTitle;
  final String quantity;

  final int itemPrice;
  final int deliveryFee;
  final int totalPrice;

  final String listingLocation;
  final String deliveryMethod;
  final String deliveryAddress;
  final String paymentMethod;

  final String status;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  const _TrackingOrder({
    required this.documentId,
    required this.orderId,
    required this.listingId,
    required this.buyerId,
    required this.buyerName,
    required this.buyerEmail,
    required this.sellerId,
    required this.sellerName,
    required this.itemTitle,
    required this.quantity,
    required this.itemPrice,
    required this.deliveryFee,
    required this.totalPrice,
    required this.listingLocation,
    required this.deliveryMethod,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isStopped =>
      status == 'rejected' ||
      status == 'cancelled';

  String get displayStatus {
    switch (status) {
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
        return status.trim().isEmpty
            ? 'Pending'
            : status;
    }
  }

  String get displayOrderId {
    final String source =
        orderId.trim().isNotEmpty
            ? orderId.trim()
            : documentId;

    if (source.isEmpty) {
      return '#W2W';
    }

    final String shortId = source.length > 6
        ? source.substring(
            source.length - 6,
          )
        : source;

    return '#W2W-${shortId.toUpperCase()}';
  }

  String get orderDate =>
      _formatDateTime(createdAt);

  String get updatedDate =>
      updatedAt == null
          ? ''
          : _formatDateTime(updatedAt);

  factory _TrackingOrder.fromDocument(
    DocumentSnapshot<Map<String, dynamic>>
        document, {
    required String fallbackItemTitle,
    required String fallbackQuantity,
    required String fallbackPrice,
    required String fallbackOtherUserName,
    required String fallbackStatus,
    required String fallbackOrderDate,
    required bool isBuyingOrder,
  }) {
    final Map<String, dynamic> data =
        document.data() ??
            <String, dynamic>{};

    final int fallbackPriceNumber =
        _readPriceString(
      fallbackPrice,
    );

    final DateTime? createdAt =
        _readTimestamp(data['createdAt']);

    final DateTime? updatedAt =
        _readTimestamp(data['updatedAt']);

    final String buyerName = _safeString(
      data['buyerName'],
      isBuyingOrder
          ? 'Buyer'
          : fallbackOtherUserName,
    );

    final String sellerName = _safeString(
      data['sellerName'],
      isBuyingOrder
          ? fallbackOtherUserName
          : 'Seller',
    );

    return _TrackingOrder(
      documentId: document.id,
      orderId: _safeString(
        data['orderId'],
        document.id,
      ),
      listingId: _safeString(
        data['listingId'],
        '',
      ),
      buyerId: _safeString(
        data['buyerId'],
        '',
      ),
      buyerName: buyerName,
      buyerEmail: _safeString(
        data['buyerEmail'],
        '',
      ),
      sellerId: _safeString(
        data['sellerId'],
        '',
      ),
      sellerName: sellerName,
      itemTitle: _safeString(
        data['itemTitle'],
        fallbackItemTitle,
      ),
      quantity: _safeString(
        data['quantity'],
        fallbackQuantity,
      ),
      itemPrice: _readInt(
        data['itemPrice'],
        fallback: fallbackPriceNumber,
      ),
      deliveryFee:
          _readInt(data['deliveryFee']),
      totalPrice: _readInt(
        data['totalPrice'],
        fallback: fallbackPriceNumber,
      ),
      listingLocation: _safeString(
        data['listingLocation'],
        '',
      ),
      deliveryMethod: _safeString(
        data['deliveryMethod'],
        'pickup',
      ).toLowerCase(),
      deliveryAddress: _safeString(
        data['deliveryAddress'],
        '',
      ),
      paymentMethod: _safeString(
        data['paymentMethod'],
        'cash',
      ).toLowerCase(),
      status: _safeString(
        data['status'],
        fallbackStatus,
      ).toLowerCase(),
      createdAt: createdAt ??
          _readFallbackDate(
            fallbackOrderDate,
          ),
      updatedAt: updatedAt,
    );
  }

  static String _safeString(
    dynamic value,
    String fallback,
  ) {
    final String text =
        value?.toString().trim() ?? '';

    return text.isEmpty
        ? fallback.trim()
        : text;
  }

  static int _readInt(
    dynamic value, {
    int fallback = 0,
  }) {
    if (value is int) return value;
    if (value is num) return value.round();

    return int.tryParse(
          value?.toString().trim() ?? '',
        ) ??
        fallback;
  }

  static int _readPriceString(
    String value,
  ) {
    final String cleaned = value
        .replaceAll('৳', '')
        .replaceAll(',', '')
        .trim();

    return int.tryParse(cleaned) ?? 0;
  }

  static DateTime? _readTimestamp(
    dynamic value,
  ) {
    if (value is Timestamp) {
      return value.toDate();
    }

    return null;
  }

  static DateTime? _readFallbackDate(
    String value,
  ) {
    final String text = value.trim();

    if (text.isEmpty ||
        text.toLowerCase() == 'just now') {
      return null;
    }

    const Map<String, int> months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };

    final List<String> parts =
        text.split(' ');

    if (parts.length != 3) {
      return null;
    }

    final int? day =
        int.tryParse(parts[0]);

    final int? month =
        months[parts[1].toLowerCase()];

    final int? year =
        int.tryParse(parts[2]);

    if (day == null ||
        month == null ||
        year == null) {
      return null;
    }

    return DateTime(
      year,
      month,
      day,
    );
  }

  static String _formatDateTime(
    DateTime? date,
  ) {
    if (date == null) {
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

    final int hour12 = date.hour == 0
        ? 12
        : date.hour > 12
            ? date.hour - 12
            : date.hour;

    final String minute =
        date.minute
            .toString()
            .padLeft(2, '0');

    final String period =
        date.hour >= 12 ? 'PM' : 'AM';

    return '${date.day} '
        '${months[date.month - 1]} '
        '${date.year}, '
        '$hour12:$minute $period';
  }
}

class _TrackingStep {
  final String title;
  final String subtitle;
  final IconData icon;

  const _TrackingStep({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double pressedScale;

  const _PressableScale({
    required this.child,
    required this.onTap,
    this.pressedScale = 0.97,
  });

  @override
  State<_PressableScale> createState() =>
      _PressableScaleState();
}

class _PressableScaleState
    extends State<_PressableScale> {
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
        scale: _pressed
            ? widget.pressedScale
            : 1,
        duration:
            const Duration(milliseconds: 125),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}