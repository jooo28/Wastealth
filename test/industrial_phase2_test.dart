import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/core/widgets/adaptive_feed.dart';
import 'package:waste2wealth/core/widgets/item_photo.dart';
import 'package:waste2wealth/features/campus_tools/live_activity_center.dart';
import 'package:waste2wealth/features/campus_tools/local_text_draft.dart';
import 'onboarding_ui_test.dart' as harness;

void main() {
  final now=DateTime.utc(2026,11,30,12);
  setUp((){
    SharedPreferences.setMockInitialValues({});
    AppLanguage.locale.value=const Locale('en');
    AppAppearance.mode.value=ThemeMode.light;
  });
  test('activity status classification only counts canonical completion',(){
    expect(ActivityRecord.classify(ActivityGroup.orders,{'status':'completed'},now),ActivityStage.completed);
    expect(ActivityRecord.classify(ActivityGroup.loans,{'status':'returned'},now),ActivityStage.completed);
    expect(ActivityRecord.classify(ActivityGroup.loans,{'status':'borrowed'},now),ActivityStage.active);
    expect(ActivityRecord.classify(ActivityGroup.swaps,{'status':'accepted','ownerConfirmed':true},now),ActivityStage.active);
    expect(ActivityRecord.classify(ActivityGroup.posts,{'status':'handed'},now),ActivityStage.active);
    expect(ActivityRecord.classify(ActivityGroup.sos,{'status':'resolved'},now),ActivityStage.completed);
    for(final g in ActivityGroup.values){
      for(final status in ['cancelled','rejected','expired']) {
        expect(ActivityRecord.classify(g,{'status':status},now),ActivityStage.closed);
      }
      expect(ActivityRecord.classify(g,{'status':'not-a-status'},now),ActivityStage.unknown);
    }
  });
  test('SOS expiry and malformed expiry never become successful',(){
    expect(ActivityRecord.classify(ActivityGroup.sos,{'status':'selected','expiresAt':Timestamp.fromDate(now)},now),ActivityStage.closed);
    expect(ActivityRecord.classify(ActivityGroup.sos,{'status':'open','expiresAt':Timestamp.fromDate(now.add(const Duration(minutes:1)))},now),ActivityStage.pending);
    expect(ActivityRecord.classify(ActivityGroup.sos,{'status':'open'},now),ActivityStage.unknown);
  });
  test('activity records reject outsider accounts and invalid document IDs',(){
    for(final group in ActivityGroup.values){
      final data={group.left:'student-a',group.right:'student-b','status':'pending'};
      expect(ActivityRecord.fromData(group,'record_1',data,'outsider',now),isNull);
      expect(ActivityRecord.fromData(group,'a/b',data,'student-a',now),isNull);
      expect(ActivityRecord.fromData(group,'record_1',data,'student-a',now),isNotNull);
      expect(ActivityRecord.fromData(group,'record_1',data,'student-b',now),isNotNull);
    }
  });
  test('activity merges duplicate IDs and sorts loaded records',(){
    final a=ActivityRecord('a','A',ActivityStage.active,now);
    final b=ActivityRecord('b','B',ActivityStage.completed,now.add(const Duration(seconds:1)));
    expect(ActivityRecord.merge([a,b,a]).map((r)=>r.id).toList(),['b','a']);
  });
  test('public draft storage is isolated by user and workspace and ignores private fields',() async {
    final draft=LocalTextDraftStore('student-a','lend');
    expect(await draft.save({'title':'বই','description':List.filled(1100,'x').join(),'location':'secret','pin':'123','question':'secret','imageUrl':'secret'}),isTrue);
    final data=(await draft.load())!;
    expect(data.keys.toSet(),{'title','description'});
    expect(data['title'],'বই');
    expect(data['description']!.length,1000);
    expect(await LocalTextDraftStore('student-a','swap').load(),isNull);
    expect(await LocalTextDraftStore('student-b','lend').load(),isNull);
    expect(await LocalTextDraftStore('student-a','lost').save({'title':'private'}),isFalse);
  });
  test('local draft expiry and queued clear do not restore old text',() async {
    final draft=LocalTextDraftStore('student-a','kit');
    final prefs=await SharedPreferences.getInstance();
    await prefs.setString(draft.key,jsonEncode({'savedAt':DateTime.now().subtract(const Duration(days:8)).millisecondsSinceEpoch,'data':{'title':'old'}}));
    expect(await draft.load(),isNull);
    expect(prefs.containsKey(draft.key),isFalse);
    await Future.wait([draft.save({'title':'new'}),draft.clear()]);
    expect(await draft.load(),isNull);
  });
  test('image decode dimensions are bounded for small and high-density displays',(){
    expect(ItemPhoto.decodeWidth(56,3),168);
    expect(ItemPhoto.decodeWidth(12,1),64);
    expect(ItemPhoto.decodeWidth(900,4),1200);
    expect(ItemPhoto.decodeWidth(double.infinity,2),256);
  });
  for(final dark in [false,true]) {
    for(final bn in [false,true]) {
      testWidgets('fresh data has no banner and unconfirmed data has a compact notice: $bn $dark', (tester) async {
        harness.size(tester, const Size(320, 480));
        AppLanguage.locale.value = Locale(bn ? 'bn' : 'en');
        AppAppearance.mode.value = dark ? ThemeMode.dark : ThemeMode.light;
        await tester.pumpWidget(harness.host(scale: 1.6, home: const Scaffold(body: Column(children: [DataFreshnessNotice(cached: false)]))));
        await tester.pumpAndSettle();
        expect(find.byType(Text), findsNothing);
        expect(find.byType(Card), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(harness.host(scale: 1.6, home: const Scaffold(body: Column(children: [DataFreshnessNotice(cached: true)]))));
        await tester.pumpAndSettle();
        expect(find.text(bn ? 'তথ্য হালনাগাদ না হওয়া পর্যন্ত কিছু কাজ বন্ধ থাকবে।' : 'Some actions are unavailable until information updates.'), findsOneWidget);
        expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
        expect(find.byType(Card), findsNothing);
        expect(tester.takeException(), isNull);
      });
      testWidgets('activity guest and cached state fit narrow large-text layout: $bn $dark', (tester) async {
        harness.size(tester,const Size(320,480));
        AppLanguage.locale.value=Locale(bn?'bn':'en');
        AppAppearance.mode.value=dark?ThemeMode.dark:ThemeMode.light;
        await tester.pumpWidget(harness.host(scale:1.6,home:const LiveActivityCenter()));
        await tester.pumpAndSettle();
        expect(tester.takeException(),isNull);
        expect(find.text(bn?'নিজের কার্যক্রম দেখতে লগইন করুন।':'Sign in to view your activity.'),findsOneWidget);
        var retry=0;
        await tester.pumpWidget(harness.host(scale:1.6,home:Scaffold(body:CachedTransactionView(title:bn?'অর্ডারের বিস্তারিত':'Order details',pending:true,onRetry:()=>retry++))));
        await tester.pumpAndSettle();
        expect(tester.takeException(),isNull);
        expect(find.text(bn?'আপনার পরিবর্তন নিশ্চিত হচ্ছে…':'Confirming your changes…'),findsOneWidget);
        final button=find.byType(OutlinedButton);
        final scrollable=find.descendant(
          of:find.byType(CachedTransactionView),
          matching:find.byType(Scrollable),
        );
        expect(scrollable,findsOneWidget);
        // A built widget may still be outside the viewport. Scroll until its
        // center is actually hit-testable, then settle before tapping.
        await tester.scrollUntilVisible(
          button.hitTestable(),160,scrollable:scrollable,maxScrolls:30,
        );
        await tester.pumpAndSettle();
        expect(button.hitTestable(),findsOneWidget);
        await tester.tap(button.hitTestable());
        await tester.pumpAndSettle();
        expect(retry,1);
        expect(tester.takeException(),isNull);
      });
    }
  }
  testWidgets('skeleton announces loading and does not invent completion',(tester) async {
    await tester.pumpWidget(harness.host(home:const Scaffold(body:FeedSkeleton())));
    await tester.pump(const Duration(milliseconds:50));
    expect(find.byType(LinearProgressIndicator),findsOneWidget);
    expect(find.text('Completed'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
