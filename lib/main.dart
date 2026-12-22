// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'core/localization/app_language.dart';
import 'core/release/runtime_ui_flags.dart';
import 'core/constants/app_appearance.dart';
import 'core/notifications/push_notification_service.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'features/splash/splash_screen.dart';

// Enable local Firebase emulators explicitly when running Flutter.
//
// Android Emulator:
// flutter run --dart-define=USE_FIREBASE_EMULATORS=true
//
// Normal production Firebase:
// flutter run
const bool _useFirebaseEmulators = bool.fromEnvironment(
  'USE_FIREBASE_EMULATORS',
  defaultValue: false,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Render a Flutter frame immediately instead of waiting indefinitely on
  // Firebase/SharedPreferences while Android's native splash stays visible.
  runApp(const _StartupGate());
}

class _StartupGate extends StatefulWidget {
  const _StartupGate();

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  late Future<void> _startup;

  @override
  void initState() {
    super.initState();
    _startup = _initializeServices();
  }

  Future<void> _initializeServices() async {
    await AppLanguage.initialize().timeout(const Duration(seconds: 10), onTimeout: () {});
    await AppAppearance.initialize().timeout(const Duration(seconds: 10), onTimeout: () {});
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 20));

    if (_useFirebaseEmulators) {
      if (kReleaseMode) {
        throw StateError('Firebase emulators cannot be enabled in release mode.');
      }
      const emulatorHost = '10.0.2.2';
      await FirebaseAuth.instance
          .useAuthEmulator(emulatorHost, 9099)
          .timeout(const Duration(seconds: 10));
      FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8085);
      debugPrint('Firebase emulators enabled');
    }


    // Notifications are best-effort and must never block app startup.
    if (!_useFirebaseEmulators) {
      unawaited(PushNotificationService.instance.start());
      unawaited(RuntimeUiFlags.refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep one Flutter splash route alive while services and the brand animation
    // complete. A retry changes only the initialization future, not the route.
    return Waste2WealthApp(startup: _startup, onRetry: () => setState(() {
      _startup = _initializeServices();
    }));
  }
}

class Waste2WealthApp extends StatelessWidget {
  const Waste2WealthApp({super.key, this.startup, this.onRetry});

  final Future<void>? startup;
  final VoidCallback? onRetry;

  static const Color background = Color(0xFFF3EBDD);
  static const Color surface = Color(0xFFF8F2E8);
  static const Color olive = Color(0xFF596047);
  static const Color deepOlive = Color(0xFF343A2B);
  static const Color softOlive = Color(0xFFD9D7C4);
  static const Color paleOlive = Color(0xFFE8E4D5);
  static const Color sand = Color(0xFFE5D4BC);
  static const Color warmGold = Color(0xFFC5A56A);
  static const Color text = Color(0xFF34372E);
  static const Color mutedText = Color(0xFF777468);
  static const Color border = Color(0xFFDCD1C1);

