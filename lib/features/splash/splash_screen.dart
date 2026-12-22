import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/localization/ui_translations.dart';
import '../../core/release/device_unlock.dart';
import '../../core/widgets/wastealth_brand.dart';
import '../main_navigation/main_navigation_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../profile/device_unlock_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.startup, this.onRetry});

  final Future<void>? startup;
  final VoidCallback? onRetry;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro;
  bool _ready = false;
  bool _failed = false;
  bool _navigating = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(vsync: this, duration: WastealthBrandIntro.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _maybeContinue();
      });
    _observeStartup();
  }

  void _observeStartup() {
    final generation = ++_generation;
    final startup = widget.startup;
    _failed = false;
    _ready = startup == null;
    startup?.then<void>((_) {
      if (!mounted || generation != _generation) return;
      setState(() => _ready = true);
      _maybeContinue();
    }, onError: (Object error, StackTrace stack) {
      if (!mounted || generation != _generation) return;
      setState(() => _failed = true);
    });
  }

  @override
  void didUpdateWidget(covariant SplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startup != widget.startup) {
      _observeStartup();
      _maybeContinue();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.stop();
      _intro.value = 1;
      _maybeContinue();
    } else if (_intro.value == 0 && !_intro.isAnimating) {
      _intro.forward();
    }
  }

  void _maybeContinue() {
    if (!_ready || _failed || !_intro.isCompleted || _navigating) return;
    _navigating = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkLoginStatus();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Future<void> _checkLoginStatus() async {
    if (!mounted) return;

    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    Widget destination = const OnboardingScreen();
    if (currentUser != null) {
      var locked = false;
      try { locked = await DeviceUnlock.isEnabled(currentUser.uid); }
      catch (_) { locked = DeviceUnlock.supportedPlatform; }
      if (!mounted) return;
      if (FirebaseAuth.instance.currentUser?.uid == currentUser.uid) {
        destination = locked ? SavedSessionUnlockScreen(uid: currentUser.uid) : const MainNavigationScreen();
      }
    }
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (context) => destination,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final code = Localizations.localeOf(context).languageCode;
    String tr(String text) => UiTranslations.translate(text, languageCode: code);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: _failed ? Column(mainAxisSize: MainAxisSize.min, children: [
          const WastealthBrandMark(size: 104),
          const SizedBox(height: 16),
          Text(tr('Wastealth could not start'), textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(tr('Unable to start the app. Please try again.'), textAlign: TextAlign.center),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: widget.onRetry, child: Text(tr('Retry'))),
        ]) : AnimatedBuilder(animation: _intro, builder: (context, child) =>
          WastealthBrandIntro(
            elapsed: _intro.value * WastealthBrandIntro.duration.inMilliseconds,
            slogan: tr('Reuse More. Spend Less.'),
            waiting: _intro.isCompleted && !_ready,
          )),
      ))),
    );
  }
}
