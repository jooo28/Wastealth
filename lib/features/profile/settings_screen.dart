// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/localization/ui_translations.dart';

import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import '../../core/localization/app_language.dart';
import '../safety/safety_screen.dart';
import 'account_security_screen.dart';
import 'device_privacy_screen.dart';
import 'device_unlock_screen.dart';
import 'account_removal_request.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9A5A50);

  // Screen-specific translations for labels missing from the shared dictionary.
  static const Map<String, String> _bangla = {
    'Request a reset link for your account': 'অ্যাকাউন্টের রিসেট লিংক চান',
    'Not available in this version': 'এই সংস্করণে চালু নয়',
    'Biometric authentication is not implemented.': 'বায়োমেট্রিক যাচাই এখনো চালু নয়।',
    'Check actual device notification permission': 'ডিভাইসের প্রকৃত নোটিফিকেশন অনুমতি দেখুন',
    'Request private account review': 'অ্যাকাউন্ট মোছার ব্যক্তিগত পর্যালোচনার আবেদন',
    'Self-service deletion not available': 'নিজে অ্যাকাউন্ট মুছতে পারবেন না',
    'Account deletion availability': 'অ্যাকাউন্ট মোছার সুবিধা',
    'Self-service deletion is not available. No account or transaction will be deleted here. An operator must review outstanding transactions and data retention first.': 'নিজে অ্যাকাউন্ট মোছার সুবিধা চালু নয়। এখানে কোনো অ্যাকাউন্ট বা লেনদেন মোছা হবে না। আগে অপারেটরকে অসম্পূর্ণ লেনদেন ও তথ্য সংরক্ষণের নিয়ম যাচাই করতে হবে।',
    'Never share passwords, OTPs, identity proofs or handover PINs.': 'পাসওয়ার্ড, ওটিপি, পরিচয়পত্র বা হস্তান্তরের পিন শেয়ার করবেন না।',
    'Language and appearance are saved on this device. Unavailable account controls are identified above.': 'ভাষা ও থিম এই ডিভাইসে সংরক্ষিত হয়। যে অ্যাকাউন্ট সুবিধাগুলো চালু নয় সেগুলো উপরে চিহ্নিত আছে।',
    'Close': 'বন্ধ করুন',
    'Change Password': 'পাসওয়ার্ড পরিবর্তন করুন',
    'Create a strong password to keep your marketplace account secure.': 'মার্কেটপ্লেস অ্যাকাউন্ট নিরাপদ রাখতে একটি শক্তিশালী পাসওয়ার্ড তৈরি করুন।',
    'Current Password': 'বর্তমান পাসওয়ার্ড',
    'New Password': 'নতুন পাসওয়ার্ড',
    'Confirm New Password': 'নতুন পাসওয়ার্ড নিশ্চিত করুন',
    'Please complete all password fields.': 'পাসওয়ার্ডের সব ঘর পূরণ করুন।',
    'New password must contain at least 6 characters.': 'নতুন পাসওয়ার্ডে কমপক্ষে ৬টি অক্ষর থাকতে হবে।',
    'New passwords do not match.': 'নতুন পাসওয়ার্ড দুটি মিলছে না।',
    'Password update will be connected to Firebase Authentication later.': 'পাসওয়ার্ড পরিবর্তনের সুবিধা পরে Firebase Authentication-এর সঙ্গে যুক্ত করা হবে।',
    'Update Password': 'পাসওয়ার্ড হালনাগাদ করুন',
    'App Language': 'অ্যাপের ভাষা',
    'Choose the language you prefer to use in Wastealth.': 'Wastealth ব্যবহারের জন্য আপনার পছন্দের ভাষা বেছে নিন।',
    'Appearance': 'অ্যাপের চেহারা',
    'Choose how Wastealth should look on your device.': 'আপনার ডিভাইসে Wastealth কেমন দেখাবে তা বেছে নিন।',
    'Default and Dark use Obsidian Gold. Light uses Moya.': 'ডিফল্ট ও ডার্ক থিমে অবসিডিয়ান গোল্ড, লাইট থিমে মোয়া থাকবে।',
    'System Default': 'অ্যাপের ডিফল্ট থিম',
    'Light': 'হালকা থিম',
    'Dark': 'গাঢ় থিম',
    'Device privacy': 'ডিভাইসের গোপনীয়তা',
    'Remove saved listing drafts': 'সংরক্ষিত লিস্টিং খসড়া মুছুন',
    'Privacy Controls': 'গোপনীয়তা নিয়ন্ত্রণ',
    'Control how your marketplace information is shared.': 'আপনার মার্কেটপ্লেসের তথ্য কীভাবে শেয়ার হবে তা নিয়ন্ত্রণ করুন।',
    'Location': 'অবস্থান',
    'Only general marketplace location will be shown publicly.': 'সবার কাছে শুধু সাধারণ মার্কেটপ্লেস অবস্থান দেখানো হবে।',
    'Contact Information': 'যোগাযোগের তথ্য',
    'Your full phone number will not be displayed publicly.': 'আপনার সম্পূর্ণ ফোন নম্বর সবার কাছে দেখানো হবে না।',
    'Marketplace Chat': 'মার্কেটপ্লেস চ্যাট',
    'Buyers and sellers can communicate through in-app chat.': 'ক্রেতা ও বিক্রেতারা অ্যাপের চ্যাটের মাধ্যমে যোগাযোগ করতে পারবেন।',
    'Delete Account?': 'অ্যাকাউন্ট মুছে ফেলবেন?',
    'Account deletion is permanent. For this prototype, no account will actually be deleted.': 'অ্যাকাউন্ট মুছে ফেলা স্থায়ী সিদ্ধান্ত। তবে এই প্রোটোটাইপে কোনো অ্যাকাউন্ট সত্যিকার অর্থে মুছে ফেলা হবে না।',
    'Cancel': 'বাতিল করুন',
    'Delete Account': 'অ্যাকাউন্ট মুছে ফেলুন',
    'Account deletion will be connected securely with Firebase later.': 'অ্যাকাউন্ট মুছে ফেলার সুবিধা পরে নিরাপদভাবে Firebase-এর সঙ্গে যুক্ত করা হবে।',
    'Settings': 'সেটিংস',
    'Your preferences': 'আপনার পছন্দসমূহ',
    'Manage security, notifications, privacy and app preferences.': 'নিরাপত্তা, নোটিফিকেশন, গোপনীয়তা ও অ্যাপের পছন্দ নিয়ন্ত্রণ করুন।',
    'Account & Security': 'অ্যাকাউন্ট ও নিরাপত্তা',
    'Update your account password': 'আপনার অ্যাকাউন্টের পাসওয়ার্ড পরিবর্তন করুন',
    'Biometric Login': 'বায়োমেট্রিক লগইন',
    'Device biometric unlock': 'ডিভাইস বায়োমেট্রিক আনলক',
    'Protect a saved session at launch': 'অ্যাপ চালুর সময় সংরক্ষিত সেশন সুরক্ষিত রাখুন',
    'Use fingerprint or face authentication': 'আঙুলের ছাপ বা মুখ শনাক্ত করে লগইন করুন',
    'Biometric login enabled for the prototype.': 'প্রোটোটাইপে বায়োমেট্রিক লগইন চালু করা হয়েছে।',
    'Biometric login disabled.': 'বায়োমেট্রিক লগইন বন্ধ করা হয়েছে।',
    'Notifications': 'নোটিফিকেশন',
    'Push Notifications': 'পুশ নোটিফিকেশন',
    'Receive app notifications': 'অ্যাপের নোটিফিকেশন পান',
    'Order Updates': 'অর্ডারের আপডেট',
    'Status, pickup and delivery updates': 'অর্ডারের অবস্থা, সংগ্রহ ও ডেলিভারির আপডেট',
    'Messages': 'মেসেজ',
    'New buyer and seller messages': 'ক্রেতা ও বিক্রেতার নতুন মেসেজ',
    'Marketplace Updates': 'মার্কেটপ্লেসের আপডেট',
    'Listing and marketplace activity': 'পণ্যের তালিকা ও মার্কেটপ্লেসের কার্যক্রম',
    'App Preferences': 'অ্যাপের পছন্দসমূহ',
    'Language': 'ভাষা',
    'Bengali': 'বাংলা',
    'Appearance updated.': 'থিম পরিবর্তন হয়েছে।',
    'Privacy': 'গোপনীয়তা',
    'Manage marketplace privacy': 'মার্কেটপ্লেসের গোপনীয়তা নিয়ন্ত্রণ করুন',
    'Blocked Users': 'ব্লক করা ব্যবহারকারী',
    'Manage blocked marketplace users': 'ব্লক করা মার্কেটপ্লেস ব্যবহারকারীদের পরিচালনা করুন',
    'Blocked Users will be connected later.': 'ব্লক করা ব্যবহারকারীদের ব্যবস্থাপনা পরে যুক্ত করা হবে।',
    'Account Management': 'অ্যাকাউন্ট ব্যবস্থাপনা',
    'Permanently remove your account': 'আপনার অ্যাকাউন্ট স্থায়ীভাবে মুছে ফেলুন',
    'Prototype only. Authentication and sensitive account actions will be securely handled through Firebase later.': 'শুধু প্রোটোটাইপ। পরিচয় যাচাই ও অ্যাকাউন্টের সংবেদনশীল কাজগুলো পরে Firebase-এর মাধ্যমে নিরাপদে পরিচালিত হবে।',
    'Language and appearance are saved on this device. Other prototype preferences apply to the current session.': 'ভাষা ও থিম এই ডিভাইসে সংরক্ষিত হয়। অন্যান্য পরীক্ষামূলক সেটিংস বর্তমান সেশনের জন্য প্রযোজ্য।',
    'Where Waste Finds Value.': 'যেখানে বর্জ্য পায় নতুন মূল্য।',
    'Version 1.0.0': 'সংস্করণ ১.০.০',
  };

  String _tr(String value) {
    if (!AppLanguage.isBangla) return value;
    return _bangla[value] ?? UiTranslations.translate(value);
  }

  String get selectedLanguage => AppLanguage.isBangla ? 'Bengali' : 'English';
  String get selectedTheme => switch (AppAppearance.mode.value) {
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
    ThemeMode.system => 'System Default',
  };

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_tr(message)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  BoxDecoration _cardDecoration({
    Color? color,
    double radius = 24,
  }) {
    color ??= _surface;
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 22,
          offset: Offset(0, 9),
        ),
      ],
    );
  }

  Widget _sheetHandle() {
    return Center(
      child: Container(
        width: 42,
        height: 4,
        decoration: BoxDecoration(
          color: _border,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  Widget _sheetTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sheetHandle(),
        const SizedBox(height: 22),
        Text(
          _tr(title),
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: _deepOlive,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _tr(subtitle),
          style: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: _mutedText,
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _sheetContainer({
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: child,
        ),
      ),
    );
  }

  void _showChangePasswordSheet() {
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const AccountPasswordScreen()));
  }

  void _showLanguageSheet() {
    final languages = ['English', 'Bengali'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return _sheetContainer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetTitle(
                'App Language',
                'Choose the language you prefer to use in Wastealth.',
              ),
              ...languages.map(
                (language) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildSelectionTile(
                    title: language,
                    selected: selectedLanguage == language,
                    onTap: () {
                      AppLanguage.setLanguage(language == 'Bengali' ? 'bn' : 'en');
                      Navigator.pop(bottomSheetContext);
                      _showMessage(language == 'Bengali'
                          ? 'বাংলা ভাষা নির্বাচন করা হয়েছে।'
                          : 'English language selected.');
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showThemeSheet() {
    final themes = [
      'System Default',
      'Light',
      'Dark',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return _sheetContainer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetTitle(
                'Appearance',
                'Default and Dark use Obsidian Gold. Light uses Moya.',
              ),
              ...themes.map(
                (theme) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildSelectionTile(
                    title: _tr(theme),
                    selected: selectedTheme == theme,
                    onTap: () {
                      AppAppearance.setMode(switch (theme) {
                        'Light' => ThemeMode.light,
                        'Dark' => ThemeMode.dark,
                        _ => ThemeMode.system,
                      });
                      Navigator.pop(bottomSheetContext);
                      _showMessage('Appearance updated.');
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPrivacySheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return _sheetContainer(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetTitle(
                'Privacy Controls',
                'Control how your marketplace information is shared.',
              ),
              _buildPrivacyInfo(
                icon: Icons.location_on_outlined,
                title: 'Location',
                description:
                    'Only general marketplace location will be shown publicly.',
              ),
              const SizedBox(height: 10),
              _buildPrivacyInfo(
                icon: Icons.phone_outlined,
                title: 'Contact Information',
                description:
                    'Your full phone number will not be displayed publicly.',
              ),
              const SizedBox(height: 10),
              _buildPrivacyInfo(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'Marketplace Chat',
                description:
                    'Buyers and sellers can communicate through in-app chat.',
              ),
              const SizedBox(height: 18),
              _buildSecurityNotice(),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteAccountDialog() {
    if (AccountRemovalRequest.enabled) {
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const AccountRemovalRequest()));
      return;
    }
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(_tr('Account deletion availability')),
      content: Text(_tr('Self-service deletion is not available. No account or transaction will be deleted here. An operator must review outstanding transactions and data retention first.')),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(_tr('Close')))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppAppearance.mode,
      builder: (context, _, _) => _buildSettings(context),
    );
  }

  Widget _buildSettings(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back_rounded,
            color: _deepOlive,
          ),
        ),
        title: Text(
                  _tr('Settings'),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _deepOlive,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 35),
          children: [
            Text(
                  _tr('Your preferences'),
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: _deepOlive,
              ),
            ),
            const SizedBox(height: 7),
            Text(
                  _tr('Manage security, notifications, privacy and app preferences.'),
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: _mutedText,
              ),
            ),
            const SizedBox(height: 27),

            _sectionTitle('Account & Security'),
            const SizedBox(height: 11),
            _settingsContainer(
              children: [
                _navigationTile(
                  icon: Icons.lock_outline_rounded,
                  title: 'Change Password',
                  subtitle: 'Request a reset link for your account',
                  onTap: _showChangePasswordSheet,
                ),
                _divider(),
                _navigationTile(
                  icon: Icons.fingerprint_rounded,
                  title: 'Device biometric unlock',
                  subtitle: 'Protect a saved session at launch',
                  onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const DeviceUnlockSettings())),
                ),
              ],
            ),
            const SizedBox(height: 26),

            _sectionTitle('Notifications'),
            const SizedBox(height: 11),
            _settingsContainer(
              children: [
                _navigationTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Push Notifications',
                  subtitle: 'Check actual device notification permission',
                  onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const NotificationPermissionScreen())),
                ),
              ],
            ),
            const SizedBox(height: 26),

            _sectionTitle('App Preferences'),
            const SizedBox(height: 11),
            _settingsContainer(
              children: [
                _navigationTile(
                  icon: Icons.language_rounded,
                  title: 'Language',
                  subtitle: selectedLanguage,
                  onTap: _showLanguageSheet,
                ),
                _divider(),
                _navigationTile(
                  icon: Icons.palette_outlined,
                  title: 'Appearance',
                  subtitle: _tr(selectedTheme),
                  onTap: _showThemeSheet,
                ),
              ],
            ),
            const SizedBox(height: 26),

            _sectionTitle('Privacy'),
            const SizedBox(height: 11),
            _settingsContainer(
              children: [
                _navigationTile(
                  icon: Icons.shield_outlined,
                  title: 'Privacy Controls',
                  subtitle: 'Manage marketplace privacy',
                  onTap: _showPrivacySheet,
                ),
                _divider(),
                _navigationTile(
                  icon: Icons.lock_outline,
                  title: 'Device privacy',
                  subtitle: 'Remove saved listing drafts',
                  onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const DevicePrivacyScreen())),
                ),
                _divider(),
                _navigationTile(
                  icon: Icons.block_outlined,
                  title: 'Blocked Users',
                  subtitle: 'Manage blocked marketplace users',
                  onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const SafetyCenter())),
                ),
              ],
            ),
            const SizedBox(height: 26),

            _sectionTitle('Account Management'),
            const SizedBox(height: 11),
            Container(
              decoration: _cardDecoration(),
              child: _navigationTile(
                icon: Icons.delete_forever_outlined,
                title: 'Delete Account',
                subtitle: AccountRemovalRequest.enabled ? 'Request private account review' : 'Self-service deletion not available',
                danger: true,
                onTap: _showDeleteAccountDialog,
              ),
            ),
            const SizedBox(height: 24),
            _buildPrototypeNotice(),
            const SizedBox(height: 25),
            Center(
              child: Column(
                children: [
                  Text(
                  _tr('Wastealth'),
                    style: TextStyle(
                  fontFamily: 'Erhofa',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _olive,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                  _tr('Where Waste Finds Value.'),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: _mutedText,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                  _tr('Version 1.0.0'),
                    style: TextStyle(
                      fontSize: 9.5,
                      color: AppAppearance.color(0xFF8B877B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      _tr(title),
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: _deepOlive,
      ),
    );
  }

  Widget _settingsContainer({
    required List<Widget> children,
  }) {
    return Container(
      decoration: _cardDecoration(),
      child: Column(children: children),
    );
  }

  Widget _navigationTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: danger
                      ? AppAppearance.color(0xFFF0DDD6)
                      : _softOlive,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: danger ? _danger : _olive,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _tr(title),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: danger ? _danger : _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _tr(subtitle),
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.3,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: danger
                    ? AppAppearance.color(0xFFD98A87)
                    : _mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() {
    return Padding(
      padding: EdgeInsets.only(left: 71, right: 14),
      child: Divider(
        height: 1,
        thickness: 1,
        color: AppAppearance.color(0xFFE5DCCF),
      ),
    );
  }

  Widget _buildSelectionTile({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? _olive : _border,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _tr(title),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _deepOlive,
                  ),
                ),
              ),
              Container(
                width: 23,
                height: 23,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? _olive
                      : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? _olive
                        : AppAppearance.color(0xFFC5CAC6),
                  ),
                ),
                child: selected
                    ?  Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: AppAppearance.color(0xFFFFFFFF),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrivacyInfo({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _softOlive,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 20,
              color: _olive,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tr(title),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _tr(description),
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.45,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _sand,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            size: 18,
            color: AppAppearance.color(0xFF8B7144),
          ),
          SizedBox(width: 9),
          Expanded(
            child: Text(
                  _tr('Never share passwords, OTPs, identity proofs or handover PINs.'),
              style: TextStyle(
                fontSize: 10.5,
                height: 1.45,
                color: AppAppearance.color(0xFF6D5A3C),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrototypeNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _softOlive,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: _olive,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
                  _tr('Language and appearance are saved on this device. Unavailable account controls are identified above.'),
              style: TextStyle(
                fontSize: 10.5,
                height: 1.5,
                color: _olive,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
