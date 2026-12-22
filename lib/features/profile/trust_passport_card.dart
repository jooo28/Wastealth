import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/constants/app_appearance.dart';
import '../../core/localization/localized_text.dart';

/// Server-only read of an operator-published, aggregate-only reputation card.
class TrustPassportCard extends StatefulWidget {
  final String userId;
  const TrustPassportCard({super.key, required this.userId});
  @override
  State<TrustPassportCard> createState() => _TrustPassportCardState();
}

class _TrustPassportCardState extends State<TrustPassportCard>
    with WidgetsBindingObserver {
  Map<String, dynamic>? _data;
  bool _loading = true;
  int _generation = 0;
  String? _viewer;
  StreamSubscription<User?>? _auth;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewer = FirebaseAuth.instance.currentUser?.uid;
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted || user?.uid == _viewer) return;
      _viewer = user?.uid;
      unawaited(_refresh());
    });
    unawaited(_refresh());
  }

  @override
  void didUpdateWidget(covariant TrustPassportCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) unawaited(_refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      unawaited(_refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _auth?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final generation = ++_generation;
    final uid = widget.userId;
    final viewer = FirebaseAuth.instance.currentUser?.uid;
    setState(() { _data = null; _loading = true; });
    Map<String, dynamic>? result;
    try {
      if (viewer != null && uid.isNotEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('student_trust_passports').doc(uid)
            .get(const GetOptions(source: Source.server));
        result = doc.data();
      }
    } catch (_) {
      // Missing, denied, expired, or offline: never substitute a fake score.
    }
    if (!mounted || generation != _generation ||
        FirebaseAuth.instance.currentUser?.uid != viewer || widget.userId != uid) {
      return;
    }
    setState(() { _data = result; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    String t(String en, String bn) => Localizations.localeOf(context).languageCode == 'bn' ? bn : en;
    final d = _data;
    int count(String key) {
      final value = d?[key];
      return value is int && value >= 0 ? value : 0;
    }
    final asOf = d?['asOf'];
    final since = d?['since'];
    final updatedDate = asOf is Timestamp ? asOf.toDate().toLocal() : null;
    final startDate = since is Timestamp ? since.toDate().toLocal() : null;
    final fresh = d != null && d['version'] == 1 && updatedDate != null && startDate != null &&
        DateTime.now().difference(updatedDate) < const Duration(days: 7);
    final ratingCount = count('reviewCount');
    final timed = count('returnTimingKnown');
    final level = switch (d?['level']) {
      'active' => t('Active student', 'সক্রিয় শিক্ষার্থী'),
      'trusted' => t('Trusted participant', 'আস্থাভাজন অংশগ্রহণকারী'),
      'contributor' => t('Campus contributor', 'ক্যাম্পাসে অবদানকারী'),
      _ => t('Verified student', 'যাচাইকৃত শিক্ষার্থী'),
    };
    final theme = Theme.of(context);
    Widget tile(IconData icon, String title, String value) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppAppearance.color(0xFFF5EEDF), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: theme.colorScheme.primary), const SizedBox(height: 6),
        Text.raw(value, style: theme.textTheme.titleLarge),
        Text.raw(title, style: theme.textTheme.bodySmall),
      ]),
    );
    return Card(
      color: AppAppearance.color(0xFFF8F2E8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: AppAppearance.color(0xFFDCD1C1))),
      child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(Icons.verified_user_outlined, color: theme.colorScheme.primary), const SizedBox(width: 8),
          Expanded(child: Text.raw(t('Student Trust Passport', 'শিক্ষার্থীর ট্রাস্ট পাসপোর্ট'), style: theme.textTheme.titleMedium)),
          IconButton(onPressed: _loading ? null : _refresh, tooltip: t('Refresh passport', 'পাসপোর্ট হালনাগাদ দেখুন'), icon: const Icon(Icons.refresh)),
        ]),
        if (_loading) const LinearProgressIndicator()
        else if (!fresh) Text.raw(t('No current passport available. A verified profile and an operator refresh are required.', 'বর্তমান পাসপোর্ট পাওয়া যাচ্ছে না। সক্রিয় যাচাই ও প্রশাসকের হালনাগাদ প্রয়োজন।'))
        else ...[
          Center(child: Column(children: [
            Icon(Icons.shield_outlined, size: 48, color: theme.colorScheme.primary),
            Text.raw(level, style: theme.textTheme.titleLarge),
            Text.raw(ratingCount == 0 ? t('No eligible reviews yet', 'এখনো গণনাযোগ্য রিভিউ নেই') : '${(count('ratingSum') / ratingCount).toStringAsFixed(1)}/5 · $ratingCount ${t('reviews', 'রিভিউ')}'),
            Text.raw('${t('Updated', 'হালনাগাদ')}: ${MaterialLocalizations.of(context).formatCompactDate(updatedDate)}'),
            Text.raw('${t('Activity since', 'কার্যক্রমের শুরুর তারিখ')}: ${MaterialLocalizations.of(context).formatCompactDate(startDate)}'),
          ])),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth >= 260 ? (constraints.maxWidth - 8) / 2 : constraints.maxWidth;
            Widget metric(IconData icon, String title, String value) => SizedBox(width: width, child: tile(icon, title, value));
            return Wrap(spacing: 8, runSpacing: 8, children: [
              metric(Icons.shopping_bag_outlined, t('Recorded trades', 'নথিভুক্ত কেনাবেচা'), '${count('trades')}'),
              metric(Icons.handshake_outlined, t('Returned loans', 'সম্পন্ন ধার'), '${count('loans')}'),
              metric(Icons.swap_horiz, t('Completed swaps', 'সম্পন্ন বিনিময়'), '${count('swaps')}'),
              metric(Icons.card_giftcard, t('Giveaways given', 'উপহার প্রদান'), '${count('giveaways')}'),
              metric(Icons.inventory_2_outlined, t('Lost items returned', 'হারানো পণ্য ফেরত'), '${count('itemsReturned')}'),
              metric(Icons.schedule, t('On-time returns (known)', 'সময়মতো ফেরত (নথিভুক্ত)'), timed == 0 ? '—' : '${count('onTimeReturns')}/$timed'),
              metric(Icons.volunteer_activism_outlined, t('Help acknowledged', 'স্বীকৃত সহযোগিতা'), '${count('studentsHelped')}'),
              metric(Icons.school_outlined, t('Starter kits provided', 'স্টার্টার কিট প্রদান'), '${count('starterKits')}'),
            ]);
          }),
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 4, children: [
            Chip(label: Text.raw(t('Verified identity', 'যাচাইকৃত পরিচয়'))),
            if (timed >= 3 && timed == count('borrowedReturns') && timed == count('onTimeReturns')) Chip(label: Text.raw(t('Timely returns', 'সময়মতো ফেরত'))),
            if (count('giveaways') >= 3) Chip(label: Text.raw(t('Generous giver', 'উদার দাতা'))),
            if (count('swaps') >= 3) Chip(label: Text.raw(t('Active swapper', 'সক্রিয় বিনিময়কারী'))),
            if (count('studentsHelped') >= 3) Chip(label: Text.raw(t('Helpful student', 'সহযোগী শিক্ষার্থী'))),
          ]),
          Text.raw(t('App-recorded activity, not a guarantee of safety or an official university endorsement. Trades and help can be confirmed by one party.', 'অ্যাপে নথিভুক্ত কার্যক্রম; নিরাপত্তার নিশ্চয়তা বা বিশ্ববিদ্যালয়ের আনুষ্ঠানিক স্বীকৃতি নয়। কেনাবেচা ও সহযোগিতা এক পক্ষ নিশ্চিত করতে পারে।'), style: theme.textTheme.bodySmall),
        ],
      ])),
    );
  }
}
