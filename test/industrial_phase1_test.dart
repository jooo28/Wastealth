import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/features/campus_tools/campus_control_center.dart';
import 'package:waste2wealth/features/campus_tools/campus_search.dart';
import 'package:waste2wealth/features/campus_tools/local_workspace_preferences.dart';
import 'package:waste2wealth/features/campus_tools/notification_order_destination.dart';
import 'package:waste2wealth/features/campus_tools/sell_draft_store.dart';
import 'package:waste2wealth/features/spaces/campus_spaces.dart';
import 'onboarding_ui_test.dart' as harness;

void main(){
  setUp((){SharedPreferences.setMockInitialValues({});AppLanguage.locale.value=const Locale('en');AppAppearance.mode.value=ThemeMode.light;});
  test('recent route is persistent, account-scoped and last call wins',()async{
    final a=LocalWorkspacePreferences('studentA'),b=LocalWorkspacePreferences('studentB');
    await Future.wait([a.remember('borrow',action:'requests'),a.remember('swap',action:'received')]);
    expect(await LocalWorkspacePreferences('studentA').recentSpace(),'swap');
    expect(await a.recentAction('borrow'),'requests');expect(await b.recentSpace(),isNull);
    await a.remember('../other',action:'requests');expect(await a.recentSpace(),'swap');
  });
  test('pins are separate by account, deduplicated and invalid IDs discarded',()async{
    final a=LocalWorkspacePreferences('studentA'),b=LocalWorkspacePreferences('studentB');
    expect(await a.setPins(['buy','borrow','buy','../other']),isTrue);
    expect(await a.pins(),['buy','borrow']);expect(await b.pins(),isEmpty);
  });
  test('draft storage is scoped, bounded and does not retain private structured fields',()async{
    final a=SellDraftStore('studentA'),b=SellDraftStore('studentB');
    expect(await a.save({'title':'বই','description':List.filled(400,'x').join(),'quantity':'2','price':'350','location':'private','imageUrl':'private','studentId':'private','email':'private','pickup':true}),isTrue);
    final loaded=(await SellDraftStore('studentA').load())!;
    expect(loaded['title'],'বই');expect((loaded['description'] as String).length,300);expect(loaded['pickup'],true);
    for(final key in ['location','imageUrl','studentId','email']){expect(loaded.containsKey(key),isFalse);}
    expect(await b.load(),isNull);await a.clear();expect(await a.load(),isNull);
  });
  test('expired and malformed drafts are not restored',()async{
    final prefs=await SharedPreferences.getInstance();
    const key='wastealth.sell-draft.v1.studentA';
    await prefs.setString(key,jsonEncode({'savedAt':DateTime.now().subtract(const Duration(days:8)).millisecondsSinceEpoch,'data':{'title':'old'}}));
    expect(await SellDraftStore('studentA').load(),isNull);expect(prefs.containsKey(key),isFalse);
    await prefs.setString(key,'malformed');expect(await SellDraftStore('studentA').load(),isNull);
  });
  test('search uses bilingual aliases and does not invent relevance for unrelated words',(){
    expect(CampusSearchResult.relevance('ক্যালকুলেটর','Scientific calculator',''),100);
    expect(CampusSearchResult.relevance('umbrella','Scientific calculator',''),0);
    expect(CampusSearchResult.relevance('','calculator',''),0);
  });
  test('notification document paths reject invalid IDs',(){
    expect(NotificationOrderDestination.validId('Abc_012-xyz'),isTrue);
    for(final id in ['','../orders','a/b','a b']){expect(NotificationOrderDestination.validId(id),isFalse);}
  });
  test('activity center action targets exist in original workspace definitions',(){
    for(final pair in const [('buy','purchases'),('sell','orders'),('borrow','requests'),('borrow','active'),('lend','requests'),('lend','active'),('swap','received'),('swap','sent'),('swap','active'),('giveaway','activity'),('lostFound','activity'),('kit','activity'),('sos','activity')]){
      expect(workspaceDefinition(pair.$1).actions.where((a)=>a.id==pair.$2).length,1);
    }
  });
  for(final dark in [false,true]){
    for(final bn in [false,true]){
      testWidgets('guest tools fit 320x480 at 1.6x: $bn $dark',(tester)async{
        harness.size(tester,const Size(320,480));
        AppLanguage.locale.value=Locale(bn?'bn':'en');AppAppearance.mode.value=dark?ThemeMode.dark:ThemeMode.light;
        await tester.pumpWidget(harness.host(scale:1.6,home:const CampusControlCenter()));await tester.pumpAndSettle();
        expect(tester.takeException(),isNull);
        await tester.pumpWidget(harness.host(scale:1.6,home:const CampusUniversalSearch()));await tester.pumpAndSettle();
        expect(tester.takeException(),isNull);
        final field=find.byType(TextField);
        if(field.evaluate().isEmpty){await tester.scrollUntilVisible(field,100,scrollable:find.byType(Scrollable).first);await tester.pumpAndSettle();}
        expect(field,findsOneWidget);
        final button=find.byWidgetPredicate((w)=>w is FilledButton);
        if(button.evaluate().isEmpty){await tester.scrollUntilVisible(button,100,scrollable:find.byType(Scrollable).first);await tester.pumpAndSettle();}
        expect(tester.widget<FilledButton>(button).onPressed,isNull);
      });
    }
  }
}
