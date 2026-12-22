import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/features/campus_tools/local_text_draft.dart';
import 'package:waste2wealth/features/campus_tools/notification_activity_destination.dart';
import 'package:waste2wealth/features/discovery/discovery_screen.dart';
import 'package:waste2wealth/features/profile/account_security_screen.dart';
import 'onboarding_ui_test.dart' as harness;

void main() {
  final now = DateTime.utc(2026, 11, 30, 12);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLanguage.locale.value = const Locale('en');
    AppAppearance.mode.value = ThemeMode.light;
  });
  test('notification route allowlist rejects malformed and cross-kind destinations', () {
    for (final source in ['lending_loans', 'swap_offers', 'campus_posts', 'campus_sos']) {
      expect(NotificationActivityTarget.parse(source, 'record_1', 'campus_activity'), isNotNull);
    }
    expect(NotificationActivityTarget.parse('lending_loans', 'loan1', 'loan_due'), isNotNull);
    expect(NotificationActivityTarget.parse('campus_sos', 'sos1', 'campus_sos'), isNotNull);
    expect(NotificationActivityTarget.parse('swap_offers', 'id', 'loan_due'), isNull);
    expect(NotificationActivityTarget.parse('users', 'id', 'campus_activity'), isNull);
    expect(NotificationActivityTarget.parse('campus_posts', '../id', 'campus_activity'), isNull);
    expect(NotificationActivityTarget.parse('campus_posts', 'id', 'new_message'), isNull);
    expect(NotificationActivityTarget.parse(null, null, 'campus_activity'), isNull);
    expect(NotificationActivityTarget.parse('campus_posts', List.filled(101, 'a').join(), 'campus_activity'), isNull);
  });
  test('transaction deep links require current canonical membership', () {
    for (final entry in [
      ('lending_loans', 'lenderId', 'borrowerId'),
      ('swap_offers', 'ownerId', 'proposerId'),
      ('campus_posts', 'ownerId', 'selectedUid'),
      ('campus_sos', 'ownerId', 'selectedUid'),
    ]) {
      final target = NotificationActivityTarget.parse(entry.$1, 'id', 'campus_activity')!;
      final data = {entry.$2:'student-a', entry.$3:'student-b', 'status':'selected', 'expiresAt':Timestamp.fromDate(now.add(const Duration(minutes:1)))};
      expect(target.canOpen(data, 'student-a', now), isTrue);
      expect(target.canOpen(data, 'student-b', now), isTrue);
      expect(target.canOpen(data, 'outsider', now), isFalse);
      expect(target.canOpen(data, '', now), isFalse);
    }
  });
  test('broadcast SOS requires valid open non-expired request for outsiders', () {
    final target = NotificationActivityTarget.parse('campus_sos', 'sos1', 'campus_sos')!;
    final data = <String,dynamic>{'ownerId':'student-a','status':'open','expiresAt':Timestamp.fromDate(now.add(const Duration(minutes:1)))};
    expect(target.canOpen(data, 'student-b', now), isTrue);
    expect(target.canOpen({...data, 'status':'selected'}, 'student-b', now), isFalse);
    expect(target.canOpen({...data, 'expiresAt':Timestamp.fromDate(now)}, 'student-b', now), isFalse);
    expect(target.canOpen({...data, 'expiresAt':'invalid'}, 'student-b', now), isFalse);
    expect(SosExpiry.isActive(null, now), isFalse);
    expect(SosExpiry.isActive('bad', now), isFalse);
    expect(SosExpiry.isActive(Timestamp.fromDate(now), now), isFalse);
    expect(SosExpiry.isActive(data['expiresAt'], now), isTrue);
  });
  test('SOS draft is text-only, scoped and bounded; lost/found still excluded', () async {
    final draft = LocalTextDraftStore('student-a', 'sos');
    expect(await draft.save({'title':List.filled(150,'t').join(), 'description':List.filled(700,'d').join(), 'location':'private', 'minutes':30, 'question':'private'}), isTrue);
    final data = (await draft.load())!;
    expect(data.keys.toSet(), {'title','description'});
    expect(data['title']!.length, 100);
    expect(data['description']!.length, 500);
    expect(await LocalTextDraftStore('student-b','sos').load(), isNull);
    expect(await LocalTextDraftStore('student-a','kit').load(), isNull);
    expect(await LocalTextDraftStore('student-a','lost').save({'title':'private'}), isFalse);
    expect(await LocalTextDraftStore('student-a','found').save({'title':'private'}), isFalse);
  });
  test('SOS draft expiry is one hour and clears expired payload', () async {
    final draft = LocalTextDraftStore('student-a','sos');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(draft.key,jsonEncode({'savedAt':DateTime.now().subtract(const Duration(minutes:61)).millisecondsSinceEpoch,'data':{'title':'old'}}));
    expect(await draft.load(), isNull);
    expect(prefs.containsKey(draft.key), isFalse);
    expect(LocalTextDraftStore('student-a','kit').maxAge, const Duration(days:7));
    expect(draft.maxAge, const Duration(hours:1));
  });
  test('password reset is limited to an existing password provider and nonempty email', () {
    expect(AccountResetPolicy.eligible('a@example.test', ['password']), isTrue);
    expect(AccountResetPolicy.eligible('a@example.test', ['google.com']), isFalse);
    expect(AccountResetPolicy.eligible(null, ['password']), isFalse);
    expect(AccountResetPolicy.eligible(' ', ['password']), isFalse);
  });
  for (final dark in [false,true]) {
    for (final bn in [false,true]) {
      testWidgets('guest password screen is read-only at 320x480 1.6x: $bn $dark', (tester) async {
        harness.size(tester, const Size(320,480));
        AppLanguage.locale.value = Locale(bn?'bn':'en');
        AppAppearance.mode.value = dark?ThemeMode.dark:ThemeMode.light;
        await tester.pumpWidget(harness.host(scale:1.6,home:const AccountPasswordScreen()));
        await tester.pumpAndSettle();
        final message = find.text(bn?'পাসওয়ার্ড পরিচালনা করতে লগইন করুন।':'Sign in to manage your password.');
        final scrollable = find.descendant(of:find.byType(AccountPasswordScreen),matching:find.byType(Scrollable));
        await tester.scrollUntilVisible(message.hitTestable(), 120, scrollable:scrollable, maxScrolls:20);
        expect(message.hitTestable(), findsOneWidget);
        expect(find.byType(FilledButton), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('notification destination with no signed-in recipient does not read Firestore', (tester) async {
    final target = NotificationActivityTarget.parse('swap_offers','id','campus_activity')!;
    await tester.pumpWidget(harness.host(home:NotificationActivityDestination(target:target,recipient:'student-a')));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to the receiving account.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
