import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../../services/google_auth_service.dart';

String _t(BuildContext c, String en, String bn) => Localizations.localeOf(c).languageCode == 'bn' ? bn : en;

/// Intake only. No deletion, revocation, or data erasure is simulated.
/// Enable only when an accountable operator can actually process requests.
class AccountRemovalRequest extends StatefulWidget {
  const AccountRemovalRequest({super.key});
  static const enabled = bool.fromEnvironment('WASTEALTH_DELETION_REQUESTS');
  @override
  State<AccountRemovalRequest> createState() => _AccountRemovalRequestState();
}
class _AccountRemovalRequestState extends State<AccountRemovalRequest> {
  final _password = TextEditingController();
  late final User? _user = FirebaseAuth.instance.currentUser;
  bool _busy = false;
  bool _confirmed = false;
  String? _status;
  bool _error = false;
  bool get _same => _user != null && FirebaseAuth.instance.currentUser?.uid == _user.uid;
  bool get _passwordProvider => _user?.providerData.any((p) => p.providerId == 'password') ?? false;
  bool get _googleProvider => _user?.providerData.any((p) => p.providerId == 'google.com') ?? false;
  DocumentReference<Map<String, dynamic>> get _ref => FirebaseFirestore.instance.collection('account_deletion_requests').doc(_user!.uid);
  @override
  void initState() { super.initState(); _refresh(); }
  @override
  void dispose() { _password.dispose(); super.dispose(); }
  Future<void> _refresh() async {
    if (!_same || _busy) return;
    setState(() { _busy = true; _error = false; });
    try {
      final snap = await _ref.get(const GetOptions(source: Source.server));
      if (!mounted || !_same) return;
      setState(() => _status = snap.exists ? (snap.data()?['status'] == 'pending' ? 'pending' : 'reviewed') : 'none');
    } catch (_) { if (mounted) setState(() { _status = null; _error = true; }); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _submit() async {
    if (!AccountRemovalRequest.enabled || !_same || !_confirmed || _busy || _status != 'none') return;
    final password = _password.text;
    _password.clear();
    setState(() { _busy = true; _error = false; });
    try {
      final user = _user!;
      if (_passwordProvider && user.email != null && password.isNotEmpty) {
        await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: user.email!, password: password));
      } else if (!_passwordProvider && _googleProvider) {
        await GoogleAuthService.instance.reauthenticate(user);
        if (!mounted || !_same) return;
      } else { throw StateError('Reauthentication unavailable'); }
      if (!mounted || !_same) return;
      await user.getIdToken(true);
      if (!mounted || !_same) return;
      final db = FirebaseFirestore.instance;
      await db.runTransaction((tx) async {
        final ref = _ref;
        final old = await tx.get(ref);
        if (!_same) throw StateError('Account changed');
        if (!old.exists) tx.set(ref, {'status': 'pending', 'requestedAt': FieldValue.serverTimestamp()});
      });
      if (!mounted || !_same) return;
      final result = await _ref.get(const GetOptions(source: Source.server));
      if (mounted && _same) {
        setState(() {
          _status = !result.exists ? null : result.data()?['status'] == 'pending' ? 'pending' : 'reviewed';
          _error = !result.exists;
        });
      }
    } catch (_) { if (mounted) setState(() { _status = null; _error = true; }); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_t(context, 'Account removal request', 'অ্যাকাউন্ট মোছার আবেদন')), actions: const [AppPreferenceActions()]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Text(_t(context, 'This submits a private review request, not immediate deletion. An operator must review active trades, private proof storage, backups and legally necessary retention before removing data. Your existing account and transaction records are unchanged by submitting this request.', 'এটি ব্যক্তিগত পর্যালোচনার আবেদন, তাৎক্ষণিক অ্যাকাউন্ট মোছা নয়। তথ্য সরানোর আগে চলমান লেনদেন, ব্যক্তিগত পরিচয়পত্র, ব্যাকআপ ও প্রয়োজনীয় তথ্য সংরক্ষণ যাচাই করতে হবে। আবেদন করলে বর্তমান অ্যাকাউন্ট বা লেনদেন বদলাবে না।')),
      const SizedBox(height: 12),
      if (!_same) Text(_t(context, 'Sign in to continue.', 'লগইন করে এগিয়ে যান।')),
      if (_same && _status == 'pending') Text(_t(context, 'Request received by server; review pending. No deletion confirmed.', 'সার্ভার আবেদন গ্রহণ করেছে; পর্যালোচনা বাকি। কোনো তথ্য মোছা নিশ্চিত হয়নি।')),
      if (_same && _status == 'reviewed') Text(_t(context, 'A request record already exists. Contact the authorized operator for its outcome.', 'আগের আবেদন আছে। ফলাফলের জন্য অনুমোদিত অপারেটরের সঙ্গে যোগাযোগ করুন।')),
      if (_same && _status == 'none' && AccountRemovalRequest.enabled) ...[
        CheckboxListTile(value: _confirmed, onChanged: _busy ? null : (v) => setState(() => _confirmed = v == true), title: Text(_t(context, 'I understand this is a review request.', 'আমি বুঝেছি এটি পর্যালোচনার আবেদন।'))),
        if (_passwordProvider) TextField(controller: _password, obscureText: true, enableSuggestions: false, autocorrect: false, enabled: !_busy, decoration: InputDecoration(labelText: _t(context, 'Account password', 'অ্যাকাউন্টের পাসওয়ার্ড'))),
        FilledButton(onPressed: _busy || !_confirmed || (!_passwordProvider && !_googleProvider) ? null : _submit, child: Text(_t(context, 'Verify and submit request', 'যাচাই করে আবেদন জমা দিন'))),
      ],
      if (_error) Text(_t(context, 'Unable to confirm status. Refresh before retrying.', 'অবস্থা নিশ্চিত হয়নি। আবার চেষ্টা করার আগে হালনাগাদ করুন।')),
      if (_same) OutlinedButton.icon(onPressed: _busy ? null : _refresh, icon: const Icon(Icons.refresh), label: Text(_t(context, 'Refresh request status', 'আবেদনের অবস্থা হালনাগাদ করুন'))),
      if (_busy) const LinearProgressIndicator(),
    ]));
}
