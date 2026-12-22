import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:waste2wealth/core/widgets/adaptive_feed.dart';
import 'package:waste2wealth/core/widgets/app_preference_actions.dart';
import 'package:waste2wealth/core/widgets/item_photo.dart';

Widget host(Widget body, {bool bangla = false, bool dark = false, double scale = 1}) => MaterialApp(
  locale: Locale(bangla ? 'bn' : 'en'),
  supportedLocales: const [Locale('en'), Locale('bn')],
  localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
  theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
  builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
  home: Scaffold(body: body),
);

void smallScreen(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 480);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  test('only HTTPS public image URLs with an exact host are rendered', () {
    expect(ItemPhoto.isPublicUrl('https://res.cloudinary.com/amt41zp1/image/upload/v1/item.jpg'), isTrue);
    for (final invalid in [null, 12, '', 'http://res.cloudinary.com/a.jpg', 'https://res.cloudinary.com.evil.invalid/a', 'https://other@res.cloudinary.com/a', 'https://res.cloudinary.com:444/a']) {
      expect(ItemPhoto.isPublicUrl(invalid), isFalse);
    }
  });

  testWidgets('large Bengali header remains scrollable with results visible', (tester) async {
    smallScreen(tester);
    await tester.pumpWidget(host(AdaptiveFeed(header: [
      for (var i=0; i<6; i++) const SizedBox(height: 64, child: Text('ক্যাম্পাস মার্কেটপ্লেস')),
      const Text('শেষ নিয়ন্ত্রণ', key: ValueKey('last-control')),
    ], content: const Center(child: Text('Results', key: ValueKey('results')))), bangla: true, dark: true, scale: 1.6));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const ValueKey('results'))).height, greaterThan(0));
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0,-360));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('last-control')).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact preference menu contains both languages and all modes', (tester) async {
    smallScreen(tester);
    await tester.pumpWidget(host(const Align(alignment: Alignment.topRight, child: AppPreferenceActions()), bangla: true, scale: 1.3));
    await tester.pumpAndSettle();
    expect(find.byType(PopupMenuButton<String>), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    final values = tester.widgetList<CheckedPopupMenuItem<String>>(find.byType(CheckedPopupMenuItem<String>)).map((item)=>item.value).toSet();
    expect(values, {'en','bn','system','light','dark'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('retry invokes the feed refresh action in Bengali', (tester) async {
    var count=0;
    await tester.pumpWidget(host(FeedLoadError(onRetry: () => count++), bangla: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('আবার চেষ্টা করুন'));
    expect(count, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing photo has bounded dark-theme placeholder', (tester) async {
    await tester.pumpWidget(host(const Center(child: ItemPhoto(url: '', size: 72)), dark: true));
    expect(tester.getSize(find.byType(ItemPhoto)), const Size(72,72));
    expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selected photo can be removed without a network upload', (tester) async {
    final bytes = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGPYsmULAAQ8Ah36QelnAAAAAElFTkSuQmCC');
    final file = XFile.fromData(bytes, name: 'item.png', mimeType: 'image/png');
    var removed=false;
    await tester.pumpWidget(host(SelectedItemPhoto(photo: file, onRemove: () => removed=true)));
    await tester.pump();
    await tester.tap(find.text('Remove photo'));
    expect(removed, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
