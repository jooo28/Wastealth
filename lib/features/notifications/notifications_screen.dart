import 'dart:async';
import '../../core/release/confirmed_bulk_action.dart';
import '../../core/release/runtime_ui_flags.dart';
import '../campus_tools/live_activity_center.dart';
import '../campus_tools/notification_activity_destination.dart';
import '../discovery/discovery_screen.dart';
// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../communication/activity_hub.dart';
import '../campus_tools/notification_order_destination.dart';
import '../../core/constants/app_appearance.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with TickerProviderStateMixin {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _warmGold => AppAppearance.color(0xFFC5A56A);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9C514B);
  static Color get _dangerLight => AppAppearance.color(0xFFF1D9D3);

  late final String? _routeUid;
  StreamSubscription<User?>? _authChanges;
  late final Stream<QuerySnapshot<Map<String, dynamic>>>? _notificationStream;
  bool _reduced = false;
  final Set<String> _readInFlight = {};
  bool _serverConfirmed = false;
  bool _owns(_AppNotification n) => _routeUid != null &&
      currentUser?.uid == _routeUid && n.userId == _routeUid;
  String selectedFilter = 'All';
  bool isBulkUpdating = false;
  String summaryFilter = 'all'; // all, updates, unread

  late final AnimationController _animationController;
  late final AnimationController _floatController;

  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _floatAnimation;

  User? get currentUser => FirebaseAuth.instance.currentUser;

  final List<String> filters = const ['All', 'Orders', 'Messages', 'Listings', 'Payments'];

  String _filterLabel(String filter) {
    if (!AppLanguage.isBangla) return filter;
    return const {'All':'সব', 'Orders':'অর্ডার', 'Messages':'বার্তা', 'Listings':'উপকরণ', 'Payments':'পেমেন্ট'}[filter] ?? filter;
  }

  Query<Map<String, dynamic>>? get _notificationQuery {
    final User? user = currentUser;

    if (user == null) return null;

    return FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.uid);
  }

  @override
  void initState() {
    super.initState();
    _routeUid = currentUser?.uid;
    _notificationStream = _notificationQuery?.snapshots(includeMetadataChanges: true);
    _authChanges = FirebaseAuth.instance.authStateChanges().listen((_) {
      if (mounted) setState(() {});
    });
    unawaited(RuntimeUiFlags.refresh());

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(
        0,
        0.85,
        curve: Curves.easeOutCubic,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.035),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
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

  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final media = MediaQuery.of(context);
    _reduced = media.disableAnimations || media.accessibleNavigation;
    if (_reduced) {
      _animationController.stop();
      _animationController.value = 1;
      _floatController.stop();
      _floatController.value = .5;
    } else {
      if (!_animationController.isCompleted) _animationController.forward();
      if (!_floatController.isAnimating) _floatController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _authChanges?.cancel();
    _animationController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _deepOlive,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  Future<void> _markAsRead(_AppNotification notification) async {
    if (notification.isRead || !_owns(notification) || !_serverConfirmed ||
        !_readInFlight.add(notification.documentId)) {
      return;
    }
    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('notifications').doc(notification.documentId);
      await db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!_owns(notification) || snap.data()?['userId'] != _routeUid) {
          throw StateError('Notification unavailable');
        }
        if (snap.data()?['isRead'] != true) {
          tx.update(ref, {'isRead': true, 'updatedAt': FieldValue.serverTimestamp()});
        }
      });
    } catch (_) {
      _showMessage(AppLanguage.isBangla ? 'পঠিত চিহ্ন নিশ্চিত করা যায়নি।' : 'Unable to confirm read status.');
    } finally {
      _readInFlight.remove(notification.documentId);
    }
  }

  Future<void> _deleteNotification(
    _AppNotification notification,
  ) async {
    if (!_owns(notification) || !_serverConfirmed) return;
    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('notifications').doc(notification.documentId);
      await db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!_owns(notification) || snap.data()?['userId'] != _routeUid) {
          throw StateError('Notification unavailable');
        }
        tx.delete(ref);
      });

      _showMessage(AppLanguage.isBangla ? 'নোটিফিকেশন মুছে ফেলা হয়েছে।' : 'Notification removed.');
    } on FirebaseException catch (e) {
      _showMessage(
        e.code == 'permission-denied'
            ? (AppLanguage.isBangla ? 'নোটিফিকেশন মুছতে অনুমতি নেই।' : 'Permission denied while deleting notification.')
            : (AppLanguage.isBangla ? 'নোটিফিকেশন মুছে ফেলা যায়নি।' : 'Unable to delete notification.'),
      );
    } catch (_) {
      _showMessage(AppLanguage.isBangla ? 'নোটিফিকেশন মোছা নিশ্চিত করা যায়নি।' : 'Unable to confirm deletion.');
    }
  }

  Future<void> _markAllAsRead(List<_AppNotification> notifications) =>
      _bulkChange(notifications.where((n) => !n.isRead).toList(), clear: false);

  Future<void> _clearAll(List<_AppNotification> notifications) =>
      _bulkChange(notifications, clear: true);

  Future<void> _bulkChange(List<_AppNotification> notifications,
      {required bool clear}) async {
    if (isBulkUpdating || !_serverConfirmed || !notifications.every(_owns)) {
      return;
    }
    if (notifications.isEmpty) {
      _showMessage(clear
          ? (AppLanguage.isBangla ? 'মুছে ফেলার মতো কোনো নোটিফিকেশন নেই।' : 'There are no notifications to clear.')
          : (AppLanguage.isBangla ? 'সব নোটিফিকেশন ইতিমধ্যে পড়া হয়েছে।' : 'All notifications are already read.'));
      return;
    }
    setState(() => isBulkUpdating = true);
    try {
      final db = FirebaseFirestore.instance;
      bool sameAccount() => mounted && _routeUid != null && currentUser?.uid == _routeUid;
      final result = await runConfirmedBulk<_AppNotification>(
        items: notifications,
        canContinue: sameAccount,
        commit: (chunk) async {
          await db.runTransaction((tx) async {
            // Firestore transactions require all reads before writes, and fail
            // offline instead of queuing a destructive batch for a later session.
            final records = <DocumentSnapshot<Map<String, dynamic>>>[];
            for (final notification in chunk) {
              if (!sameAccount() || !_owns(notification)) {
                throw StateError('Account changed');
              }
              final ref = db.collection('notifications').doc(notification.documentId);
              final record = await tx.get(ref);
              if (record.exists && record.data()?['userId'] != _routeUid) {
                throw StateError('Notification unavailable');
              }
              records.add(record);
            }
            if (!sameAccount()) {
              throw StateError('Account changed');
            }
            for (final record in records) {
              if (!record.exists) continue;
              if (clear) {
                tx.delete(record.reference);
              } else if (record.data()?['isRead'] == false) {
                tx.update(record.reference, {'isRead': true, 'updatedAt': FieldValue.serverTimestamp()});
              } else if (record.data()?['isRead'] != true) {
                throw StateError('Unexpected read status');
              }
            }
          });
        },
      );
      if (!sameAccount()) return;
      if (result.complete) {
        if (clear) setState(() => selectedFilter = 'All');
        _showMessage(clear
            ? (AppLanguage.isBangla ? 'নির্বাচিত নোটিফিকেশন মুছে ফেলা হয়েছে।' : 'Selected notifications cleared.')
            : (AppLanguage.isBangla ? 'নির্বাচিত নোটিফিকেশন পঠিত হয়েছে।' : 'Selected notifications marked as read.'));
      } else {
        _showMessage(AppLanguage.isBangla
            ? 'নিশ্চিত হয়েছে ${result.confirmed}/${result.total}। বাকিগুলো হালনাগাদ করে দেখুন।'
            : 'Confirmed ${result.confirmed}/${result.total}. Refresh to check the remaining items.');
      }
    } catch (_) {
      if (mounted && currentUser?.uid == _routeUid) {
        _showMessage(AppLanguage.isBangla ? 'পরিবর্তন নিশ্চিত করা যায়নি।' : 'Unable to confirm changes.');
      }
    } finally {
      if (mounted) setState(() => isBulkUpdating = false);
    }
  }

  void _confirmClearAll(
    List<_AppNotification> notifications,
  ) {
    if (notifications.isEmpty) {
      _showMessage(
        (AppLanguage.isBangla ? 'মুছে ফেলার মতো কোনো নোটিফিকেশন নেই।' : 'There are no notifications to clear.'),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _background,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          icon: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _dangerLight,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.delete_sweep_outlined,
              color: _danger,
              size: 28,
            ),
          ),
          title: Text(
            (AppLanguage.isBangla ? 'সব নোটিফিকেশন মুছবেন?' : 'Clear notifications?'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _deepOlive,
            ),
          ),
          content: Text(
            (AppLanguage.isBangla ? 'এতে বর্তমানে লোড হওয়া নোটিফিকেশনগুলো স্থায়ীভাবে মুছে যাবে। পরে আসা নোটিফিকেশন থাকবে।' : 'This permanently removes the currently loaded notifications. New arrivals are not included.'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.55,
              color: _mutedText,
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(
                (AppLanguage.isBangla ? 'রেখে দিন' : 'Keep them'),
                style: TextStyle(
                  color: _mutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _clearAll(notifications);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _danger,
                foregroundColor: _surface,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                (AppLanguage.isBangla ? 'সব মুছুন' : 'Clear all'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showMoreOptions(
    List<_AppNotification> notifications,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            22,
            12,
            22,
            28,
          ),
          decoration: BoxDecoration(
            color: _background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(32),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _bottomSheetHandle(),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            (AppLanguage.isBangla ? 'নোটিফিকেশন নিয়ন্ত্রণ' : 'Notification controls'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _deepOlive,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            (AppLanguage.isBangla ? 'মার্কেটপ্লেসের কার্যক্রম পরিচালনা করুন' : 'Manage your marketplace activity'),
                            style: TextStyle(
                              fontSize: 10,
                              color: _mutedText,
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
                            _floatAnimation.value * 0.35,
                          ),
                          child: child,
                        );
                      },
                      child: Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          color: _softOlive,
                          borderRadius:
                              BorderRadius.circular(14),
                          border: Border.all(
                            color: _border,
                          ),
                        ),
                        child: Icon(
                          Icons.tune_rounded,
                          color: _olive,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                _buildOptionTile(
                  icon: Icons.done_all_rounded,
                  title: (AppLanguage.isBangla ? 'সব নোটিফিকেশন পঠিত করুন' : 'Mark all as read'),
                  subtitle:
                      (AppLanguage.isBangla ? 'সব নোটিফিকেশনের অপঠিত অবস্থা সরান' : 'Clear the unread status from every update'),
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _markAllAsRead(notifications);
                  },
                ),
                _buildOptionTile(
                  icon: Icons.delete_sweep_outlined,
                  title: (AppLanguage.isBangla ? 'সব নোটিফিকেশন মুছে ফেলুন' : 'Clear all notifications'),
                  subtitle:
                      (AppLanguage.isBangla ? 'নোটিফিকেশনের ইতিহাস স্থায়ীভাবে মুছে ফেলুন' : 'Permanently remove your notification history'),
                  danger: true,
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _confirmClearAll(notifications);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showNotificationDetails(
    _AppNotification notification,
  ) {
    if (!_owns(notification) || !_serverConfirmed) return;
    _markAsRead(notification);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            22,
            12,
            22,
            28,
          ),
          decoration: BoxDecoration(
            color: _background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(32),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Center(
                    child: _bottomSheetHandle(),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      _buildNotificationIcon(
                        notification,
                        size: 61,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _sand,
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: Text(
                                AppLanguage.isBangla
                                    ? UiTranslations.translate(notification.category)
                                    : notification.category.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 7,
                                  letterSpacing: 1,
                                  fontWeight:
                                      FontWeight.w800,
                                  color: _deepOlive,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              notification.localizedTitle,
                              style: TextStyle(
                                fontSize: 18,
                                height: 1.2,
                                fontWeight:
                                    FontWeight.w800,
                                color: _deepOlive,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              notification.time,
                              style: TextStyle(
                                fontSize: 9.5,
                                color: _mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 21),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius:
                          BorderRadius.circular(20),
                      border: Border.all(
                        color: _border,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _deepOlive.withValues(
                            alpha: 0.04,
                          ),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Text(
                      notification.localizedMessage,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.6,
                        color: _deepOlive,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _paleOlive,
                      borderRadius:
                          BorderRadius.circular(18),
                      border: Border.all(
                        color: _border,
                      ),
                    ),
                    child: Row(
                      children: [
                         Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: _olive,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            notification.orderId.isEmpty
                                ? (AppLanguage.isBangla ? '${UiTranslations.translate(notification.category)} নোটিফিকেশন' : '${notification.category} notification')
                                : (AppLanguage.isBangla ? 'অর্ডার ${notification.displayOrderId}' : 'Order ${notification.displayOrderId}'),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: _olive,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if(NotificationOrderDestination.validId(notification.orderId)) ...[
                    FilledButton.icon(onPressed: () {
                      if(FirebaseAuth.instance.currentUser?.uid!=notification.userId)return;
                      Navigator.pop(bottomSheetContext);
                      Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>NotificationOrderDestination(orderId:notification.orderId,recipient:notification.userId)));
                    },icon:const Icon(Icons.receipt_long_outlined),label:Text.raw(AppLanguage.isBangla?'অর্ডার খুলুন':'Open order')),
                    const SizedBox(height: 12),
                  ],
                  if (!NotificationOrderDestination.validId(notification.orderId) && notification.activityTarget != null) ...[
                    FilledButton.icon(onPressed: () {
                      if (FirebaseAuth.instance.currentUser?.uid != notification.userId) return;
                      final target = notification.activityTarget;
                      if (target == null) return;
                      Navigator.pop(bottomSheetContext);
                      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => NotificationActivityDestination(target: target, recipient: notification.userId)));
                    },icon:const Icon(Icons.open_in_new),label:Text.raw(AppLanguage.isBangla?'কার্যক্রম খুলুন':'Open activity')),
                    const SizedBox(height: 12),
                  ],
                  if (!NotificationOrderDestination.validId(notification.orderId) && notification.activityTarget == null && ['loan_due','loan_overdue','campus_activity','campus_sos'].contains(notification.eventType)) ...[
                    FilledButton.icon(onPressed: () {
                      if (FirebaseAuth.instance.currentUser?.uid != notification.userId) return;
                      final group = switch(notification.eventType) {
                        'loan_due' || 'loan_overdue' => ActivityGroup.loans,
                        'campus_sos' => ActivityGroup.sos,
                        _ => ActivityGroup.orders,
                      };
                      Navigator.pop(bottomSheetContext);
                      Navigator.of(context).push<void>(MaterialPageRoute(builder:(_)=>notification.eventType=='campus_sos'?const CampusSosScreen():LiveActivityCenter(initialGroup:group)));
                    },icon:const Icon(Icons.history),label:Text.raw(AppLanguage.isBangla?'কার্যক্রম দেখুন':'View activity')),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: _PressableScale(
                      onTap: () {
                        Navigator.pop(bottomSheetContext);
                        _confirmDeleteNotification(notification);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: _dangerLight,
                          borderRadius:
                              BorderRadius.circular(16),
                          border: Border.all(
                            color: _danger.withValues(
                              alpha: 0.18,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: _danger,
                            ),
                            SizedBox(width: 8),
                            Text(
                              (AppLanguage.isBangla ? 'নোটিফিকেশন মুছুন' : 'Delete notification'),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight:
                                    FontWeight.w700,
                                color: _danger,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showNotificationActions(
    _AppNotification notification,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            22,
            12,
            22,
            28,
          ),
          decoration: BoxDecoration(
            color: _background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(32),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _bottomSheetHandle(),
                const SizedBox(height: 20),
                if (!notification.isRead)
                  _buildOptionTile(
                    icon: Icons.done_rounded,
                    title: AppLanguage.isBangla ? 'পঠিত হিসেবে চিহ্নিত করুন' : 'Mark as read',
                    subtitle: AppLanguage.isBangla ? 'অপঠিত চিহ্ন সরিয়ে দিন' : 'Remove the unread indicator',
                    onTap: () {
                      Navigator.pop(bottomSheetContext);
                      _markAsRead(notification);
                    },
                  ),
                _buildOptionTile(
                  icon: Icons.delete_outline_rounded,
                  title: (AppLanguage.isBangla ? 'নোটিফিকেশন মুছুন' : 'Delete notification'),
                  subtitle: AppLanguage.isBangla ? 'এই নোটিফিকেশনটি স্থায়ীভাবে সরান' : 'Remove this update permanently',
                  danger: true,
                  onTap: () {
                    Navigator.pop(bottomSheetContext);
                    _confirmDeleteNotification(notification);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteNotification(_AppNotification notification) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLanguage.isBangla ? 'নোটিফিকেশন মুছে ফেলবেন?' : 'Delete notification?'),
        content: Text(AppLanguage.isBangla
            ? 'এই নোটিফিকেশনটি শুধু আপনার তালিকা থেকে মুছে যাবে।'
            : 'This notification will be removed from your list.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(AppLanguage.isBangla ? 'বাতিল' : 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(AppLanguage.isBangla ? 'মুছুন' : 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _deleteNotification(notification);
    }
  }

  Widget _staggeredSection({
    required double start,
    required Widget child,
  }) {
    final double end =
        (start + 0.30).clamp(0.0, 1.0);

    final Animation<double> fade = CurvedAnimation(
      parent: _animationController,
      curve: Interval(
        start,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    final Animation<Offset> slide =
        Tween<Offset>(
      begin: const Offset(0, 0.07),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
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

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final User? user = currentUser;

    final Query<Map<String, dynamic>>? query =
        _notificationQuery;

    if (user == null || query == null || user.uid != _routeUid) {
      _serverConfirmed = false;
      return _buildLoginScreen();
    }

    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _notificationStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
                ConnectionState.waiting &&
            !snapshot.hasData) {
          return _buildLoadingScreen();
        }

        if (snapshot.hasError) {
          _serverConfirmed = false;
          return _buildErrorScreen();
        }

        _serverConfirmed = snapshot.data != null && !snapshot.data!.metadata.isFromCache &&
            !snapshot.data!.metadata.hasPendingWrites;
        final List<_AppNotification> notifications =
            (snapshot.data?.docs ??
                    <QueryDocumentSnapshot<
                        Map<String, dynamic>>>[])
                .map(_AppNotification.fromDocument)
                .where(_owns)
                .toList();

        notifications.sort(
          (a, b) =>
              b.sortDate.compareTo(a.sortDate),
        );

        final List<_AppNotification> categoryNotifications = notifications.where((notification) {
          final category = notification.category.trim().toLowerCase();
          final wanted = selectedFilter.toLowerCase();
          final matchesCategory = selectedFilter == 'All' ||
              category == wanted ||
              (wanted == 'messages' && category == 'message') ||
              (wanted == 'listings' && category == 'listing') ||
              (wanted == 'payments' && category == 'payment') ||
              (wanted == 'orders' && category == 'order');
          return matchesCategory;
        }).toList();
        final List<_AppNotification> visibleNotifications = categoryNotifications
            .where((notification) => summaryFilter != 'unread' || !notification.isRead)
            .take(summaryFilter == 'updates' ? 10 : notifications.length)
            .toList();

        final int unreadCount = notifications
            .where(
              (notification) =>
                  !notification.isRead,
            )
            .length;

        return Scaffold(
          backgroundColor: _background,
          body: SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Column(
                  children: [
                    _staggeredSection(
                      start: 0.02,
                      child:
                          _buildTopBar(notifications),
                    ),
                    const CommunicationEntry(view: CommunicationView.updates),
                    if (!_serverConfirmed) Padding(padding: const EdgeInsets.all(8), child: Text(
                      AppLanguage.isBangla ? 'হালনাগাদ না হওয়া পর্যন্ত পরিবর্তন করা যাবে না।' : 'Changes are unavailable until information updates.',
                      textAlign: TextAlign.center)),
                    if (notifications.isNotEmpty) ...[
                      _staggeredSection(
                        start: 0.08,
                        child: _buildHero(
                          notifications.length,
                          unreadCount,
                          notifications,
                        ),
                      ),
                      const SizedBox(height: 15),
                      _staggeredSection(
                        start: 0.15,
                        child: _buildFilters(),
                      ),
                      const SizedBox(height: 13),
                    ] else
                      const SizedBox(height: 8),
                    AnimatedSwitcher(
                      duration:
                          const Duration(milliseconds: 250),
                      child: isBulkUpdating
                          ?  LinearProgressIndicator(
                              key: ValueKey('bulk'),
                              minHeight: 2,
                              color: _olive,
                              backgroundColor:
                                  _softOlive,
                            )
                          : const SizedBox(
                              key: ValueKey('idle'),
                              height: 2,
                            ),
                    ),
                    Expanded(
                      child: notifications.isEmpty
                          ? _buildEmptyState()
                          : visibleNotifications.isEmpty
                              ? _buildNoFilterResults()
                              : _buildNotificationList(
                                  visibleNotifications,
                                ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(
    List<_AppNotification> notifications,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        14,
        12,
        14,
        7,
      ),
      child: Row(
        children: [
          _PressableScale(
            onTap: () {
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
                      alpha: 0.045,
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
                  (AppLanguage.isBangla ? 'কার্যক্রম কেন্দ্র' : 'ACTIVITY CENTER'),
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w800,
                    color: _olive,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  (AppLanguage.isBangla ? 'নোটিফিকেশন' : 'Notifications'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
              ],
            ),
          ),
          _PressableScale(
            onTap: isBulkUpdating
                ? () {}
                : () {
                    _showMoreOptions(
                      notifications,
                    );
                  },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _softOlive,
                borderRadius:
                    BorderRadius.circular(14),
                border: Border.all(
                  color: _border,
                ),
              ),
              child: Icon(
                Icons.more_horiz_rounded,
                color: _olive,
                size: 21,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(
    int totalCount,
    int unreadCount,
    List<_AppNotification> notifications,
  ) {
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
        margin: const EdgeInsets.fromLTRB(
          18,
          10,
          18,
          0,
        ),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _deepOlive,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.16,
              ),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -27,
              bottom: -45,
              child: Icon(
                Icons.notifications_none_rounded,
                size: 145,
                color: _surface.withValues(
                  alpha: 0.045,
                ),
              ),
            ),
            Positioned(
              top: -45,
              right: 58,
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: _warmGold.withValues(
                    alpha: 0.055,
                  ),
                  shape: BoxShape.circle,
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
                            alpha: 0.05,
                          ),
                        ),
                      ),
                      child: Text(
                        (AppLanguage.isBangla ? 'মার্কেটপ্লেস আপডেট' : 'MARKETPLACE PULSE'),
                        style: TextStyle(
                          fontSize: 7,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w800,
                          color: _warmGold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: _surface.withValues(
                          alpha: 0.09,
                        ),
                        borderRadius:
                            BorderRadius.circular(13),
                      ),
                      child: Icon(
                        Icons
                            .notifications_active_outlined,
                        size: 19,
                        color: _surface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                Text(
                  unreadCount == 0
                      ? (AppLanguage.isBangla ? 'সব আপডেট\nদেখা হয়েছে।' : 'You are all\ncaught up.')
                      : (AppLanguage.isBangla ? 'প্রতিটি বিনিময়ের\nখবর রাখুন।' : 'Stay close to\nevery exchange.'),
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.08,
                    fontWeight: FontWeight.w800,
                    color: _surface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  unreadCount == 0
                      ? (AppLanguage.isBangla ? 'কোনো অপঠিত আপডেট নেই।' : 'No unread marketplace updates are waiting for you.')
                      : (AppLanguage.isBangla ? '${_bnDigits('$unreadCount')}টি অপঠিত আপডেট রয়েছে।' : '$unreadCount unread update${unreadCount == 1 ? '' : 's'} waiting for your attention.'),
                  style: TextStyle(
                    fontSize: 9.7,
                    height: 1.5,
                    color: _surface.withValues(
                      alpha: 0.72,
                    ),
                  ),
                ),
                const SizedBox(height: 17),
                Row(
                  children: [
                    _heroStat(
                      _bnDigits('${totalCount < 10 ? totalCount : 10}'),
                      AppLanguage.isBangla ? 'সর্বশেষ ১০ আপডেট' : 'Latest 10',
                      onTap: () => setState(() => summaryFilter = summaryFilter == 'updates' ? 'all' : 'updates'),
                      selected: summaryFilter == 'updates',
                    ),
                    Container(
                      width: 1,
                      height: 29,
                      margin:
                          const EdgeInsets.symmetric(
                        horizontal: 18,
                      ),
                      color: _surface.withValues(
                        alpha: 0.13,
                      ),
                    ),
                    _heroStat(
                      _bnDigits('$unreadCount'),
                      AppLanguage.isBangla ? 'অপঠিত' : 'Unread',
                      onTap: () => setState(() => summaryFilter = summaryFilter == 'unread' ? 'all' : 'unread'),
                      selected: summaryFilter == 'unread',
                    ),
                    const Spacer(),
                    if (unreadCount > 0)
                      _PressableScale(
                        onTap: isBulkUpdating
                            ? () {}
                            : () {
                                _markAllAsRead(
                                  notifications,
                                );
                              },
                        child: Container(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _surface.withValues(
                              alpha: 0.10,
                            ),
                            borderRadius:
                                BorderRadius.circular(30),
                            border: Border.all(
                              color: _surface.withValues(
                                alpha: 0.05,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.done_all_rounded,
                                size: 13,
                                color: _softOlive,
                              ),
                              SizedBox(width: 5),
                              Text(
                                (AppLanguage.isBangla ? 'পড়া হয়েছে চিহ্নিত করুন' : 'Mark read'),
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight:
                                      FontWeight.w700,
                                  color: _softOlive,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: _softOlive,
                          ),
                          SizedBox(width: 5),
                          Text(
                            (AppLanguage.isBangla ? 'সব দেখা হয়েছে' : 'Caught up'),
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight:
                                  FontWeight.w600,
                              color: _softOlive,
                            ),
                          ),
                        ],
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

  String _bnDigits(String value) => AppLanguage.isBangla
      ? value.replaceAllMapped(RegExp(r'[0-9]'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m.group(0)!)])
      : value;

  Widget _heroStat(
    String value,
    String label, {
    VoidCallback? onTap,
    bool selected = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? _surface.withValues(alpha: 0.19) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? _warmGold : Colors.transparent),
        ),
        child: Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _surface,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          style: TextStyle(
            fontSize: 8.5,
            color: _surface.withValues(
              alpha: 0.65,
            ),
          ),
        ),
      ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
        ),
        itemCount: filters.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final String filter = filters[index];

          final bool selected =
              selectedFilter == filter;

          return _PressableScale(
            pressedScale: 0.95,
            onTap: () {
              setState(() {
                selectedFilter = filter;
              });
            },
            child: AnimatedContainer(
              duration:
                  const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? _olive
                    : _surface,
                borderRadius:
                    BorderRadius.circular(30),
                border: Border.all(
                  color: selected
                      ? _olive
                      : _border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _deepOlive.withValues(
                      alpha:
                          selected ? 0.10 : 0.025,
                    ),
                    blurRadius: selected ? 12 : 7,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: AnimatedDefaultTextStyle(
                duration:
                    const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? _surface
                      : _mutedText,
                ),
                child: Text(_filterLabel(filter)),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNotificationList(
    List<_AppNotification> notifications,
  ) {
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        18,
        3,
        18,
        34,
      ),
      itemCount: notifications.length,
      separatorBuilder: (_, _) =>
          const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final notification = notifications[index];
        final card = _reduced ? _buildNotificationCard(notification) :
            _buildAnimatedNotification(notification, index);
        return ValueListenableBuilder<RuntimeUiFlags>(
          valueListenable: RuntimeUiFlags.current,
          builder: (context, flags, child) {
            if (!flags.notificationSwipe || !_serverConfirmed || notification.isRead || !_owns(notification)) return child!;
            return Dismissible(
              key: ValueKey('notification-swipe-${notification.documentId}'),
              direction: DismissDirection.startToEnd,
              background: Container(color: Theme.of(context).colorScheme.primaryContainer,
                alignment: AlignmentDirectional.centerStart, padding: const EdgeInsets.all(16),
                child: Icon(Icons.done_rounded, color: Theme.of(context).colorScheme.onPrimaryContainer)),
              confirmDismiss: (_) async {
                await _markAsRead(notification);
                return false; // Never remove the notification from history.
              }, child: child!,
            );
          }, child: card,
        );
      },
    );
  }

  Widget _buildAnimatedNotification(
    _AppNotification notification,
    int index,
  ) {
    final double start =
        (index * 0.045).clamp(0.0, 0.55);

    final Animation<double> animation =
        CurvedAnimation(
      parent: _animationController,
      curve: Interval(
        start,
        1,
        curve: Curves.easeOutCubic,
      ),
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.025, 0.08),
          end: Offset.zero,
        ).animate(animation),
        child: TweenAnimationBuilder<double>(
          key: ValueKey(
            '${notification.documentId}_${notification.isRead}',
          ),
          tween: Tween<double>(
            begin: 0.985,
            end: 1,
          ),
          duration:
              const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          builder: (context, scale, child) {
            return Transform.scale(
              scale: scale,
              child: child,
            );
          },
          child: _buildNotificationCard(
            notification,
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
    _AppNotification notification,
  ) {
    final Color cardColor = notification.isRead
        ? _surface
        : _paleOlive;

    return _PressableScale(
      pressedScale: 0.985,
      onTap: () {
        _showNotificationDetails(
          notification,
        );
      },
      onLongPress: () {
        _showNotificationActions(
          notification,
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: notification.isRead
                ? _border
                : _olive.withValues(
                    alpha: 0.25,
                  ),
          ),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha:
                    notification.isRead ? 0.035 : 0.07,
              ),
              blurRadius:
                  notification.isRead ? 12 : 17,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            _buildNotificationIcon(
              notification,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          notification.localizedTitle,
                          maxLines: 2,
                          overflow:
                              TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.25,
                            fontWeight:
                                notification.isRead
                                    ? FontWeight.w700
                                    : FontWeight.w800,
                            color: _deepOlive,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.more_vert_rounded, size: 20),
                        tooltip: AppLanguage.isBangla ? 'আরও অপশন' : 'More options',
                        color: _olive,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                        onPressed: () => _showNotificationActions(notification),
                      ),
                      if (!notification.isRead) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 8,
                          height: 8,
                          margin:
                              const EdgeInsets.only(
                            top: 4,
                          ),
                          decoration:
                               BoxDecoration(
                            color: _olive,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    notification.localizedMessage,
                    maxLines: 2,
                    overflow:
                        TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.45,
                      color: _mutedText,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Container(
                        constraints:
                            const BoxConstraints(
                          maxWidth: 95,
                        ),
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _sand,
                          borderRadius:
                              BorderRadius.circular(20),
                        ),
                        child: Text(
                          notification.category,
                          maxLines: 1,
                          overflow:
                              TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight:
                                FontWeight.w700,
                            color: _deepOlive,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        notification.time,
                        style: TextStyle(
                          fontSize: 8.5,
                          color: _mutedText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationIcon(
    _AppNotification notification, {
    double size = 49,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: notification.backgroundColor,
        borderRadius:
            BorderRadius.circular(size * 0.31),
        border: Border.all(
          color: notification.iconColor.withValues(
            alpha: 0.08,
          ),
        ),
      ),
      child: Icon(
        notification.icon,
        size: size * 0.44,
        color: notification.iconColor,
      ),
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 8,
      ),
      child: _PressableScale(
        onTap: onTap,
        pressedScale: 0.985,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: danger
                ? _dangerLight.withValues(
                    alpha: 0.62,
                  )
                : _surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: danger
                  ? _danger.withValues(
                      alpha: 0.13,
                    )
                  : _border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: danger
                      ? _dangerLight
                      : _softOlive,
                  borderRadius:
                      BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color:
                      danger ? _danger : _olive,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: danger
                            ? _danger
                            : _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 8.8,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: danger
                    ? _danger.withValues(
                        alpha: 0.65,
                      )
                    : _mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomSheetHandle() {
    return Container(
      width: 42,
      height: 4,
      decoration: BoxDecoration(
        color: _border,
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(34),
        child: _staggeredSection(
          start: 0.15,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _floatAnimation,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(
                      0,
                      _floatAnimation.value * 0.6,
                    ),
                    child: child,
                  );
                },
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    color: _softOlive,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _border,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _deepOlive.withValues(
                          alpha: 0.05,
                        ),
                        blurRadius: 18,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.notifications_none_rounded,
                    size: 42,
                    color: _olive,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                (AppLanguage.isBangla ? 'আপাতত কোনো নোটিফিকেশন নেই' : 'Quiet for now'),
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: _deepOlive,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                (AppLanguage.isBangla ? 'অর্ডার ও মার্কেটপ্লেসের নতুন কার্যক্রমের খবর এখানে দেখা যাবে।' : 'Order updates and marketplace activity will appear here when something happens.'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.55,
                  color: _mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoFilterResults() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _floatAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(
                    0,
                    _floatAnimation.value * 0.5,
                  ),
                  child: child,
                );
              },
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: _softOlive,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _border,
                  ),
                ),
                child: Icon(
                  Icons.filter_alt_off_outlined,
                  color: _olive,
                  size: 34,
                ),
              ),
            ),
            const SizedBox(height: 17),
            Text(
              (AppLanguage.isBangla ? 'এই ক্যাটাগরিতে কোনো আপডেট নেই' : 'No $selectedFilter updates'),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: _deepOlive,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              (AppLanguage.isBangla ? 'এই ক্যাটাগরিতে এখনো কোনো নোটিফিকেশন নেই।' : 'There are no notifications in this category yet.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                color: _mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginScreen() {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: _buildStandaloneState(
          icon: Icons.lock_outline_rounded,
          title: 'Login required',
          message:
              'Please log in to view your marketplace notifications.',
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: _buildStandaloneState(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load notifications',
          message:
              'Please check your connection and Firestore permissions, then try again.',
          danger: true,
        ),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _floatAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(
                  0,
                  _floatAnimation.value * 0.5,
                ),
                child: child,
              );
            },
            child: Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(18),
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
                    blurRadius: 17,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: CircularProgressIndicator(
                color: _olive,
                strokeWidth: 2.4,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStandaloneState({
    required IconData icon,
    required String title,
    required String message,
    bool danger = false,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(34),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: danger
                        ? _dangerLight
                        : _softOlive,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: danger
                          ? _danger.withValues(
                              alpha: 0.12,
                            )
                          : _border,
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 39,
                    color: danger
                        ? _danger
                        : _olive,
                  ),
                ),
              ),
              const SizedBox(height: 19),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _deepOlive,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.55,
                  color: _mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;

  const _PressableScale({
    required this.child,
    required this.onTap,
    this.onLongPress,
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
      onLongPress: widget.onLongPress,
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

class _AppNotification {
  final String documentId;
  final String notificationId;
  final String userId;
  final String actorId;
  final String orderId;
  final String listingId;
  final String eventType;
  final NotificationActivityTarget? activityTarget;
  final String category;
  final String title;
  final String message;
  final bool isRead;
  final DateTime sortDate;

  const _AppNotification({
    required this.documentId,
    required this.notificationId,
    required this.userId,
    required this.actorId,
    required this.orderId,
    required this.listingId,
    required this.eventType,
    required this.activityTarget,
    required this.category,
    required this.title,
    required this.message,
    required this.isRead,
    required this.sortDate,
  });

  factory _AppNotification.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>>
        document,
  ) {
    final Map<String, dynamic> data =
        document.data();

    final Timestamp? timestamp =
        data['createdAt'] is Timestamp
            ? data['createdAt'] as Timestamp
            : null;

    return _AppNotification(
      documentId: document.id,
      notificationId:
          (data['notificationId'] ?? document.id)
              .toString(),
      userId:
          (data['userId'] ?? '').toString(),
      actorId:
          (data['actorId'] ?? '').toString(),
      orderId:
          (data['orderId'] ?? '').toString(),
      listingId:
          (data['listingId'] ?? '').toString(),
      eventType:
          (data['type'] ?? '').toString(),
      activityTarget: NotificationActivityTarget.parse(data['targetSource'], data['targetId'], data['type']),
      category:
          (data['category'] ?? 'Orders')
              .toString(),
      title:
          (data['title'] ?? 'Notification')
              .toString(),
      message:
          (data['message'] ?? '').toString(),
      isRead: data['isRead'] == true,
      sortDate: timestamp?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  // Existing Firestore notification records keep their original values.
  // Render known system events in Bangla without changing stored data.
  static const Map<String, String> _knownTitles = {
    'Notification': 'নোটিফিকেশন',
    'New message': 'নতুন বার্তা',
    'Buyer Interested': 'ক্রেতা আগ্রহ দেখিয়েছেন',
    'Pickup Update': 'সংগ্রহের আপডেট',
    'Payment Received': 'পেমেন্ট পাওয়া গেছে',
    'Listing Viewed': 'উপকরণ দেখা হয়েছে',
    'Order Completed': 'অর্ডার সম্পন্ন হয়েছে',
    'New Order': 'নতুন অর্ডার',
    'Order Accepted': 'অর্ডার গ্রহণ করা হয়েছে',
    'Order Rejected': 'অর্ডার প্রত্যাখ্যান করা হয়েছে',
    'Order Cancelled': 'অর্ডার বাতিল করা হয়েছে',
  };

  String get localizedTitle {
    if (!AppLanguage.isBangla) return title;
    switch (eventType.toLowerCase()) {
      case 'loan_due': return 'ধার করা পণ্য ফেরতের সময়';
      case 'loan_overdue': return 'পণ্য ফেরতের সময় পেরিয়েছে';
      case 'campus_sos': return 'ক্যাম্পাস সহায়তার অনুরোধ';
      case 'campus_activity': return 'ক্যাম্পাস কার্যক্রমের আপডেট';
      case 'order_placed': return 'নতুন অর্ডার এসেছে';
      case 'order_accepted': return 'অর্ডার গ্রহণ করা হয়েছে';
      case 'order_rejected': return 'অর্ডার প্রত্যাখ্যান করা হয়েছে';
      case 'order_cancelled': return 'অর্ডার বাতিল করা হয়েছে';
      case 'order_completed': return 'অর্ডার সম্পন্ন হয়েছে';
      case 'new_message':
      case 'message_received': return 'নতুন বার্তা';
      default: return _knownTitles[title.trim()] ?? UiTranslations.translate(title);
    }
  }

  String get localizedMessage {
    if (!AppLanguage.isBangla) return message;
    if (message == 'Open Wastealth to view the update.') {
      return 'আপডেট দেখতে Wastealth খুলুন।';
    }
    // Never translate user-authored chat content or unknown dynamic text.
    final translated = UiTranslations.translate(message);
    if (translated != message) return translated;
    const phrases = <String, String>{
      'A buyer is interested in your ': 'একজন ক্রেতা আপনার ',
      ' listing.': ' উপকরণে আগ্রহ দেখিয়েছেন।',
      'Pickup for your ': 'আপনার ',
      ' order is scheduled for tomorrow.': ' অর্ডারটি আগামীকাল সংগ্রহের জন্য নির্ধারিত।',
      'Your ': 'আপনার ',
      ' listing received ': ' উপকরণটি ',
      ' new views.': ' বার নতুন দেখা হয়েছে।',
      ' order has been completed successfully.': ' অর্ডারটি সফলভাবে সম্পন্ন হয়েছে।',
      ' has been added to your Waste2Wealth wallet.': ' আপনার Waste2Wealth ওয়ালেটে যোগ হয়েছে।',
    };
    var result = message;
    for (final entry in phrases.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    return result;
  }

  String get displayOrderId {
    if (orderId.isEmpty) return '';

    final String shortId = orderId.length > 6
        ? orderId.substring(orderId.length - 6)
        : orderId;

    return '#W2W-${shortId.toUpperCase()}';
  }

  String get time {
    final bn = AppLanguage.isBangla;
    String digits(int n) => bn
        ? n.toString().replaceAllMapped(RegExp(r'[0-9]'),
            (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m.group(0)!)])
        : n.toString();
    if (sortDate.millisecondsSinceEpoch == 0) {
      return bn ? 'এইমাত্র' : 'Just now';
    }
    final difference = DateTime.now().difference(sortDate);
    if (difference.isNegative || difference.inMinutes < 1) {
      return bn ? 'এইমাত্র' : 'Just now';
    }
    if (difference.inMinutes < 60) {
      return bn ? '${digits(difference.inMinutes)} মিনিট আগে'
          : '${difference.inMinutes} min ago';
    }
    if (difference.inHours < 24) {
      return bn ? '${digits(difference.inHours)} ঘণ্টা আগে'
          : '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    }
    if (difference.inDays == 1) return bn ? 'গতকাল' : 'Yesterday';
    if (difference.inDays < 7) {
      return bn ? '${digits(difference.inDays)} দিন আগে'
          : '${difference.inDays} days ago';
    }
    return '${digits(sortDate.day)}/${digits(sortDate.month)}/${digits(sortDate.year)}';
  }

  IconData get icon {
    switch (eventType) {
      case 'order_placed':
        return Icons.shopping_bag_outlined;

      case 'order_accepted':
        return Icons.check_circle_outline_rounded;

      case 'order_rejected':
        return Icons.cancel_outlined;

      case 'order_cancelled':
        return Icons.remove_shopping_cart_outlined;

      case 'order_completed':
        return Icons.task_alt_rounded;

      default:
        return Icons.notifications_none_rounded;
    }
  }

  Color get backgroundColor {
    switch (eventType) {
      case 'order_rejected':
      case 'order_cancelled':
        return AppAppearance.color(0xFFF1D9D3);

      case 'order_completed':
      case 'order_accepted':
        return AppAppearance.color(0xFFD9D7C4);

      default:
        return AppAppearance.color(0xFFE5D4BC);
    }
  }

  Color get iconColor {
    switch (eventType) {
      case 'order_rejected':
      case 'order_cancelled':
        return AppAppearance.color(0xFF9C514B);

      case 'order_completed':
      case 'order_accepted':
        return AppAppearance.color(0xFF596047);

      default:
        return AppAppearance.color(0xFF826C43);
    }
  }
}