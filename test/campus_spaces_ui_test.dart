import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderSliver;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/features/home/home_screen.dart';
import 'package:waste2wealth/features/spaces/campus_spaces.dart';
import 'package:waste2wealth/features/sell/my_listings_screen.dart';
import 'package:waste2wealth/features/orders/orders_screen.dart';
import 'package:waste2wealth/features/favorites/favorites_screen.dart';
import 'package:waste2wealth/features/chat/messages_screen.dart';
import 'package:waste2wealth/features/safety/safety_screen.dart';
import 'package:waste2wealth/features/recycle/recycle_tips_screen.dart';

Widget host(Widget screen, {bool bn = false, bool dark = true, double scale = 1}) => MaterialApp(
  locale: Locale(bn ? 'bn' : 'en'),
  supportedLocales: const [Locale('en'), Locale('bn')],
  localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
  theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
  builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
  home: screen,
);
void viewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
// A viewport may omit a sliver from the onstage widget traversal even when
// its box exists. Scroll in the actual Home scrollable before using a finder
// for offscreen content. Do not change the production layout to make tests
// see offscreen widgets.
Finder homeScrollable() => find.descendant(
  of: find.byKey(const PageStorageKey('campus-home-scroll')),
  matching: find.byType(Scrollable),
);

Future<void> revealHome(WidgetTester tester, Finder target, {bool interactive = true}) async {
  await tester.scrollUntilVisible(
    target,
    160,
    scrollable: homeScrollable(),
    maxScrolls: 40,
  );
  await tester.pumpAndSettle();
  expect(target, findsOneWidget);
  if (interactive) {
    expect(target.hitTestable(), findsOneWidget);
  }
}

