import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste2wealth/core/constants/app_appearance.dart';
import 'package:waste2wealth/core/localization/app_language.dart';
import 'package:waste2wealth/features/spaces/campus_spaces.dart';
import 'package:waste2wealth/features/spaces/workspace_ui.dart';
import 'package:waste2wealth/features/spaces/workspace_personal_activity.dart';
import 'package:waste2wealth/features/lending/lending_screen.dart';
import 'package:waste2wealth/features/campus/campus_screen.dart';
import 'package:waste2wealth/features/discovery/discovery_screen.dart';
import 'package:waste2wealth/features/swap/swap_screen.dart';
import 'package:waste2wealth/features/orders/orders_screen.dart';
import 'onboarding_ui_test.dart' as harness;

Finder key(String value)=>find.byKey(ValueKey(value));
Future<void> reveal(WidgetTester tester, Finder target) async {
  if(target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target,160,scrollable:find.byType(Scrollable).first,maxScrolls:50);
  } else {
    await tester.ensureVisible(target);
  }
  await tester.pumpAndSettle();
  expect(target.hitTestable(),findsOneWidget);
}

void main(){
  setUp((){
    SharedPreferences.setMockInitialValues({});
    AppLanguage.locale.value=const Locale('en');
    AppAppearance.mode.value=ThemeMode.light;
  });
  test('all eleven workspaces have distinct stable real action destinations',(){
    expect(campusSpaces.length,11);
    for(final space in campusSpaces){
      final def=workspaceDefinition(space.id);
      expect(def.actions.length,greaterThanOrEqualTo(3));
      expect(def.actions.map((a)=>a.id).toSet().length,def.actions.length);
      expect(def.guide.length,greaterThanOrEqualTo(3));
      for(final a in def.actions){
        expect(a.title.$1.trim(),isNotEmpty);
        expect(a.title.$2.trim(),isNotEmpty);
        expect(a.subtitle.$1.trim(),isNotEmpty);
        expect(a.subtitle.$2.trim(),isNotEmpty);
        expect(a.page,isNot(isA<SizedBox>()));
      }
    }
    final buy=workspaceDefinition('buy').actions.singleWhere((a)=>a.id=='purchases').page as OrdersScreen;
    final sell=workspaceDefinition('sell').actions.singleWhere((a)=>a.id=='orders').page as OrdersScreen;
    expect(buy.lockTab&&buy.initialTab==0,isTrue);
    expect(sell.lockTab&&sell.initialTab==1,isTrue);
    for(final id in ['lend','borrow']){
      final a=workspaceDefinition(id).actions.singleWhere((a)=>a.id=='requests').page as LendingPersonalActivity;
      expect(a.lending,id=='lend');expect(a.statusGroup,'requests');
      final active=workspaceDefinition(id).actions.singleWhere((a)=>a.id=='active').page as LendingPersonalActivity;
      expect(active.statusGroup,'loans');
    }
    for(final id in ['giveaway','lostFound','kit','sos']){
      final a=workspaceDefinition(id).actions.singleWhere((a)=>a.id=='activity').page as WorkspacePersonalActivity;
      expect(a.kind,id);
    }
  });
  // 44 dashboard/locale/palette cases; use existing project's public theme harness.
  for(final language in ['en','bn']){
    for(final mode in [ThemeMode.light,ThemeMode.dark]){
      testWidgets('all 11 workspaces scroll and expose actions at 320x480 1.6x: $language ${mode.name}',(tester) async {
        harness.size(tester,const Size(320,480));
        AppLanguage.locale.value=Locale(language);AppAppearance.mode.value=mode;
        for(final space in campusSpaces){
          await tester.pumpWidget(harness.host(scale:1.6,home:CampusSpacePage(key:ValueKey(space.id),space:space)));
          await tester.pumpAndSettle();
          final def=workspaceDefinition(space.id);
          final hero=key('workspace-${space.id}-hero');
          expect(hero,findsOneWidget);
          expect(tester.widget<WorkspaceHero>(hero).title,language=='bn'?def.headline.$2:def.headline.$1);
          final scheme=Theme.of(tester.element(hero)).colorScheme;
          double contrast(Color a,Color b){final x=a.computeLuminance(),y=b.computeLuminance();return ((x>y?x:y)+.05)/((x>y?y:x)+.05);}
          expect(contrast(scheme.onSurface,scheme.surface),greaterThanOrEqualTo(4.5));
          expect(contrast(scheme.onPrimary,scheme.primary),greaterThanOrEqualTo(4.5));
          for(final action in def.actions){
            final target=key('workspace-${space.id}-${action.id}');
            await reveal(tester,target);
            expect(tester.widget<WorkspaceActionCard>(target).title,language=='bn'?action.title.$2:action.title.$1);
            expect(tester.takeException(),isNull);
          }
          final guide=key('workspace-${space.id}-guide');
          await reveal(tester,guide);
          await tester.tap(find.descendant(of:guide,matching:find.byType(ExpansionTile)));
          await tester.pumpAndSettle();
          expect(tester.takeException(),isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        }
      });
    }
  }
  testWidgets('live language and theme changes retain the active workspace and scroll state',(tester) async {
    harness.size(tester,const Size(360,640));
    await tester.pumpWidget(harness.host(home:CampusSpacePage(space:campusSpaces.singleWhere((a)=>a.id=='borrow'))));
    await tester.pumpAndSettle();
    final scroll=find.byType(Scrollable).first;
    final scrollState=tester.state<ScrollableState>(scroll);
    await reveal(tester,key('workspace-borrow-active'));
    AppLanguage.locale.value=const Locale('bn');AppAppearance.mode.value=ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(scroll),same(scrollState));
    await reveal(tester,key('workspace-borrow-active'));
    expect(tester.widget<WorkspaceActionCard>(key('workspace-borrow-active')).title,'সক্রিয় ধার ও ফেরত');
    expect(Theme.of(tester.element(scroll)).brightness,Brightness.dark);
    AppLanguage.locale.value=const Locale('en');AppAppearance.mode.value=ThemeMode.light;
    await tester.pumpAndSettle();
    await reveal(tester,key('workspace-borrow-active'));
    expect(tester.widget<WorkspaceActionCard>(key('workspace-borrow-active')).title,'Active loans & returns');
    expect(tester.takeException(),isNull);
  });
  for(final entry in [('lend','create',LendingCreatePage),('borrow','create',LendingCreatePage),('giveaway','create',CampusCreatePage),('lostFound','report-found',CampusCreatePage),('kit','create',CampusCreatePage),('swap','create',SwapCreatePage),('smart','create',SmartNeedCreatePage),('wish','create',SmartNeedCreatePage),('sos','create',SosCreatePage)]){
    testWidgets('${entry.$1} opens its actual create route and back stays inside feature',(tester) async {
      harness.size(tester,const Size(360,640));
      AppLanguage.locale.value=const Locale('bn');AppAppearance.mode.value=ThemeMode.dark;
      final space=campusSpaces.singleWhere((a)=>a.id==entry.$1);
      await tester.pumpWidget(harness.host(home:CampusSpacePage(space:space)));
      await tester.pumpAndSettle();
      final action=key('workspace-${entry.$1}-${entry.$2}');
      await reveal(tester,action);await tester.tap(action);await tester.pumpAndSettle();
      expect(find.byType(entry.$3),findsOneWidget);
      expect(find.byType(WorkspaceForm),findsOneWidget);
      AppLanguage.locale.value=const Locale('en');AppAppearance.mode.value=ThemeMode.light;
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 3'),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pageBack();await tester.pumpAndSettle();
      expect(find.byType(CampusSpacePage),findsOneWidget);
      expect(tester.widget<CampusSpacePage>(find.byType(CampusSpacePage)).space.id,entry.$1);
    });
  }
  testWidgets('actual borrowing need wizard validates, retains entered data and shows live review',(tester) async {
    harness.size(tester,const Size(390,780));
    await tester.pumpWidget(harness.host(home:const LendingCreatePage(wanted:true)));
    await tester.pumpAndSettle();
    final next=key('workspace-next-step');
    await reveal(tester,next);await tester.tap(next);await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3'),findsOneWidget);
    expect(find.text('Required'),findsWidgets);
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0),'Synthetic calculator');
    await tester.enterText(find.byType(TextFormField).at(1),'Needed for class');
    FocusManager.instance.primaryFocus?.unfocus();await tester.pumpAndSettle();
    await reveal(tester,next);await tester.tap(next);await tester.pumpAndSettle();
    expect(find.text('Step 2 of 3'),findsOneWidget);
    AppLanguage.locale.value=const Locale('bn');AppAppearance.mode.value=ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(find.text('ধাপ 2 / 3'),findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first,'5');
    FocusManager.instance.primaryFocus?.unfocus();await tester.pumpAndSettle();
    await reveal(tester,next);await tester.tap(next);await tester.pumpAndSettle();
    expect(find.text('ধাপ 3 / 3'),findsOneWidget);
    expect(find.text('Synthetic calculator'),findsOneWidget);
    expect(find.text('Needed for class'),findsOneWidget);
    expect(find.text('5'),findsOneWidget);
    final previous=key('workspace-previous-step');
    await reveal(tester,previous);await tester.tap(previous);await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(find.byType(EditableText).first).controller.text,'5');
    await reveal(tester,previous);await tester.tap(previous);await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(find.byType(EditableText).first).controller.text,'Synthetic calculator');
    expect(tester.takeException(),isNull);
    // No publish is triggered; these tests never connect to Firebase.
  });
  testWidgets('cancelled and rejected states never display successful progress',(tester) async {
    for(final status in ['cancelled','rejected','expired']){
      await tester.pumpWidget(harness.host(home:Scaffold(body:WorkspaceProgress(status:status,statusLabel:status,steps:const [('pending',('Request','আবেদন')),('completed',('Completed','সম্পন্ন'))]))));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_rounded),findsNothing);
      expect(find.text('Completed'),findsNothing);
    }
  });
}
