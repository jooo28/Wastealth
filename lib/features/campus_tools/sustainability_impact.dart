import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/widgets/app_preference_actions.dart';
import '../../core/widgets/adaptive_feed.dart';

String _t(BuildContext context, String en, String bn) =>
    Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

/// Only the existing operator-published trust projection, never a client-side
/// estimate of environmental savings or a scan of other students' records.
class ImpactSnapshot {
  const ImpactSnapshot(this.since, this.asOf, this.counts);
  final DateTime since, asOf;
  final Map<String, int> counts;
  static const metrics = ['trades', 'loans', 'swaps', 'giveaways', 'starterKits', 'itemsReturned', 'studentsHelped'];

  static ImpactSnapshot? parse(Map<String, dynamic>? data, DateTime now) {
    if (data == null || data['version'] != 1) return null;
    final start = data['since'];
    final end = data['asOf'];
    if (start is! Timestamp || end is! Timestamp) return null;
    final since = start.toDate(), asOf = end.toDate();
    if (since.isAfter(asOf) || asOf.isAfter(now) || now.difference(asOf) >= const Duration(days: 7)) return null;
    final counts = <String, int>{};
    for (final key in metrics) {
      final value = data[key];
      if (value is! int || value < 0) return null;
      counts[key] = value;
    }
    return ImpactSnapshot(since, asOf, Map.unmodifiable(counts));
  }
}

class SustainabilityImpactScreen extends StatefulWidget {
  const SustainabilityImpactScreen({super.key});
  @override
  State<SustainabilityImpactScreen> createState() => _SustainabilityImpactScreenState();
}

class _SustainabilityImpactScreenState extends State<SustainabilityImpactScreen> with WidgetsBindingObserver {
  FirebaseAuth? get _auth {
    try { return FirebaseAuth.instance; } catch (_) { return null; }
  }
  StreamSubscription<User?>? _subscription;
  String? _uid;
  Future<ImpactSnapshot?>? _future;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _uid = _auth?.currentUser?.uid;
    if (_uid != null) _future = _read(_uid!);
    _subscription = _auth?.authStateChanges().listen((user) {
      if (!mounted || _uid == user?.uid) return;
      _reload();
    });
  }
  Future<ImpactSnapshot?> _read(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('student_trust_passports').doc(uid)
          .get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 15));
      if (_auth?.currentUser?.uid != uid || doc.metadata.isFromCache || doc.metadata.hasPendingWrites) return null;
      return ImpactSnapshot.parse(doc.data(), DateTime.now());
    } catch (_) { return null; }
  }
  void _reload() {
    final uid = _auth?.currentUser?.uid;
    setState(() {
      _uid = uid;
      _generation++;
      _future = uid == null ? null : _read(uid);
    });
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && (ModalRoute.of(context)?.isCurrent ?? true)) _reload();
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_t(context, 'Your circular impact', 'আপনার পুনর্ব্যবহারের অবদান'), maxLines: 2), toolbarHeight: MediaQuery.textScalerOf(context).scale(16) > 20 ? 80 : 56, actions: const [AppPreferenceActions()]),
    body: _uid == null || _uid != _auth?.currentUser?.uid
        ? const ImpactSummaryView(snapshot: null, guest: true)
        : FutureBuilder<ImpactSnapshot?>(key: ValueKey((_uid, _generation)), future: _future, builder: (context, snapshot) {
            if (_uid != _auth?.currentUser?.uid) return const ImpactSummaryView(snapshot: null, guest: true);
            if (snapshot.connectionState != ConnectionState.done) return const FeedSkeleton();
            return ImpactSummaryView(snapshot: snapshot.data, onRefresh: _reload);
          }),
  );
}