void main() {
  test('eleven stable workspace IDs', () {
    expect(campusSpaces.map((x) => x.id).toList(), ['buy','sell','lend','borrow','giveaway','lostFound','kit','swap','smart','wish','sos']);
  });
  testWidgets('each hub card opens its own route and back returns to hub', (tester) async {
    viewport(tester, const Size(360, 640));
    await tester.pumpWidget(host(const CampusMarketplace()));
    await tester.pumpAndSettle();
    for (var i = 0; i < campusSpaces.length; i++) {
      final target = find.byType(CampusSpaceTile).at(i);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(tester.widget<CampusSpacePage>(find.byType(CampusSpacePage)).space.id, campusSpaces[i].id);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CampusMarketplace), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets('orbit next, previous and explore preserve selection after back', (tester) async {
    viewport(tester, const Size(360, 640));
    await tester.pumpWidget(host(const Scaffold(body: Center(child: CampusOrbit(size: 270)))));
    await tester.pumpAndSettle();
    expect(find.text('01 / 11'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const ValueKey('campus-orbit-selected-title'))).data, 'Buy');
    await tester.tap(find.byTooltip('Next feature'));
    await tester.pumpAndSettle();
    expect(find.text('02 / 11'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const ValueKey('campus-orbit-selected-title'))).data, 'Sell');
    await tester.tap(find.text('Explore →'));
    await tester.pumpAndSettle();
    expect(tester.widget<CampusSpacePage>(find.byType(CampusSpacePage)).space.id, 'sell');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('02 / 11'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const ValueKey('campus-orbit-selected-title'))).data, 'Sell');
    await tester.tap(find.byTooltip('Previous feature'));
    await tester.pumpAndSettle();
    expect(find.text('01 / 11'), findsNothing);
    expect(tester.widget<Text>(find.byKey(const ValueKey('campus-orbit-selected-title'))).data, 'Buy');
    expect(tester.takeException(), isNull);
  });
  testWidgets('compact orbit keeps Bengali title and Explore inside center with large text', (tester) async {
    viewport(tester, const Size(320, 480));
    await tester.pumpWidget(host(const Scaffold(body: Center(child: CampusOrbit(size: 260, largeText: true))), bn: true, dark: false, scale: 1.6));
    await tester.pumpAndSettle();
    expect(find.byTooltip('পরের সুবিধা'), findsOneWidget);
    await tester.tap(find.byTooltip('পরের সুবিধা'));
    await tester.pumpAndSettle();
    final center = find.byKey(const ValueKey('campus-orbit-center'));
    final title = find.byKey(const ValueKey('campus-orbit-selected-title'));
    final button = find.byKey(const ValueKey('campus-orbit-explore'));
    expect(tester.widget<Text>(title).data, 'বিক্রি');
    expect(find.descendant(of: button, matching: find.text('দেখুন →')), findsOneWidget);
    expect(tester.getRect(center).contains(tester.getCenter(title)), isTrue);
    expect(tester.getRect(center).contains(tester.getCenter(button)), isTrue);
    expect(find.text('বিক্রি · দেখুন'), findsNothing);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(tester.widget<CampusSpacePage>(find.byType(CampusSpacePage)).space.id, 'sell');
    expect(tester.takeException(), isNull);
  });
  testWidgets('small orbit retains center icon, title and Explore', (tester) async {
    viewport(tester, const Size(320, 480));
    await tester.pumpWidget(host(const Scaffold(body: Center(child: CampusOrbit(size: 180)))));
    await tester.pumpAndSettle();
    final center = tester.getRect(find.byKey(const ValueKey('campus-orbit-center')));
    for (final key in ['campus-orbit-selected-icon', 'campus-orbit-selected-title', 'campus-orbit-explore']) {
      final bounds = tester.getRect(find.byKey(ValueKey(key)));
      expect(center.contains(bounds.center), isTrue);
      expect(bounds.top, greaterThanOrEqualTo(center.top));
      expect(bounds.bottom, lessThanOrEqualTo(center.bottom));
    }
    expect(find.text('Explore →'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });


  // A Firebase-free host exercises the production scroll layout and callbacks.
  // Intro content deliberately varies in height to simulate narrow screens and
  // larger fonts; live authenticated header/device verification is separate.
  Widget homeContent({ValueChanged<Widget>? onPage, VoidCallback? onMarket}) => Scaffold(
    body: CampusHomeContent(
      introBuilder: (context) => [
        const SizedBox(height: 60),
        Text(campusText(context, 'Hello, Student.', 'হ্যালো, শিক্ষার্থী।')),
        const CampusHomeIntro(),
        CampusHomeSectionHeader(onMarket: onMarket ?? () {}),
      ],
      onMarket: onMarket ?? () {},
      onOpenPage: onPage ?? (_) {},
    ),
  );

  for (final bn in [false, true]) {
    for (final dark in [false, true]) {
      testWidgets('home first viewport, HD lettering and Discover: ${bn ? 'bn' : 'en'} ${dark ? 'dark' : 'light'}', (tester) async {
        viewport(tester, const Size(355, 680));
        await tester.pumpWidget(host(homeContent(), bn: bn, dark: dark));
        await tester.pumpAndSettle();
        final scroll = find.byKey(const PageStorageKey('campus-home-scroll'));
        final discoverHeading = find.text(bn ? 'এক্সপ্লোর করুন' : 'Discover');
        final discoverEyebrow = find.text(bn ? 'আমাদের ক্যাম্পাস' : 'THE CAMPUS COLLECTIVE');
        final letters = find.byKey(const ValueKey('campus-orbit-lettering'));
        final bounds = tester.getRect(scroll);
        // Inspect the final SliverToBoxAdapter including offstage slivers.
        // Its paint extent must be zero: no part of Discover may be painted
        // in the first viewport, including its top padding or eyebrow.
        final discoverSliver = find.descendant(
          of: scroll,
          matching: find.byType(SliverToBoxAdapter, skipOffstage: false),
          skipOffstage: false,
        ).last;
        final geometry = tester.renderObject<RenderSliver>(discoverSliver).geometry!;
        expect(geometry.scrollExtent, greaterThan(0));
        expect(geometry.paintExtent, closeTo(0, 0.01));
        expect(discoverHeading.hitTestable(), findsNothing);
        expect(discoverEyebrow.hitTestable(), findsNothing);
        expect(tester.getRect(letters).bottom, lessThanOrEqualTo(bounds.bottom));
        // The HD ribbon now finishes close to the bottom of the first viewport.
        expect(bounds.bottom - tester.getRect(letters).bottom, inInclusiveRange(0.0, 16.0));
        final previous = find.byTooltip(bn ? 'আগের সুবিধা' : 'Previous feature');
        final next = find.byTooltip(bn ? 'পরের সুবিধা' : 'Next feature');
        expect(previous.hitTestable(), findsOneWidget);
        expect(next.hitTestable(), findsOneWidget);
        expect(tester.getRect(previous).right, lessThan(tester.getRect(letters).left));
        expect(tester.getRect(next).left, greaterThan(tester.getRect(letters).right));
        expect(tester.getSize(find.byKey(const ValueKey('home-intro-hero'))).height, greaterThanOrEqualTo(136));
        final hero = tester.widget<Container>(find.byKey(const ValueKey('home-intro-hero')));
        final gradient = (hero.decoration as BoxDecoration).gradient!;
        expect(gradient.colors, dark
            ? const [Color(0xFF353B2C), Color(0xFF20251D)]
            : const [Color(0xFFE7DCCB), Color(0xFFDDD8C6)]);
        final heroLogo = find.byKey(const ValueKey('home-intro-jnu-emblem'));
        expect(heroLogo, findsOneWidget);
        final heroLogoImage = tester.widget<Image>(heroLogo);
        expect((heroLogoImage.image as AssetImage).assetName, 'assets/images/jnu_emblem.png');
        expect(heroLogoImage.filterQuality, FilterQuality.high);
        expect(heroLogoImage.color, isNull);
        final heroBounds = tester.getRect(find.byKey(const ValueKey('home-intro-hero')));
        final logoBounds = tester.getRect(heroLogo);
        expect(heroBounds.contains(logoBounds.center), isTrue);
        expect(logoBounds.right, lessThanOrEqualTo(heroBounds.right));
        expect(logoBounds.bottom, lessThanOrEqualTo(heroBounds.bottom));
        expect(find.text(bn ? 'তোমার ক্যাম্পাস। তোমার কমিউনিটি। তোমার মার্কেটপ্লেস।'
          : 'Your campus. Your community. Your marketplace.'), findsOneWidget);
        expect(find.text(bn ? 'জবির শিক্ষার্থীদের কেনাকাটা, ভাগাভাগি ও সংযোগের জন্য তৈরি।'
          : 'Made for JnU students to buy, share and connect.'), findsOneWidget);
        final viewAll = find.byKey(const ValueKey('home-view-all'));
        expect(find.descendant(of: viewAll, matching: find.byIcon(Icons.arrow_outward_rounded)), findsOneWidget);
        expect(find.text(bn ? 'সব দেখুন ↗' : 'View all ↗'), findsNothing);
        expect(tester.getRect(find.byType(CampusOrbit)).bottom, lessThanOrEqualTo(bounds.bottom + 1));
        final letterImage = tester.widget<Image>(letters);
        expect((letterImage.image as AssetImage).assetName, 'assets/images/jnu_orbit_lettering.png');
        expect(letterImage.filterQuality, FilterQuality.high);
        expect(letterImage.opacity, isNull);
        final expected = dark ? const Color(0xFFF8E3B3) : Theme.of(tester.element(letters)).colorScheme.onSurface;
        expect(letterImage.color, expected);
        for (final space in campusSpaces) {
          final node = find.byKey(ValueKey('campus-orbit-node-${space.id}'));
          expect(tester.getRect(node).bottom, lessThan(tester.getRect(letters).top));
        }
        expect(find.text('01 / 11'), findsNothing);
        await revealHome(tester, discoverHeading, interactive: false);
        expect(tester.getRect(discoverHeading).top, lessThan(bounds.bottom));
        expect(tester.getRect(discoverHeading).bottom, greaterThan(bounds.top));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('shared CampusIntro keeps Moya light cards and existing dark cards', (tester) async {
    viewport(tester, const Size(360, 640));
    for (final bn in [false, true]) {
      for (final dark in [false, true]) {
        await tester.pumpWidget(host(Builder(builder: (context) => Scaffold(
          body: CampusIntro(eyebrow: campusText(context, 'Campus', 'ক্যাম্পাস'),
              title: campusText(context, 'Buy', 'কিনুন'),
              subtitle: campusText(context, 'Find essentials', 'প্রয়োজনীয় পণ্য খুঁজুন')),
        )), bn: bn, dark: dark));
        await tester.pumpAndSettle();
        final panel = tester.widget<Container>(find.descendant(
          of: find.byType(CampusIntro), matching: find.byType(Container)).first);
        expect((panel.decoration as BoxDecoration).gradient!.colors, dark
            ? const [Color(0xFF353B2C), Color(0xFF20251D)]
            : const [Color(0xFFE7DCCB), Color(0xFFDDD8C6)]);
        expect(find.text(bn ? 'কিনুন' : 'Buy'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('home shortcuts use existing destination screens', (tester) async {
    viewport(tester, const Size(360, 680));
    Widget? opened;
    var marketCalls = 0;
    await tester.pumpWidget(host(homeContent(onPage: (page) => opened = page, onMarket: () => marketCalls++)));
    await tester.pumpAndSettle();
    Future<void> tap(Finder target) async {
      await revealHome(tester, target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('home-view-all')));
    await tester.pumpAndSettle();
    expect(marketCalls, 1);
    await tap(find.text('Explore your marketplace'));
    expect(marketCalls, 2);
    // Follow visual order so scrolling always moves toward the footer.
    for (final id in ['smart', 'sos']) {
      final tile = find.byWidgetPredicate((w) => w is CampusSpaceTile && w.space.id == id);
      await tap(tile);
      expect(opened, isA<CampusSpacePage>());
      expect((opened as CampusSpacePage).space.id, id);
    }
    await tap(find.byKey(const ValueKey('home-shortcut-listings')));
    expect(opened, isA<MyListingsScreen>());
    await tap(find.byKey(const ValueKey('home-shortcut-orders')));
    expect(opened, isA<OrdersScreen>());
    await tap(find.byKey(const ValueKey('home-shortcut-saved')));
    expect(opened, isA<FavoritesScreen>());
    await tap(find.byKey(const ValueKey('home-shortcut-messages')));
    expect(opened, isA<MessagesScreen>());
    final safetyGuide = find.byKey(const ValueKey('home-safety-guide'));
    await revealHome(tester, safetyGuide);
    expect(find.descendant(of: safetyGuide, matching: find.byIcon(Icons.arrow_outward_rounded)), findsOneWidget);
    expect(find.text('Safety guide'), findsOneWidget);
    expect(find.text('Safety guide ↗'), findsNothing);
    await tester.tap(safetyGuide);
    await tester.pumpAndSettle();
    expect(opened, isA<SafetyCenter>());
    await tap(find.text('A smarter way to recycle'));
    expect(opened, isA<RecycleTipsScreen>());
    expect(tester.takeException(), isNull);
  });

  testWidgets('short Bengali home scrolls without overflow at 1.6x', (tester) async {
    viewport(tester, const Size(320, 480));
    await tester.pumpWidget(host(homeContent(), bn: true, dark: true, scale: 1.6));
    await tester.pumpAndSettle();
    final scroll = find.byKey(const PageStorageKey('campus-home-scroll'));
    final letters = find.byKey(const ValueKey('campus-orbit-lettering'));
    await revealHome(tester, letters, interactive: false);
    expect(tester.getRect(letters).bottom, lessThanOrEqualTo(tester.getRect(scroll).bottom + 1));
    final guide = find.byKey(const ValueKey('home-safety-guide'));
    await revealHome(tester, find.text('এক্সপ্লোর করুন'), interactive: false);
    await revealHome(tester, guide);
    expect(find.text('নিরাপত্তা নির্দেশিকা'), findsOneWidget);
    expect(find.descendant(of: guide, matching: find.byIcon(Icons.arrow_outward_rounded)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('live theme and locale changes retain orbit selection', (tester) async {
    viewport(tester, const Size(360, 680));
    final content = homeContent();
    await tester.pumpWidget(host(content));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next feature'));
    await tester.pumpAndSettle();
    final title = find.byKey(const ValueKey('campus-orbit-selected-title'));
    expect(tester.widget<Text>(title).data, 'Sell');
    await tester.pumpWidget(host(content, bn: true, dark: false));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(title).data, 'বিক্রি');
    expect(find.byTooltip('পরের সুবিধা'), findsOneWidget);
    expect(find.text('02 / 11'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
