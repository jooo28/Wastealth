import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/release/device_unlock.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../main_navigation/main_navigation_screen.dart';
import '../onboarding/onboarding_screen.dart';

String _t(BuildContext c, String en, String bn) => Localizations.localeOf(c).languageCode == 'bn' ? bn : en;

class DeviceUnlockSettings extends StatefulWidget {
  const DeviceUnlockSettings({super.key});
  @override
  State<DeviceUnlockSettings> createState() => _DeviceUnlockSettingsState();
}
class _DeviceUnlockSettingsState extends State<DeviceUnlockSettings> {
  late final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  bool? _enabled;
  bool _available = false;
  bool _busy = false;
  bool _failed = false;
  bool get _same => _uid != null && FirebaseAuth.instance.currentUser?.uid == _uid;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final enabled = _same && await DeviceUnlock.isEnabled(_uid!);
      final available = await DeviceUnlock.available();
      if (mounted) setState(() { _enabled = enabled; _available = available; });
    } catch (_) { if (mounted) setState(() { _enabled = null; _failed = true; }); }
  }
  Future<void> _change(bool enabled) async {
    if (_busy || !_same || !_available) return;
    setState(() { _busy = true; _failed = false; });
    try {
      final ok = await DeviceUnlock.authenticate(bangla: Localizations.localeOf(context).languageCode == 'bn');
      if (!mounted || !_same) return;
      if (!ok || !await DeviceUnlock.setEnabled(_uid!, enabled)) {
        if (mounted) setState(() => _failed = true);
        return;
      }
      if (mounted && _same) setState(() => _enabled = enabled);
    } catch (_) { if (mounted) setState(() => _failed = true); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_t(context, 'Device biometric unlock', 'ডিভাইস বায়োমেট্রিক আনলক')), actions: const [AppPreferenceActions()]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Icon(Icons.fingerprint, size: 52),
      Text(_t(context, 'Optional protection for a saved session at app launch. Supported on Android 11+ with enrolled strong biometrics. It does not replace Firebase sign-in, student verification or transaction authorization, and does not lock the app on every resume.', 'অ্যাপ চালুর সময় সংরক্ষিত সেশনের ঐচ্ছিক সুরক্ষা। Android 11+ এবং নিবন্ধিত শক্তিশালী বায়োমেট্রিক প্রয়োজন। এটি Firebase লগইন, শিক্ষার্থী যাচাই বা লেনদেন অনুমোদনের বিকল্প নয়; প্রতিবার অ্যাপে ফেরার সময় লক করে না।')),
      if (_same && _enabled != null) SwitchListTile(value: _enabled!, onChanged: _available && !_busy ? _change : null, title: Text(_t(context, 'Protect saved session at launch', 'অ্যাপ চালুতে সংরক্ষিত সেশন সুরক্ষিত রাখুন'))),
      if (!_available) Text(_t(context, 'Biometrics unavailable. You can always sign out and sign in normally.', 'বায়োমেট্রিক পাওয়া যাচ্ছে না। স্বাভাবিকভাবে লগআউট ও লগইন করা যাবে।')),
      if (_busy) const LinearProgressIndicator(),
      if (_failed) Text(_t(context, 'Change was not confirmed.', 'পরিবর্তন নিশ্চিত হয়নি।')),
    ]));
}

/// Entry point only for opted-in saved sessions. No private screen is mounted
/// until local verification succeeds or the user signs out and signs in again.
class SavedSessionUnlockScreen extends StatefulWidget {
  const SavedSessionUnlockScreen({super.key, required this.uid});
  final String uid;
  @override
  State<SavedSessionUnlockScreen> createState() => _SavedSessionUnlockScreenState();
}
class _SavedSessionUnlockScreenState extends State<SavedSessionUnlockScreen> {
  bool _busy = false;
  bool _failed = false;
  Future<void> _unlock() async {
    if (_busy) return;
    setState(() { _busy = true; _failed = false; });
    final ok = await DeviceUnlock.authenticate(bangla: Localizations.localeOf(context).languageCode == 'bn');
    if (!mounted) return;
    if (ok && FirebaseAuth.instance.currentUser?.uid == widget.uid) {
      Navigator.of(context).pushAndRemoveUntil<void>(MaterialPageRoute(builder: (_) => const MainNavigationScreen()), (_) => false);
      return;
    }
    setState(() { _busy = false; _failed = true; });
  }
  Future<void> _signOut() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      if (FirebaseAuth.instance.currentUser != null) throw StateError('Sign-out unconfirmed');
      try { await DeviceUnlock.setEnabled(widget.uid, false); } catch (_) { /* Session is already signed out. */ }
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil<void>(MaterialPageRoute(builder: (_) => const OnboardingScreen()), (_) => false);
    } catch (_) { if (mounted) setState(() { _busy = false; _failed = true; }); }
  }
  @override
  Widget build(BuildContext context) => PopScope(canPop: false, child: Scaffold(
    appBar: AppBar(title: Text(_t(context, 'Unlock Wastealth', 'Wastealth আনলক করুন')), automaticallyImplyLeading: false, actions: const [AppPreferenceActions()]),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.lock_outline, size: 64),
      const SizedBox(height: 16),
      Text(_t(context, 'Verify this device to continue your saved session, or sign out and use your account sign-in.', 'সংরক্ষিত সেশন চালাতে ডিভাইস যাচাই করুন, অথবা লগআউট করে অ্যাকাউন্টে লগইন করুন।')),
      FilledButton(onPressed: _busy ? null : _unlock, child: Text(_t(context, 'Unlock with biometrics', 'বায়োমেট্রিক দিয়ে আনলক'))),
      OutlinedButton(onPressed: _busy ? null : _signOut, child: Text(_t(context, 'Sign out and sign in again', 'লগআউট করে আবার লগইন'))),
      if (_busy) const LinearProgressIndicator(),
      if (_failed) Text(_t(context, 'Access not confirmed. Retry or use account sign-in.', 'প্রবেশ নিশ্চিত হয়নি। আবার চেষ্টা করুন অথবা অ্যাকাউন্টে লগইন করুন।')),
    ])));
}
