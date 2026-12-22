import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/app_preference_actions.dart';

String _t(BuildContext c, String en, String bn) =>
    Localizations.localeOf(c).languageCode == 'bn' ? bn : en;

/// Reset by the account's existing email, never by a user-entered address.
class AccountResetPolicy {
  static bool eligible(String? email, Iterable<String> providers) =>
      email != null && email.trim().isNotEmpty && providers.contains('password');
}

class AccountPasswordScreen extends StatefulWidget {
  const AccountPasswordScreen({super.key});
  @override
  State<AccountPasswordScreen> createState() => _AccountPasswordScreenState();
}

class _AccountPasswordScreenState extends State<AccountPasswordScreen> {
  bool _busy = false;
  String? _sentUid;
  FirebaseAuth? get _auth {
    try { return FirebaseAuth.instance; } catch (_) { return null; }
  }
  User? get _user => _auth?.currentUser;
  late final Stream<User?>? _users = _auth?.authStateChanges();
  bool _eligible(User? u) => u != null && AccountResetPolicy.eligible(
      u.email, u.providerData.map((p) => p.providerId));
  Future<void> _send() async {
    final user = _user;
    if (_busy || user == null || _sentUid == user.uid || !_eligible(user)) return;
    final email = user.email!;
    setState(() => _busy = true);
    try {
      // Re-check the active account before sending. No password or token stored.
      if (_user?.uid != user.uid) return;
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted && _user?.uid == user.uid) setState(() => _sentUid = user.uid);
    } catch (_) {
      if (mounted && _user?.uid == user.uid) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t(context,
            'Could not request a reset. Check your connection and try again later.',
            'রিসেটের অনুরোধ করা যায়নি। সংযোগ দেখে পরে আবার চেষ্টা করুন।'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(stream: _users,
      initialData: _user, builder: (context, auth) {
    final user = auth.data?.uid == _user?.uid ? _user : null;
    final eligible = _eligible(user);
    final sent = user != null && _sentUid == user.uid;
    return Scaffold(
      appBar: AppBar(title: Text(_t(context, 'Password security', 'পাসওয়ার্ড নিরাপত্তা'), maxLines: 2), toolbarHeight: MediaQuery.textScalerOf(context).scale(16)>20?80:56, actions: const [AppPreferenceActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Icon(Icons.lock_reset, size: 44, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 16),
        Text(user == null ? _t(context, 'Sign in to manage your password.', 'পাসওয়ার্ড পরিচালনা করতে লগইন করুন।') : eligible
            ? _t(context, 'Request a password reset link for your signed-in email. Open the email to choose a new password. This does not change your password immediately.', 'লগইন করা ইমেইলে পাসওয়ার্ড রিসেট লিংক চান। ইমেইল খুলে নতুন পাসওয়ার্ড দিন। এতে সঙ্গে সঙ্গে পাসওয়ার্ড বদলাবে না।')
            : _t(context, 'This account does not have an email/password provider. Manage its password through the sign-in provider.', 'এই অ্যাকাউন্টে ইমেইল-পাসওয়ার্ড লগইন নেই। সংশ্লিষ্ট লগইন সেবায় পাসওয়ার্ড পরিচালনা করুন।')),
        const SizedBox(height: 16),
        if (eligible && !sent) FilledButton(onPressed: _busy ? null : _send,
            child: Text(_busy ? _t(context, 'Requesting…', 'অনুরোধ হচ্ছে…') : _t(context, 'Request reset email', 'রিসেট ইমেইল চান'))),
        if (sent) Text(_t(context, 'Reset request accepted. Check your email, including spam. No password change has been confirmed.', 'রিসেট অনুরোধ গ্রহণ হয়েছে। স্প্যামসহ ইমেইল দেখুন। পাসওয়ার্ড পরিবর্তন নিশ্চিত হয়নি।')),
      ]),
    );
  });
}

/// Report actual OS permission, not a simulated preference switch.
class NotificationPermissionScreen extends StatefulWidget {
  const NotificationPermissionScreen({super.key});
  @override
  State<NotificationPermissionScreen> createState() => _NotificationPermissionScreenState();
}
class _NotificationPermissionScreenState extends State<NotificationPermissionScreen> {
  AuthorizationStatus? _status;
  bool _busy = false;
  @override
  void initState() { super.initState(); _refresh(); }
  Future<void> _refresh() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      if (mounted) setState(() => _status = settings.authorizationStatus);
    } catch (_) {
      if (mounted) setState(() => _status = null);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    final label = switch (_status) {
      AuthorizationStatus.authorized => _t(context, 'Allowed', 'অনুমোদিত'),
      AuthorizationStatus.provisional => _t(context, 'Provisional', 'সাময়িক অনুমতি'),
      AuthorizationStatus.denied => _t(context, 'Not allowed', 'অনুমতি নেই'),
      AuthorizationStatus.deniedPermanently => _t(context, 'Permanently denied', 'স্থায়ীভাবে অনুমতি প্রত্যাখ্যাত'),
      AuthorizationStatus.notDetermined => _t(context, 'Not determined', 'নির্ধারিত নয়'),
      null => _t(context, 'Unavailable', 'তথ্য পাওয়া যায়নি'),
    };
    return Scaffold(appBar: AppBar(title: Text(_t(context, 'Notification permission', 'নোটিফিকেশনের অনুমতি'), maxLines: 2), toolbarHeight: MediaQuery.textScalerOf(context).scale(16)>20?80:56, actions: const [AppPreferenceActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(_t(context, 'Device notification permission', 'ডিভাইসের নোটিফিকেশন অনুমতি'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Text(_busy ? _t(context, 'Checking…', 'যাচাই হচ্ছে…') : label),
        const SizedBox(height: 12),
        Text(_t(context, 'Change Wastealth notification permission in your phone’s system settings, then refresh here. Permission alone does not guarantee delivery. In-app notifications remain available. Separate notification category controls are not implemented.', 'ফোনের সিস্টেম সেটিংসে Wastealth-এর নোটিফিকেশন অনুমতি বদলে এখানে হালনাগাদ করুন। শুধু অনুমতি থাকলেই বার্তা পৌঁছানো নিশ্চিত নয়। অ্যাপের ভেতরের নোটিফিকেশন থাকবে। আলাদা ক্যাটাগরি নিয়ন্ত্রণ এখনো চালু নয়।')),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: _busy ? null : _refresh, icon: const Icon(Icons.refresh), label: Text(_t(context, 'Refresh permission', 'অনুমতি হালনাগাদ'))),
      ]));
  }
}