/// Pure presentation, also exercised without Firebase in widget tests.
class ImpactSummaryView extends StatelessWidget {
  const ImpactSummaryView({super.key, required this.snapshot, this.guest = false, this.onRefresh});
  final ImpactSnapshot? snapshot;
  final bool guest;
  final VoidCallback? onRefresh;
  @override
  Widget build(BuildContext context) {
    final data = guest ? null : snapshot;
    final theme = Theme.of(context);
    final labels = <String, (IconData, String, String)>{
      'trades': (Icons.shopping_bag_outlined, 'Completed trades', 'সম্পন্ন কেনাবেচা'),
      'loans': (Icons.handshake_outlined, 'Returned loans', 'ফেরত দেওয়া ধার'),
      'swaps': (Icons.swap_horiz, 'Completed swaps', 'সম্পন্ন বিনিময়'),
      'giveaways': (Icons.card_giftcard, 'Giveaways contributed', 'উপহার হিসেবে দেওয়া'),
      'starterKits': (Icons.backpack_outlined, 'Starter kits contributed', 'প্রদান করা স্টার্টার কিট'),
      'itemsReturned': (Icons.inventory_2_outlined, 'Lost items returned', 'ফেরত দেওয়া হারানো পণ্য'),
      'studentsHelped': (Icons.volunteer_activism_outlined, 'Completed help contributions', 'সম্পন্ন সহায়তা'),
    };
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.eco_outlined, size: 36, color: theme.colorScheme.primary),
        const SizedBox(height: 8),
        Text(_t(context, 'Small actions. Lasting impact.', 'ছোট উদ্যোগ। দীর্ঘস্থায়ী প্রভাব।'), style: theme.textTheme.headlineSmall),
        Text(_t(context, 'Activity-based contributions, not estimated carbon, waste weight or money saved.', 'কার্যক্রমভিত্তিক অবদান; আনুমানিক কার্বন, বর্জ্যের ওজন বা সাশ্রয় নয়।')),
      ]))),
      if (data == null) Padding(padding: const EdgeInsets.all(12), child: Text(guest
          ? _t(context, 'Sign in to view your contribution.', 'অবদান দেখতে লগইন করুন।')
          : _t(context, 'No current verified summary is available. Connect to the server; an operator passport refresh may be required.', 'বর্তমান যাচাইকৃত সারসংক্ষেপ পাওয়া যায়নি। সার্ভারে সংযোগ করুন; প্রশাসকের পাসপোর্ট হালনাগাদ প্রয়োজন হতে পারে।')))
      else ...[
        Padding(padding: const EdgeInsets.all(12), child: Text('${_t(context, 'Reporting period', 'হিসাবের সময়কাল')}: ${MaterialLocalizations.of(context).formatShortDate(data.since.toLocal())} – ${MaterialLocalizations.of(context).formatShortDate(data.asOf.toLocal())}')),
        for (final key in ImpactSnapshot.metrics) Card(child: ListTile(leading: Icon(labels[key]!.$1, color: theme.colorScheme.primary), title: Text(_t(context, labels[key]!.$2, labels[key]!.$3)), subtitle: Text('${data.counts[key]}', style: theme.textTheme.titleLarge))),
        Padding(padding: const EdgeInsets.all(12), child: Text(_t(context, 'Counts are completed activity records, not unique items or people. Contributions use the same role and completion rules as the Trust Passport. The totals reflect the last operator refresh.', 'সংখ্যা সম্পন্ন কার্যক্রমের রেকর্ড, স্বতন্ত্র পণ্য বা মানুষের সংখ্যা নয়। ট্রাস্ট পাসপোর্টের একই ভূমিকা ও সম্পন্ন হওয়ার নিয়ম প্রযোজ্য। সর্বশেষ প্রশাসনিক হালনাগাদের হিসাব দেখানো হয়েছে।'))),
      ],
      if (onRefresh != null) OutlinedButton.icon(key: const ValueKey('impact-refresh'), onPressed: onRefresh, icon: const Icon(Icons.refresh), label: Text(_t(context, 'Refresh summary', 'সারসংক্ষেপ হালনাগাদ'))),
    ]);
  }
}
