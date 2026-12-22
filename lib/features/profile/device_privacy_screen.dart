import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../campus_tools/local_text_draft.dart';
import '../campus_tools/sell_draft_store.dart';

/// Clears only this account's optional public listing drafts, using the same
/// serialized stores as the writers. Never clears auth, Firestore or other users.
class DeviceDraftPrivacy {
  static bool validUid(String uid) => RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(uid);
  static Set<String> keys(String uid) => !validUid(uid) ? <String>{} : {
    'wastealth.sell-draft.v1.$uid',
    for (final kind in LocalTextDraftStore.kinds)
      LocalTextDraftStore(uid, kind).key,
  };
  static Future<int> count(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return keys(uid).where(prefs.containsKey).length;
  }
  static Future<bool> clear(String uid) async {
    if (!validUid(uid)) return false;
    var ok = await SellDraftStore(uid).clear();
    for (final kind in LocalTextDraftStore.kinds) {
      if (!await LocalTextDraftStore(uid, kind).clear()) ok = false;
    }
    return ok && await count(uid) == 0;
  }
}

String _t(BuildContext c, String en, String bn) =>
    Localizations.localeOf(c).languageCode == 'bn' ? bn : en;

class DevicePrivacyScreen extends StatefulWidget {
  const DevicePrivacyScreen({super.key});
  @override
  State<DevicePrivacyScreen> createState() => _DevicePrivacyScreenState();
}
class _DevicePrivacyScreenState extends State<DevicePrivacyScreen> {
  FirebaseAuth? get _auth { try { return FirebaseAuth.instance; } catch (_) { return null; } }
  String? get _uid => _auth?.currentUser?.uid;
  late final Stream<User?>? _users = _auth?.authStateChanges();
  bool _busy = false;
  String? _resultUid;
  bool? _ok;
  Future<void> _clear(String uid) async {
    if (_busy || _uid != uid) return;
    final confirm = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: Text(_t(c, 'Remove local drafts?', 'স্থানীয় খসড়া মুছবেন?')),
      content: Text(_t(c, 'Close any open listing forms first. Only the saved draft text for this account on this device will be removed. Published posts and transactions will not change.', 'আগে খোলা লিস্টিং ফর্ম বন্ধ করুন। শুধু এই ডিভাইসে এই অ্যাকাউন্টের সংরক্ষিত খসড়া মুছবে। প্রকাশিত পোস্ট বা লেনদেন বদলাবে না।')),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text(_t(c, 'Cancel', 'বাতিল'))), FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(_t(c, 'Remove drafts', 'খসড়া মুছুন')))],
    ));
    if (!mounted || confirm != true || _uid != uid || _busy) return;
    setState(() { _busy = true; _ok = null; });
    var ok = false;
    try { ok = await DeviceDraftPrivacy.clear(uid); } catch (_) { /* Never report success on error. */ }
    if (!mounted) return;
    setState(() { _busy = false; _resultUid = uid; _ok = ok; });
  }
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(stream: _users, initialData: _auth?.currentUser, builder: (c, state) {
    final uid = state.data?.uid == _uid ? _uid : null;
    return Scaffold(appBar: AppBar(title: Text(_t(c, 'Device privacy', 'ডিভাইসের গোপনীয়তা'), maxLines: 2), toolbarHeight: MediaQuery.textScalerOf(c).scale(16)>20?80:56, actions: const [AppPreferenceActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(_t(c, 'Saved listing drafts', 'সংরক্ষিত লিস্টিং খসড়া'), style: Theme.of(c).textTheme.headlineSmall),
        const SizedBox(height: 12),
        Text(_t(c, 'Optional drafts are not encrypted. Removing them does not erase Firestore cache, account data, photos or server records. An open form can save a new draft later.', 'ঐচ্ছিক খসড়া এনক্রিপ্টেড নয়। এগুলো মোছা মানে Firestore ক্যাশ, অ্যাকাউন্ট, ছবি বা সার্ভারের তথ্য মোছা নয়। খোলা ফর্ম পরে নতুন খসড়া সংরক্ষণ করতে পারে।')),
        const SizedBox(height: 16),
        if (uid == null) Text(_t(c, 'Sign in to manage your drafts.', 'খসড়া পরিচালনা করতে লগইন করুন।')),
        if (uid != null) OutlinedButton.icon(key: const ValueKey('remove-device-drafts'), onPressed: _busy ? null : () => _clear(uid), icon: const Icon(Icons.delete_outline), label: Text(_t(c, 'Remove my saved drafts', 'আমার সংরক্ষিত খসড়া মুছুন'))),
        if (_busy) const LinearProgressIndicator(),
        if (uid != null && _resultUid == uid && _ok != null) Text(_ok! ? _t(c, 'Saved drafts removed.', 'সংরক্ষিত খসড়া মুছে গেছে।') : _t(c, 'Removal could not be fully confirmed.', 'সব খসড়া মোছা নিশ্চিত করা যায়নি।')),
      ]));
  });
}
