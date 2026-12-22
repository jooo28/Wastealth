import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/constants/app_appearance.dart';
import '../../core/release/online_mutation.dart';
import '../../core/localization/localized_text.dart';

/// Only the admin-owned projection is used as evidence of verified identity.
/// Never read another student's private verification or identity document.
class AcademicProfileCard extends StatefulWidget {
  final String userId;
  final bool embedded;
  const AcademicProfileCard({super.key, required this.userId, this.embedded = false});

  @override
  State<AcademicProfileCard> createState() => _AcademicProfileCardState();
}

class _AcademicProfileCardState extends State<AcademicProfileCard> with WidgetsBindingObserver {
  Map<String, dynamic>? _record;
  bool _loading = true;
  bool _sharing = false;
  bool _saving = false;
  bool _failed = false;
  bool _approved = false;
  int _generation = 0;
  String? _viewer;
  Timer? _timer;
  StreamSubscription<User?>? _auth;

  bool get _own => _viewer != null && _viewer == widget.userId;
  String _label(BuildContext context, String en, String bn) =>
      Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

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
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted && !_saving && (ModalRoute.of(context)?.isCurrent ?? true)) {
        unawaited(_refresh());
      }
    });
  }

  @override
  void didUpdateWidget(covariant AcademicProfileCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) unawaited(_refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && !_saving) unawaited(_refresh());
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _generation++;
      if (mounted) setState(() { _record = null; _approved = false; _loading = true; });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _auth?.cancel();
    super.dispose();
  }

  bool _current(Map<String, dynamic>? data) {
    final expiry = data?['validUntil'];
    return expiry is Timestamp && expiry.toDate().isAfter(DateTime.now());
  }

  Future<void> _refresh() async {
    final ticket = ++_generation;
    final uid = widget.userId;
    final viewer = FirebaseAuth.instance.currentUser?.uid;
    if (!mounted) return;
    setState(() {
      _viewer = viewer;
      _record = null;
      _approved = false;
      _sharing = false;
      _failed = false;
      _loading = true;
    });
    Map<String, dynamic>? record;
    bool approved = false, sharing = false, failed = false;
    final db = FirebaseFirestore.instance;
    const server = GetOptions(source: Source.server);
    try {
      if (viewer != null && uid.isNotEmpty) {
        if (viewer == uid) {
          final verification = (await db.collection('student_verifications').doc(uid).get(server)).data();
          if (verification?['status'] == 'approved' && _current(verification)) {
            final academic = (await db.collection('student_academic_profiles').doc(uid).get(server)).data();
            if (academic != null && _current(academic) && academic['submissionId'] == verification?['submissionId']) {
              record = academic;
              approved = true;
              final consent = (await db.collection('student_academic_consent').doc(uid).get(server)).data();
              sharing = consent != null && consent['submissionId'] == academic['submissionId'];
            } else {
              // Older approvals have no admin-confirmed name; never infer it.
              record = verification;
            }
          } else {
            record = verification;
          }
        } else {
          final academic = (await db.collection('student_academic_profiles').doc(uid).get(server)).data();
          if (academic != null && _current(academic)) {
            record = academic;
            approved = true;
          }
        }
      }
    } catch (_) {
      failed = true;
      approved = false;
      record = null;
      sharing = false;
    }
    if (!mounted || ticket != _generation || FirebaseAuth.instance.currentUser?.uid != viewer) return;
    setState(() {
      _record = record;
      _approved = approved;
      _sharing = sharing;
      _failed = failed;
      _loading = false;
    });
  }

  Future<void> _setSharing(bool enabled) async {
    final user = FirebaseAuth.instance.currentUser;
    final submission = _record?['submissionId'];
    if (_saving || !_own || user?.uid != widget.userId || !_approved || submission is! String) return;
    final uid = widget.userId;
    final originalSharing = _sharing;
    setState(() => _saving = true);
    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('student_academic_consent').doc(uid);
      await OnlineMutation.run(uid, (tx) async {
        final current = (await tx.get(ref)).data();
        final academic = await OnlineMutation.read(tx, db.collection('student_academic_profiles').doc(uid));
        if (academic['submissionId'] != submission || !_current(academic)) throw StateError('Academic verification changed');
        final currentSharing = current?['submissionId'] == submission;
        if (currentSharing == enabled) return;
        if (currentSharing != originalSharing) throw StateError('Sharing consent changed');
        if (enabled) {
          tx.set(ref, {'submissionId': submission, 'updatedAt': FieldValue.serverTimestamp()});
        } else {
          tx.delete(ref);
        }
      });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_label(context, 'Could not change sharing. Try again online.', 'তথ্য শেয়ারের অনুমতি বদলানো যায়নি। ইন্টারনেট সংযোগ দিয়ে আবার চেষ্টা করুন।'))));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
        await _refresh();
      }
    }
  }

  Widget _row(BuildContext context, IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.bodySmall),
          Text.raw(value.isEmpty ? '—' : value, style: Theme.of(context).textTheme.bodyLarge),
        ])),
        const Icon(Icons.lock_outline, size: 16),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final data = _record;
    final verified = _approved && _current(data);
    String value(String key) => data?[key]?.toString() ?? '';
    String t(String en, String bn) => _label(context, en, bn);
    final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.school_outlined, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 9),
            Expanded(child: Text(t('Academic information', 'একাডেমিক তথ্য'), style: Theme.of(context).textTheme.titleMedium)),
            IconButton(tooltip: t('Refresh identity', 'পরিচয় হালনাগাদ করুন'), onPressed: _loading || _saving ? null : _refresh, icon: const Icon(Icons.refresh)),
          ]),
          if (_loading) const LinearProgressIndicator()
          else if (verified && data != null) ...[
            Row(children: [Icon(Icons.verified, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 8), Expanded(child: Text(t('Verified JnU student', 'যাচাইকৃত জবি শিক্ষার্থী')))]),
            const Divider(),
            _row(context, Icons.person_outline, t('Verified full name', 'যাচাইকৃত পূর্ণ নাম'), value('verifiedName')),
            _row(context, Icons.badge_outlined, t('Student ID', 'শিক্ষার্থী আইডি'), value('studentId')),
            _row(context, Icons.apartment, t('Department', 'বিভাগ'), value('department')),
            _row(context, Icons.groups_outlined, t('Batch', 'ব্যাচ'), value('batch')),
            _row(context, Icons.calendar_month_outlined, t('Session', 'সেশন'), value('session')),
            _row(context, Icons.account_balance_outlined, t('University', 'বিশ্ববিদ্যালয়'), t('Jagannath University', 'জগন্নাথ বিশ্ববিদ্যালয়')),
            if (_own) ...[
              const Divider(),
              SwitchListTile(contentPadding: EdgeInsets.zero, value: _sharing, onChanged: _saving ? null : _setSharing,
                title: Text(t('Share my verified academic details', 'আমার যাচাইকৃত একাডেমিক তথ্য শেয়ার করুন')),
                subtitle: Text(t('Other currently verified students can see your full name, full ID, department, batch and session. Your ID card image is never shared here. You can turn sharing off; previously viewed information may have been copied.', 'অন্য বর্তমানে যাচাইকৃত শিক্ষার্থীরা আপনার পূর্ণ নাম, সম্পূর্ণ আইডি, বিভাগ, ব্যাচ ও সেশন দেখতে পারবেন। পরিচয়পত্রের ছবি এখানে শেয়ার হয় না। চাইলে শেয়ার বন্ধ করতে পারবেন; আগে দেখা তথ্য কেউ কপি করে রাখতে পারেন।'))),
              Text(t('Only the administrator can correct verified details after re-verification.', 'পুনরায় যাচাই করে শুধু অ্যাডমিন তথ্য সংশোধন করতে পারবেন।')),
            ],
          ] else if (_own && data != null && !_failed) ...[
            Text(data['status'] == 'approved' && _current(data)
              ? t('Academic name confirmation is pending. Ask the administrator to publish your verified profile.', 'একাডেমিক নাম নিশ্চিত করা বাকি। অ্যাডমিনকে যাচাইকৃত প্রোফাইল প্রকাশ করতে বলুন।')
              : t('Student verification is not currently approved.', 'বর্তমানে শিক্ষার্থী যাচাই অনুমোদিত নয়।')),
            _row(context, Icons.badge_outlined, t('Submitted student ID', 'জমা দেওয়া শিক্ষার্থী আইডি'), value('studentId')),
            _row(context, Icons.apartment, t('Submitted department', 'জমা দেওয়া বিভাগ'), value('department')),
            _row(context, Icons.groups_outlined, t('Submitted batch', 'জমা দেওয়া ব্যাচ'), value('batch')),
            _row(context, Icons.calendar_month_outlined, t('Submitted session', 'জমা দেওয়া সেশন'), value('session')),
          ] else Text(_own
            ? t('Academic details unavailable. Complete verification or refresh online.', 'একাডেমিক তথ্য পাওয়া যায়নি। যাচাই সম্পন্ন করুন অথবা ইন্টারনেট সংযোগ দিয়ে হালনাগাদ করুন।')
            : t('Verified academic information is unavailable. Both students must have active verification and the profile owner must enable sharing.', 'যাচাইকৃত একাডেমিক তথ্য পাওয়া যাচ্ছে না। উভয়ের সক্রিয় যাচাই ও প্রোফাইলের মালিকের তথ্য শেয়ারের অনুমতি প্রয়োজন।')),
        ]);
    if (widget.embedded) return content;
    return Card(
      color: AppAppearance.color(0xFFF8F2E8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: AppAppearance.color(0xFFDCD1C1))),
      child: Padding(padding: const EdgeInsets.all(16), child: content),
    );
  }
}
