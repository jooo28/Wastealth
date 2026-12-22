import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/constants/app_appearance.dart';
import '../../core/localization/localized_text.dart';
import '../../core/widgets/app_preference_actions.dart';
import 'academic_profile_card.dart';
import 'edit_profile_screen.dart';

String _t(BuildContext context, String en, String bn) =>
    Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

/// Private, owner-only route. Academic approval and sharing remain in the
/// existing AcademicProfileCard, which checks the server-owned projection.
class ProfileDetailsScreen extends StatefulWidget {
  final String userId;
  const ProfileDetailsScreen({super.key, required this.userId});

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  late final Stream<User?> _auth = FirebaseAuth.instance.authStateChanges();
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _profile;

  @override
  void didUpdateWidget(covariant ProfileDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) _profile = null;
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      appBar: AppBar(
        title: Text.raw(_t(context, 'Profile Details', 'প্রোফাইলের তথ্য')),
        actions: const [AppPreferenceActions()],
      ),
      body: StreamBuilder<User?>(
        stream: _auth,
        initialData: FirebaseAuth.instance.currentUser,
        builder: (context, auth) {
          final user = FirebaseAuth.instance.currentUser;
          if (auth.hasError || user == null || user.uid != widget.userId ||
              auth.data?.uid != widget.userId) {
            _profile = null;
            return Center(child: Padding(padding: const EdgeInsets.all(20),
              child: Text.raw(_t(context, 'This profile is private. Sign in to your own account.', 'এই প্রোফাইল ব্যক্তিগত। নিজের অ্যাকাউন্টে লগইন করুন।'), textAlign: TextAlign.center)));
          }
          _profile ??= FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots();
          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            key: ValueKey(user.uid),
            stream: _profile,
            builder: (context, snapshot) {
              if (FirebaseAuth.instance.currentUser?.uid != widget.userId) {
                return const SizedBox.shrink();
              }
              final data = snapshot.hasError ? null : snapshot.data?.data();
              String field(String key) => data?[key]?.toString().trim() ?? '';
              return ProfileDetailsContent(
                academic: AcademicProfileCard(key: ValueKey(user.uid), userId: user.uid, embedded: true),
                displayName: field('fullName').isNotEmpty ? field('fullName') : user.displayName ?? '',
                email: (user.email ?? '').isNotEmpty ? user.email! : field('email'),
                phone: field('phone'),
                location: field('location'),
                bio: field('bio'),
                avatarType: field('avatarType'),
                loading: snapshot.connectionState == ConnectionState.waiting,
                failed: snapshot.hasError,
                onEdit: () {
                  if (FirebaseAuth.instance.currentUser?.uid != widget.userId) return;
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EditProfileScreen()));
                },
              );
            },
          );
        },
      ),
    );
  }
}

/// Presentation separated from Firebase so narrow-screen, language and theme
/// transitions can be tested with synthetic data without accessing real IDs.
class ProfileDetailsContent extends StatelessWidget {
  const ProfileDetailsContent({super.key, required this.academic,
    required this.displayName, required this.email, required this.phone,
    required this.location, required this.bio, required this.onEdit,
    this.avatarType = 'neutral', this.loading = false, this.failed = false});
  final Widget academic;
  final String displayName, email, phone, location, bio, avatarType;
  final VoidCallback onEdit;
  final bool loading, failed;

  Widget _row(BuildContext context, IconData icon, String label, String value, {bool locked = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 36, height: 36,
          decoration: BoxDecoration(color: scheme.primary.withValues(alpha: .10), borderRadius: BorderRadius.circular(11)),
          child: Icon(icon, color: scheme.primary, size: 19)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text.raw(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 3),
          Text.raw(value.trim().isEmpty ? '—' : value, style: Theme.of(context).textTheme.bodyLarge),
        ])),
        if (locked) Padding(padding: const EdgeInsets.only(left: 8, top: 8), child: Icon(Icons.lock_outline, size: 16, color: scheme.onSurfaceVariant)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    String t(String en, String bn) => _t(context, en, bn);
    return ListView(key: const PageStorageKey('profile-details-scroll'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
      Card(
        margin: EdgeInsets.zero,
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: AppAppearance.color(0xFFDCD1C1))),
        child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.contact_page_outlined, color: scheme.primary, size: 27),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.raw(t('Your campus identity', 'আপনার ক্যাম্পাস পরিচয়'), style: theme.textTheme.titleLarge),
              Text.raw(t('Personal & academic information', 'ব্যক্তিগত ও একাডেমিক তথ্য'), style: theme.textTheme.bodySmall),
            ])),
          ]),
          const SizedBox(height: 12),
          academic,
          const Divider(height: 25),
          Text.raw(t('Contact information', 'যোগাযোগের তথ্য'), style: theme.textTheme.titleMedium?.copyWith(color: scheme.primary)),
          if (loading) const LinearProgressIndicator(),
          if (failed) Text.raw(t('Could not load account details. Check your connection.', 'অ্যাকাউন্টের তথ্য লোড করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।')),
          _row(context, Icons.mail_outline, t('Email address', 'ইমেইল ঠিকানা'), email, locked: true),
          _row(context, Icons.phone_outlined, t('Phone number', 'ফোন নম্বর'), phone, locked: true),
          const Divider(height: 25),
          Text.raw(t('Personal information', 'ব্যক্তিগত তথ্য'), style: theme.textTheme.titleMedium?.copyWith(color: scheme.primary)),
          _row(context, Icons.person_outline, t('Display name', 'প্রদর্শিত নাম'), displayName),
          _row(context, switch (avatarType) {
            'male' => Icons.face_rounded,
            'female' => Icons.face_3_rounded,
            _ => Icons.person_rounded,
          }, t('Avatar', 'অ্যাভাটার'), switch (avatarType) {
            'male' => t('Male', 'পুরুষ'),
            'female' => t('Female', 'নারী'),
            _ => t('Neutral', 'সাধারণ'),
          }),
          _row(context, Icons.location_on_outlined, t('Location', 'অবস্থান'), location),
          _row(context, Icons.notes_outlined, t('Bio', 'সংক্ষিপ্ত পরিচিতি'), bio),
          const SizedBox(height: 14),
          FilledButton(key: const ValueKey('profile-details-edit'), onPressed: onEdit,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.edit_outlined),
              const SizedBox(width: 8),
              Flexible(child: Text.raw(t('Edit Profile', 'প্রোফাইল সম্পাদনা করুন'), textAlign: TextAlign.center)),
            ])),
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lock_outline, color: scheme.primary, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text.raw(t('Email and phone are private. Academic sharing follows your existing consent settings.', 'ইমেইল ও ফোন ব্যক্তিগত। একাডেমিক তথ্য শেয়ার করার ক্ষেত্রে আপনার বিদ্যমান সম্মতির নিয়ম প্রযোজ্য।'), style: theme.textTheme.bodySmall)),
          ]),
        ])),
      ),
    ]);
  }
}
