import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/core/widgets/item_photo.dart';
import 'package:waste2wealth/features/campus_tools/local_diagnostics.dart';
import 'package:waste2wealth/features/campus_tools/sustainability_impact.dart';
import 'onboarding_ui_test.dart' as harness;

void main() {
  final now = DateTime.utc(2026, 11, 30, 12);
  Map<String, dynamic> payload() => {'version': 1, 'since': Timestamp.fromDate(now.subtract(const Duration(days: 14))), 'asOf': Timestamp.fromDate(now.subtract(const Duration(hours: 1))), for (final key in ImpactSnapshot.metrics) key: 2};
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
  });
  test('valid impact projection contains only canonical count fields', () {
    final parsed = ImpactSnapshot.parse({...payload(), 'privateNote': 'private'}, now)!;
    expect(parsed.counts.keys.toSet(), ImpactSnapshot.metrics.toSet());
    expect(parsed.counts.values, everyElement(2));
    expect(() => parsed.counts['trades'] = 8, throwsUnsupportedError);
  });
  test('expired future and malformed reports are never shown as zero impact', () {
    expect(ImpactSnapshot.parse(null, now), isNull);
    expect(ImpactSnapshot.parse({...payload(), 'asOf': Timestamp.fromDate(now.subtract(const Duration(days: 7)))}, now), isNull);
    expect(ImpactSnapshot.parse({...payload(), 'asOf': Timestamp.fromDate(now.add(const Duration(seconds: 1)))}, now), isNull);
    expect(ImpactSnapshot.parse({...payload(), 'since': Timestamp.fromDate(now)}, now), isNull);
    expect(ImpactSnapshot.parse({...payload(), 'trades': -1}, now), isNull);
    expect(ImpactSnapshot.parse({...payload(), 'trades': '2'}, now), isNull);
    final missing = payload()..remove('trades');
    expect(ImpactSnapshot.parse(missing, now), isNull);
  });
  test('diagnostics count slow frames once and clear all counters', () {
    final counters = DiagnosticCounters();
    counters.recordFrame(const Duration(milliseconds: 8), const Duration(milliseconds: 9));
    counters.recordFrame(const Duration(milliseconds: 20), const Duration(milliseconds: 25));
    counters.recordFrame(const Duration(milliseconds: 4), const Duration(milliseconds: 18));
    counters.recordError();
    expect(counters.frames, 3);
    expect(counters.slowFrames, 2);
    expect(counters.frameworkErrors, 1);
    counters.reset();
    expect([counters.frames, counters.slowFrames, counters.frameworkErrors], [0, 0, 0]);
  });
  for (final dark in [false, true]) {
    for (final bn in [false, true]) {
      testWidgets('impact summary and refresh remain reachable at 320x480 1.6x: $dark $bn', (tester) async {
        harness.size(tester, const Size(320, 480));
        AppLanguage.locale.value = Locale(bn ? 'bn' : 'en');
        AppAppearance.mode.value = dark ? ThemeMode.dark : ThemeMode.light;
        var refreshes = 0;
        await tester.pumpWidget(harness.host(scale: 1.6, home: Scaffold(body: ImpactSummaryView(snapshot: ImpactSnapshot.parse(payload(), now), onRefresh: () => refreshes++))));
        await tester.pumpAndSettle();
        final button = find.byKey(const ValueKey('impact-refresh'));
        await tester.scrollUntilVisible(button.hitTestable(), 160, scrollable: find.descendant(of: find.byType(ImpactSummaryView), matching: find.byType(Scrollable)), maxScrolls: 35);
        await tester.pumpAndSettle();
        expect(button.hitTestable(), findsOneWidget);
        await tester.tap(button.hitTestable());
        await tester.pumpAndSettle();
        expect(refreshes, 1);
        expect(tester.takeException(), isNull);
        // Start a fresh host so the previous summary's scroll position cannot
        // affect the guest view. Its large-text hero may occupy the viewport.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.pumpWidget(harness.host(scale: 1.6, home: const SustainabilityImpactScreen()));
        await tester.pumpAndSettle();
        final guestView = find.descendant(
          of: find.byType(SustainabilityImpactScreen),
          matching: find.byType(ImpactSummaryView),
        );
        expect(guestView, findsOneWidget);
        final guestState = tester.widget<ImpactSummaryView>(guestView);
        expect(guestState.guest, isTrue);
        expect(guestState.snapshot, isNull);
        expect(guestState.onRefresh, isNull);
        expect(find.byKey(const ValueKey('impact-refresh')), findsNothing);
        final guestMessage = find.descendant(
          of: guestView,
          matching: find.text(bn ? 'অবদান দেখতে লগইন করুন।' : 'Sign in to view your contribution.'),
        );
        final guestScrollable = find.descendant(
          of: guestView,
          matching: find.byType(Scrollable),
        );
        expect(guestScrollable, findsOneWidget);
        await tester.scrollUntilVisible(guestMessage.hitTestable(), 120,
          scrollable: guestScrollable, maxScrolls: 35);
        await tester.pumpAndSettle();
        expect(guestMessage.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('invalid public photo does not start image loading', (tester) async {
    await tester.pumpWidget(harness.host(home: const PublicPhotoViewer(url: 'https://example.com/private.jpg')));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(find.text('Photo unavailable.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('diagnostic hook delegates existing handler and restores it on stop', (tester) async {
    final service = LocalDiagnostics.instance;
    final original = FlutterError.onError;
    var delegated = 0;
    void previous(FlutterErrorDetails details) { delegated++; }
    FlutterError.onError = previous;
    try {
      service.start();
      FlutterError.onError!(FlutterErrorDetails(exception: StateError('synthetic test')));
      expect(service.counters.frameworkErrors, 1);
      expect(delegated, 1);
      service.stop();
      expect(identical(FlutterError.onError, previous), isTrue);
      expect(service.counters.frameworkErrors, 0);
    } finally {
      service.stop();
      FlutterError.onError = original;
    }
  });
  testWidgets('local diagnostic screen starts disabled without changing error hook', (tester) async {
    final before = FlutterError.onError;
    await tester.pumpWidget(harness.host(home: const LocalDiagnosticsScreen()));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(find.byKey(const ValueKey('diagnostics-switch'))).value, isFalse);
    expect(identical(FlutterError.onError, before), isTrue);
    expect(tester.takeException(), isNull);
  });
}
