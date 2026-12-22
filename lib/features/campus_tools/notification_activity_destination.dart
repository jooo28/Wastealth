import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/adaptive_feed.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../campus/campus_screen.dart';
import '../discovery/discovery_screen.dart';
import '../lending/lending_screen.dart';
import '../swap/swap_screen.dart';

/// Only server-produced, allowlisted transaction types are accepted. Old
/// notifications without metadata deliberately keep the activity-list fallback.
class NotificationActivityTarget {
  const NotificationActivityTarget._(this.source, this.id, this.kind);
  final String source, id, kind;
  static NotificationActivityTarget? parse(Object? source, Object? id, Object? kind) {
    if (source is! String || id is! String || kind is! String ||
        !RegExp(r'^[A-Za-z0-9_-]{1,100}$').hasMatch(id)) {
      return null;
    }
    final allowed = switch (kind) {
      'loan_due' || 'loan_overdue' => source == 'lending_loans',
      'campus_sos' => source == 'campus_sos',
      'campus_activity' => const {'lending_loans', 'swap_offers', 'campus_posts', 'campus_sos'}.contains(source),
      _ => false,
    };
    return allowed ? NotificationActivityTarget._(source, id, kind) : null;
  }

  /// A recipient alone is not sufficient. Require current canonical membership,
  /// or an open, unexpired public SOS (read is still restricted by Firestore).
  bool canOpen(Map<String, dynamic> data, String uid, DateTime now) {
    if (uid.isEmpty) return false;
    if (source == 'lending_loans') return data['lenderId'] == uid || data['borrowerId'] == uid;
    if (source == 'swap_offers') return data['ownerId'] == uid || data['proposerId'] == uid;
    if (source == 'campus_posts') return data['ownerId'] == uid || data['selectedUid'] == uid;
    if (source == 'campus_sos') {
      final expiry = data['expiresAt'];
      if (expiry is! Timestamp) return false;
      if (data['ownerId'] == uid || data['selectedUid'] == uid) return true;
      return kind == 'campus_sos' && data['ownerId'] is String &&
          (data['ownerId'] as String).isNotEmpty && data['status'] == 'open' && expiry.toDate().isAfter(now);
    }
    return false;
  }
}

class NotificationActivityDestination extends StatefulWidget {
  const NotificationActivityDestination({super.key, required this.target, required this.recipient});
  final NotificationActivityTarget target;
  final String recipient;
  @override
  State<NotificationActivityDestination> createState() => _NotificationActivityDestinationState();
}
class _NotificationActivityDestinationState extends State<NotificationActivityDestination> {
  FirebaseAuth? get _auth { try { return FirebaseAuth.instance; } catch (_) { return null; } }
  late final Stream<User?>? _users = _auth?.authStateChanges();
  bool get _same => widget.recipient.isNotEmpty && _auth?.currentUser?.uid == widget.recipient;
  late Future<DocumentSnapshot<Map<String,dynamic>>> _future = _load();
  Future<DocumentSnapshot<Map<String,dynamic>>> _load() async {
    if (!_same) throw StateError('Invalid recipient');
    return FirebaseFirestore.instance.collection(widget.target.source).doc(widget.target.id)
        .get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 12));
  }
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(stream: _users, initialData: _auth?.currentUser, builder: (c, auth) {
    if (!_same || auth.data?.uid != widget.recipient) {
      return Scaffold(appBar: AppBar(title: Text(_title(c))), body: Center(child: Text(Localizations.localeOf(c).languageCode == 'bn' ? 'সংশ্লিষ্ট অ্যাকাউন্টে লগইন করুন।' : 'Sign in to the receiving account.')));
    }
    return FutureBuilder<DocumentSnapshot<Map<String,dynamic>>>(future: _future, builder: (c, s) {
      final data = s.data?.data();
      if (_same && s.connectionState == ConnectionState.done && !s.hasError && data != null &&
          s.data?.metadata.isFromCache == false && s.data?.metadata.hasPendingWrites == false &&
          widget.target.canOpen(data, widget.recipient, DateTime.now())) {
        final id = widget.target.id;
        return switch (widget.target.source) {
          'lending_loans' => LendingTransactionDetails(id: id),
          'swap_offers' => SwapTransactionDetails(id: id),
          'campus_posts' => CampusPostDetails(id: id),
          'campus_sos' => SosTransactionDetails(id: id),
          _ => _unavailable(c),
        };
      }
      return Scaffold(appBar: AppBar(title: Text(_title(c)), actions: const [AppPreferenceActions()]),
        body: s.connectionState == ConnectionState.waiting ? const FeedSkeleton() : _unavailable(c));
    });
  });
  String _title(BuildContext c) => Localizations.localeOf(c).languageCode == 'bn' ? 'কার্যক্রম' : 'Activity';
  Widget _unavailable(BuildContext c) => FeedLoadError(onRetry: () => setState(() => _future = _load()));
}