  ThemeData _buildTheme(bool dark, String appFont, bool isBangla) {
    final background = AppAppearance.color(Waste2WealthApp.background.toARGB32(), dark: dark);
    final surface = AppAppearance.color(Waste2WealthApp.surface.toARGB32(), dark: dark);
    final olive = AppAppearance.color(Waste2WealthApp.olive.toARGB32(), dark: dark);
    final deepOlive = AppAppearance.color(Waste2WealthApp.deepOlive.toARGB32(), dark: dark);
    final softOlive = AppAppearance.color(Waste2WealthApp.softOlive.toARGB32(), dark: dark);
    final paleOlive = AppAppearance.color(Waste2WealthApp.paleOlive.toARGB32(), dark: dark);
    final warmGold = AppAppearance.color(Waste2WealthApp.warmGold.toARGB32(), dark: dark);
    final text = AppAppearance.color(Waste2WealthApp.text.toARGB32(), dark: dark);
    final mutedText = AppAppearance.color(Waste2WealthApp.mutedText.toARGB32(), dark: dark);
    final border = AppAppearance.color(Waste2WealthApp.border.toARGB32(), dark: dark);
    final ColorScheme seededScheme = ColorScheme.fromSeed(
      seedColor: olive,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: olive,
      onPrimary: dark ? background : surface,
      secondary: warmGold,
      onSecondary: dark ? background : deepOlive,
      onError: dark ? background : surface,
      surface: surface,
      onSurface: text,
      error: AppAppearance.color(0xFF9C514B, dark: dark),
    );

    // Explicit light roles keep Material 3 components (including tonal
    // buttons, menus, badges, dialogs, sheets and navigation) out of Sage.
    // Leave the established dark ColorScheme exactly as it was.
    final colorScheme = dark ? seededScheme : seededScheme.copyWith(
      primaryContainer: softOlive,
      onPrimaryContainer: deepOlive,
      secondaryContainer: const Color(0xFFE5D4BC),
      onSecondaryContainer: deepOlive,
      tertiary: const Color(0xFF806A3E),
      onTertiary: surface,
      tertiaryContainer: const Color(0xFFF1E6C9),
      onTertiaryContainer: deepOlive,
      surfaceDim: AppAppearance.moyaCard,
      surfaceBright: surface,
      surfaceContainerLowest: surface,
      surfaceContainerLow: const Color(0xFFF5EEDF),
      surfaceContainer: background,
      surfaceContainerHigh: AppAppearance.moyaCard,
      surfaceContainerHighest: AppAppearance.moyaCardSoft,
      onSurfaceVariant: const Color(0xFF666257),
      outline: mutedText,
      outlineVariant: border,
      inverseSurface: deepOlive,
      onInverseSurface: surface,
      inversePrimary: softOlive,
      surfaceTint: Colors.transparent,
    );

    return ThemeData(
        fontFamily: appFont,
        fontFamilyFallback: isBangla ? const ['Gyst'] : const ['AnekBangla'],
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: background,
        splashFactory: InkRipple.splashFactory,

        appBarTheme: AppBarTheme(
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          backgroundColor: background,
          foregroundColor: deepOlive,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            fontFamily: appFont,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: deepOlive,
          ),
          iconTheme: IconThemeData(
            color: deepOlive,
          ),
        ),

        textTheme:  TextTheme(
          headlineLarge: TextStyle(
            color: deepOlive,
            fontWeight: FontWeight.w800,
          ),
          headlineMedium: TextStyle(
            color: deepOlive,
            fontWeight: FontWeight.w800,
          ),
          headlineSmall: TextStyle(
            color: deepOlive,
            fontWeight: FontWeight.w800,
          ),
          titleLarge: TextStyle(
            color: deepOlive,
            fontWeight: FontWeight.w700,
          ),
          titleMedium: TextStyle(
            color: deepOlive,
            fontWeight: FontWeight.w700,
          ),
          titleSmall: TextStyle(
            color: deepOlive,
            fontWeight: FontWeight.w600,
          ),
          bodyLarge: TextStyle(
            color: text,
          ),
          bodyMedium: TextStyle(
            color: text,
          ),
          bodySmall: TextStyle(
            color: mutedText,
          ),
        ),

        textSelectionTheme:
             TextSelectionThemeData(
          cursorColor: olive,
          selectionColor: softOlive,
          selectionHandleColor: olive,
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          contentPadding:
              const EdgeInsets.symmetric(
            horizontal: 17,
            vertical: 16,
          ),
          hintStyle:  TextStyle(
            color: mutedText,
            fontSize: 13,
          ),
          labelStyle:  TextStyle(
            color: mutedText,
          ),
          floatingLabelStyle:  TextStyle(
            color: olive,
            fontWeight: FontWeight.w600,
          ),
          prefixIconColor: olive,
          suffixIconColor: mutedText,
          border: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(18),
            borderSide:  BorderSide(
              color: border,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(18),
            borderSide:  BorderSide(
              color: border,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(18),
            borderSide:  BorderSide(
              color: olive,
              width: 1.4,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(18),
            borderSide:  BorderSide(
              color: AppAppearance.color(0xFF9C514B, dark: dark),
            ),
          ),
          focusedErrorBorder:
              OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(18),
            borderSide:  BorderSide(
              color: AppAppearance.color(0xFF9C514B, dark: dark),
              width: 1.4,
            ),
          ),
        ),

        elevatedButtonTheme:
            ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: olive,
            foregroundColor: dark ? background : surface,
            minimumSize: const Size(0, 52),
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        outlinedButtonTheme:
            OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: olive,
            minimumSize: const Size(0, 52),
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 14,
            ),
            side:  BorderSide(
              color: border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: olive,
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(13),
            ),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        cardTheme: CardThemeData(
          elevation: 0,
          color: surface,
          surfaceTintColor: Colors.transparent,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(22),
            side:  BorderSide(
              color: border,
            ),
          ),
        ),

        dividerTheme:
             DividerThemeData(
          color: border,
          thickness: 1,
          space: 1,
        ),

        chipTheme: ChipThemeData(
          backgroundColor: surface,
          selectedColor: dark ? olive : softOlive,
          disabledColor: paleOlive,
          side:  BorderSide(
            color: border,
          ),
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(30),
          ),
          labelStyle:  TextStyle(
            color: deepOlive,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          secondaryLabelStyle:
               TextStyle(
            color: dark ? background : deepOlive,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 5,
          ),
        ),

        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: deepOlive,
          contentTextStyle:  TextStyle(
            color: surface,
          ),
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(15),
          ),
          insetPadding:
              const EdgeInsets.all(16),
        ),

        dialogTheme: DialogThemeData(
          elevation: 0,
          backgroundColor: background,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(28),
          ),
        ),

        bottomSheetTheme:
             BottomSheetThemeData(
          backgroundColor: background,
          surfaceTintColor: Colors.transparent,
          modalBackgroundColor:
              Colors.transparent,
          showDragHandle: false,
        ),

        progressIndicatorTheme:
             ProgressIndicatorThemeData(
          color: olive,
          linearTrackColor: softOlive,
          circularTrackColor: softOlive,
        ),

        iconTheme:  IconThemeData(
          color: deepOlive,
        ),

        floatingActionButtonTheme:
             FloatingActionButtonThemeData(
          backgroundColor: olive,
          foregroundColor: dark ? background : surface,
          elevation: 0,
          focusElevation: 0,
          hoverElevation: 0,
          highlightElevation: 0,
        ),

        pageTransitionsTheme:
            const PageTransitionsTheme(
          builders: {
            TargetPlatform.android:
                _MoyaPageTransitionsBuilder(),
            TargetPlatform.iOS:
                _MoyaPageTransitionsBuilder(),
            TargetPlatform.windows:
                _MoyaPageTransitionsBuilder(),
            TargetPlatform.macOS:
                _MoyaPageTransitionsBuilder(),
            TargetPlatform.linux:
                _MoyaPageTransitionsBuilder(),
          },
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLanguage.locale,
      builder: (context, activeLocale, _) {
        final isBangla = activeLocale.languageCode == 'bn';
        final appFont = isBangla ? 'AnekBangla' : 'Gyst';
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: AppAppearance.mode,
          builder: (context, mode, _) => MaterialApp(
            locale: activeLocale,
            supportedLocales: const [Locale('en'), Locale('bn')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            debugShowCheckedModeBanner: false,
            title: 'Wastealth',
            theme: _buildTheme(false, appFont, isBangla),
            darkTheme: _buildTheme(true, appFont, isBangla),
            themeMode: AppAppearance.effectiveMode(mode),
            themeAnimationDuration: Duration.zero,
            home: SplashScreen(startup: startup, onRetry: onRetry),
          ),
        );
      },
    );
  }

}

class _MoyaPageTransitionsBuilder
    extends PageTransitionsBuilder {
  const _MoyaPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.settings.name == Navigator.defaultRouteName) {
      return child;
    }

    final Animation<double> curvedAnimation =
        CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final Animation<Offset> slideAnimation =
        Tween<Offset>(
      begin: const Offset(0.055, 0),
      end: Offset.zero,
    ).animate(curvedAnimation);

    final Animation<double> fadeAnimation =
        Tween<double>(
      begin: 0,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: animation,
        curve: const Interval(
          0,
          0.85,
          curve: Curves.easeOut,
        ),
      ),
    );

    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: slideAnimation,
        child: child,
      ),
    );
  }
}
