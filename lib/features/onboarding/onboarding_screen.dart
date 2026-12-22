import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_appearance.dart';
import '../../core/widgets/wastealth_brand.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../auth/login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;
  bool _leaving = false;

  void _finish() {
    if (_leaving) return;
    _leaving = true;
    Navigator.pushReplacement(context, MaterialPageRoute<void>(
      builder: (_) => const LoginScreen(),
    ));
  }

  void _select(int index) {
    if (_leaving || !_controller.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(index);
    } else {
      _controller.animateToPage(index,
        duration: const Duration(milliseconds: 330), curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final p = _Palette(context);
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    String tr(String en, String b) => bn ? b : en;
    final count = _pages.length;
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: LayoutBuilder(builder: (context, bounds) {
          final compact = bounds.maxHeight < 600;
          final pad = bounds.maxWidth < 350 ? 16.0 : 24.0;
          return Column(children: [
            Padding(padding: EdgeInsets.fromLTRB(pad, compact ? 0 : 8, pad, 4),
              child: Row(children: [
                Expanded(child: Row(children: [
                  const WastealthBrandMark(size: 28),
                  const SizedBox(width: 6),
                  Expanded(child: Text('Wastealth', maxLines: 1,
                    overflow: TextOverflow.ellipsis, style: TextStyle(
                      fontFamily: 'Erhofa', fontSize: 22, color: p.ink,
                      fontWeight: FontWeight.w400))),
                ])),
                const AppPreferenceActions(),
                // Reserve room for the brand and preferences even with larger
                // translated labels. Allow the Skip label to wrap if needed.
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: (bounds.maxWidth - 2 * pad) * .42),
                  child: TextButton(key: const ValueKey('onboarding-skip'), onPressed: _finish,
                    style: TextButton.styleFrom(foregroundColor: p.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 8)),
                    child: Text(tr('Skip', 'এড়িয়ে যান'), textAlign: TextAlign.center,
                      style: p.text(bn, 13, p.primary, FontWeight.w700)))),
              ])),
            Expanded(child: PageView.builder(
              key: const ValueKey('onboarding-pages'), controller: _controller,
              itemCount: count, onPageChanged: (index) => setState(() => _page = index),
              itemBuilder: (context, index) => _EditorialPage(
                key: ValueKey('onboarding-page-$index'), data: _pages[index],
                index: index, palette: p, bn: bn, horizontal: pad),
            )),
            Padding(padding: EdgeInsets.fromLTRB(pad, 6, pad, compact ? 8 : 16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < count; i++)
                    Semantics(button: true, selected: i == _page,
                      label: tr('Page ${i + 1} of $count', 'পৃষ্ঠা ${_digits(i+1, true)} / ${_digits(count, true)}'),
                      child: InkWell(key: ValueKey('onboarding-dot-$i'),
                        borderRadius: BorderRadius.circular(20), onTap: () => _select(i),
                        child: SizedBox(width: 44, height: 32, child: Center(
                          child: AnimatedContainer(duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero : const Duration(milliseconds: 220),
                            width: i == _page ? 30 : 10, height: 5,
                            decoration: BoxDecoration(color: i == _page ? p.primary : p.border,
                              borderRadius: BorderRadius.circular(8))),
                        )))),
                ]),
                Row(children: [
                  if (_page > 0) ...[
                    OutlinedButton(key: const ValueKey('onboarding-back'),
                      onPressed: () => _select(_page - 1),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 52),
                        padding: EdgeInsets.zero, foregroundColor: p.primary,
                        side: BorderSide(color: p.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      child: Icon(Icons.arrow_back_rounded, semanticLabel: tr('Previous page', 'আগের পৃষ্ঠা'))),
                    const SizedBox(width: 10),
                  ],
                  Expanded(child: FilledButton(key: const ValueKey('onboarding-next'),
                    onPressed: () => _page == count - 1 ? _finish() : _select(_page + 1),
                    style: FilledButton.styleFrom(backgroundColor: p.primary, foregroundColor: p.onPrimary,
                      minimumSize: const Size(0, 52), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: Row(children: [
                      Expanded(child: Text(_page == count - 1 ? tr('Get Started', 'শুরু করি') : tr('Continue', 'এগিয়ে চলুন'),
                        style: p.text(bn, 16, p.onPrimary, FontWeight.w700))),
                      const SizedBox(width: 8), const Icon(Icons.arrow_outward_rounded, size: 20),
                    ]))),
                ]),
                if (!compact) ...[
                  const SizedBox(height: 10),
                  Text(tr('Made for the campus. Made for you.', 'ক্যাম্পাসের জন্য। আপনার জন্য।'),
                    textAlign: TextAlign.center, style: p.text(bn, 11, p.muted, FontWeight.w500)),
                ],
              ])),
          ]);
        }),
      ))),
    );
  }
}

String _digits(int number, bool bn) {
  final s = number.toString().padLeft(2, '0');
  return bn ? s.split('').map((x) => '০১২৩৪৫৬৭৮৯'[int.parse(x)]).join() : s;
}

/// All colors come from the existing application theme or its shared tokens.
class _Palette {
  _Palette(BuildContext context) : theme = Theme.of(context);
  final ThemeData theme;
  Color token(int value) => AppAppearance.color(value, dark: theme.brightness == Brightness.dark);
  Color get background => theme.scaffoldBackgroundColor;
  Color get surface => theme.colorScheme.surface;
  Color get primary => theme.colorScheme.primary;
  Color get onPrimary => theme.colorScheme.onPrimary;
  Color get ink => token(0xFF343A2B);
  Color get muted {
    final candidate = token(0xFF777468);
    return AppAppearance.contrast(candidate, background) >= 4.5 ? candidate : ink;
  }
  Color get gold => theme.colorScheme.secondary;
  Color get border => token(0xFFDCD1C1);
  Color get pale => token(0xFFE8E4D5);
  Color get soft => token(0xFFD9D7C4);
  Color get green => token(0xFFDDEBDD);
  Color get sand => token(0xFFF1E6C9);
  TextStyle text(bool bn, double size, Color color, FontWeight weight, {double height = 1.25}) => TextStyle(
    fontFamily: bn ? 'AnekBangla' : 'Gyst', fontFamilyFallback: bn ? const ['Gyst'] : const ['AnekBangla'],
    fontSize: size, color: color, fontWeight: weight, height: height,
  );
}

class _EditorialPage extends StatelessWidget {
  const _EditorialPage({super.key, required this.data, required this.index, required this.palette, required this.bn, required this.horizontal});
  final _PageData data;
  final int index;
  final _Palette palette;
  final bool bn;
  final double horizontal;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    String tr(String en, String b) => bn ? b : en;
    return LayoutBuilder(builder: (context, bounds) {
      final compact = bounds.maxHeight < 470;
      final artHeight = (bounds.maxHeight * .48).clamp(145.0, 300.0).toDouble();
      return SingleChildScrollView(
        key: PageStorageKey('onboarding-scroll-$index'),
        padding: EdgeInsets.fromLTRB(horizontal, 6, horizontal, 8),
        child: ConstrainedBox(constraints: BoxConstraints(minHeight: math.max(0.0, bounds.maxHeight - 14)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Reveal(order: 0, child: SizedBox(height: artHeight, width: double.infinity,
              child: _CampusArt(index: index, data: data, palette: p, bn: bn))),
            SizedBox(height: compact ? 12 : 20),
            _Reveal(order: 1, child: Row(children: [
              Expanded(child: Text(tr(data.tag, data.tagBn), style: p.text(bn, 11, p.primary, FontWeight.w700).copyWith(letterSpacing: bn ? 0 : 1.3))),
              const SizedBox(width: 8),
              Text('${_digits(index + 1, bn)} / ${_digits(_pages.length, bn)}',
                key: ValueKey('onboarding-counter-$index'), style: p.text(bn, 12, p.muted, FontWeight.w500)),
            ])),
            const SizedBox(height: 8),
            _Reveal(order: 2, child: Text.rich(TextSpan(children: [
              TextSpan(text: '${tr(data.title, data.titleBn)}\n', style: TextStyle(color: p.ink)),
              TextSpan(text: tr(data.accent, data.accentBn), style: TextStyle(color: p.primary,
                fontStyle: bn ? FontStyle.normal : FontStyle.italic)),
            ]), key: ValueKey('onboarding-title-$index'), style: p.text(bn, compact ? 29 : 36, p.ink, FontWeight.w700, height: bn ? 1.16 : 1.06))),
            const SizedBox(height: 10),
            _Reveal(order: 3, child: Text(tr(data.description, data.descriptionBn),
              style: p.text(bn, 15, p.muted, FontWeight.w400, height: 1.45))),
            const SizedBox(height: 12),
            _Reveal(order: 4, child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (var i = 0; i < data.chips.length; i++)
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: p.surface, border: Border.all(color: p.border), borderRadius: BorderRadius.circular(20)),
                  child: Text(tr(data.chips[i], data.chipsBn[i]), style: p.text(bn, 11, AppAppearance.readableColor(p.primary, p.surface), FontWeight.w700))),
            ])),
          ])),
      );
    });
  }
}

class _Reveal extends StatelessWidget {
  const _Reveal({required this.order, required this.child});
  final int order;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 570),
      curve: Interval(order * .09, .64 + order * .09, curve: Curves.easeOutCubic),
      child: child, builder: (_, value, child) => Opacity(opacity: value,
        child: Transform.translate(offset: Offset(0, (1 - value) * 13), child: child)));
  }
}

/// Native, scalable artwork. No remote images, new dependencies, or fixed
/// light-mode colors; all decorative elements follow the active palette.
class _CampusArt extends StatelessWidget {
  const _CampusArt({required this.index, required this.data, required this.palette, required this.bn});
  final int index;
  final _PageData data;
  final _Palette palette;
  final bool bn;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final panel = index.isEven ? p.green : p.sand;
    final panelInk = AppAppearance.readableColor(p.ink, panel);
    return Container(key: ValueKey('onboarding-art-$index'),
      decoration: BoxDecoration(color: panel, borderRadius: const BorderRadius.vertical(top: Radius.circular(110), bottom: Radius.circular(26)),
        border: Border.all(color: p.border)),
      clipBehavior: Clip.antiAlias,
      child: FittedBox(fit: BoxFit.contain, child: SizedBox(width: 310, height: 264,
        child: Stack(alignment: Alignment.center, children: [
          Positioned.fill(child: CustomPaint(painter: _ArtworkPainter(index, p))),
          Positioned(top: 17, left: 20, right: 20, child: Text(bn ? data.artBn : data.art,
            textAlign: TextAlign.center, maxLines: 2, textScaler: TextScaler.noScaling,
            style: p.text(bn, 10, panelInk, FontWeight.w700).copyWith(letterSpacing: bn ? 0 : 1.4))),
          Positioned(left: 9, bottom: 48, child: Transform.rotate(angle: -.07,
            child: _FeatureCard(icon: data.firstIcon, title: bn ? data.firstBn : data.first,
              subtitle: bn ? data.firstSubBn : data.firstSub, p: p, bn: bn))),
          Positioned(right: 8, bottom: 10, child: Transform.rotate(angle: .045,
            child: _FeatureCard(icon: data.secondIcon, title: bn ? data.secondBn : data.second,
              subtitle: bn ? data.secondSubBn : data.secondSub, p: p, bn: bn))),
        ]),
      )),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.icon, required this.title, required this.subtitle, required this.p, required this.bn});
  final IconData icon;
  final String title, subtitle;
  final _Palette p;
  final bool bn;
  @override
  Widget build(BuildContext context) => Container(width: 139, padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(13), border: Border.all(color: p.border),
      boxShadow: [BoxShadow(color: p.ink.withValues(alpha: .08), blurRadius: 12, offset: const Offset(0, 5))]),
    child: Row(children: [
      Container(width: 28, height: 28, decoration: BoxDecoration(color: p.soft, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 17, color: AppAppearance.readableColor(p.primary, p.soft, minimum: 3))),
      const SizedBox(width: 6),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, textScaler: TextScaler.noScaling, maxLines: 2, overflow: TextOverflow.ellipsis, style: p.text(bn, 11, p.ink, FontWeight.w700)),
        Text(subtitle, textScaler: TextScaler.noScaling, maxLines: 2, overflow: TextOverflow.ellipsis, style: p.text(bn, 9, AppAppearance.readableColor(p.muted, p.surface), FontWeight.w500)),
      ])),
    ]));
}

class _ArtworkPainter extends CustomPainter {
  const _ArtworkPainter(this.index, this.p);
  final int index;
  final _Palette p;
  @override
  void paint(Canvas c, Size size) {
    final center = Offset(size.width / 2, 125);
    final paint = Paint()..isAntiAlias = true;
    void circle(Offset at, double r, Color color) => c.drawCircle(at, r, paint..style = PaintingStyle.fill..color = color);
    void rect(double x, double y, double w, double h, Color color, [double radius = 0]) => c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x,y,w,h), Radius.circular(radius)), paint..style = PaintingStyle.fill..color = color);
    void line(Offset a, Offset b, Color color, [double width = 2]) => c.drawLine(a,b, paint..style = PaintingStyle.stroke..color = color..strokeWidth = width..strokeCap = StrokeCap.round);
    void path(Path shape, Color color, {bool stroke = false, double width = 2}) {
      paint.style = stroke ? PaintingStyle.stroke : PaintingStyle.fill;
      paint.color = color;
      paint.strokeWidth = width;
      paint.strokeCap = StrokeCap.round;
      paint.strokeJoin = StrokeJoin.round;
      c.drawPath(shape, paint);
    }
    circle(center, 83, p.pale);
    for (var i = 0; i < 48; i++) {
      final a = i * math.pi / 24;
      final b = a + .035;
      c.drawArc(Rect.fromCircle(center: center, radius: 99), a, b-a, false,
        paint..style = PaintingStyle.stroke..color = p.primary.withValues(alpha: .5)..strokeWidth = 1);
    }
    for (final star in [const Offset(49,62), const Offset(251,69)]) {
      line(star.translate(-6,0), star.translate(6,0), p.gold);
      line(star.translate(0,-6), star.translate(0,6), p.gold);
    }
    if (index == 0) {
      path(Path()..moveTo(66,112)..lineTo(155,52)..lineTo(244,112)..close(), p.primary);
      rect(77,115,156,9,p.gold,2); rect(82,125,146,73,p.surface,3);
      for (final x in [91.0,120.0,181.0,210.0]) { rect(x,125,9,73,p.primary,1); }
      path(Path()..moveTo(143,198)..lineTo(143,165)..quadraticBezierTo(155,149,167,165)..lineTo(167,198)..close(),p.primary);
      rect(75,198,160,8,p.primary,2); rect(65,209,180,5,p.gold,2);
    } else if (index == 1) {
      c.save(); c.translate(112,132); c.rotate(-.19); c.translate(-112,-132);
      rect(72,68,80,125,p.primary,9); rect(82,77,61,107,p.pale,5);
      line(const Offset(92,94),const Offset(132,94),p.primary,3);
      line(const Offset(92,105),const Offset(119,105),p.primary,3);
      line(const Offset(92,166),const Offset(132,166),p.primary,3); c.restore();
      c.save(); c.translate(202,145); c.rotate(.18); c.translate(-202,-145);
      path(Path()..moveTo(169,109)..lineTo(235,109)..lineTo(246,198)..lineTo(158,198)..close(),p.gold);
      path(Path()..moveTo(184,112)..lineTo(184,96)..quadraticBezierTo(202,73,220,96)..lineTo(220,112),p.ink,stroke:true,width:4);
      final check = AppAppearance.readableColor(p.onPrimary,p.gold,minimum:3);
      path(Path()..moveTo(183,154)..lineTo(196,166)..lineTo(219,141),check,stroke:true,width:4); c.restore();
    } else if (index == 2) {
      for (final x in [51.0,176.0]) { rect(x,90,83,101,p.surface,14); }
      rect(72,112,39,52,p.primary,4); line(const Offset(80,123),const Offset(102,123),p.onPrimary);
      line(const Offset(80,132),const Offset(97,132),p.onPrimary);
      rect(195,119,45,37,p.gold,5); circle(const Offset(217,138),11,AppAppearance.readableColor(p.onPrimary,p.gold,minimum:3)); circle(const Offset(217,138),7,p.gold);
      path(Path()..moveTo(100,76)..quadraticBezierTo(155,39,210,76)..lineTo(196,59)..moveTo(210,76)..lineTo(189,79),p.primary,stroke:true,width:3);
      path(Path()..moveTo(210,203)..quadraticBezierTo(155,235,100,203)..lineTo(121,201)..moveTo(100,203)..lineTo(114,220),p.primary,stroke:true,width:3);
      circle(const Offset(155,139),22,p.primary);
      path(Path()..moveTo(144,132)..lineTo(166,132)..lineTo(161,127)..moveTo(166,146)..lineTo(144,146)..lineTo(149,151),p.onPrimary,stroke:true,width:2.5);
    } else {
      c.save(); c.translate(155,127); c.rotate(-.12); c.translate(-155,-127);
      rect(96,48,118,155,p.primary,14); rect(105,57,100,137,p.soft,9);
      line(const Offset(141,67),const Offset(169,67),p.primary,3);
      circle(const Offset(155,111),24,p.surface); circle(const Offset(155,103),8,p.primary);
      path(Path()..moveTo(141,124)..quadraticBezierTo(155,104,169,124)..close(),p.primary);
      for (final y in [150.0,162.0,174.0]) { line(Offset(126,y),Offset(184-(y-150),y),p.primary,3); }
      c.restore(); circle(const Offset(215,183),29,p.surface); circle(const Offset(215,183),25,p.gold);
      path(Path()..moveTo(203,183)..lineTo(212,192)..lineTo(228,174),AppAppearance.readableColor(p.onPrimary,p.gold,minimum:3),stroke:true,width:4);
    }
  }
  @override
  bool shouldRepaint(covariant _ArtworkPainter oldDelegate) => oldDelegate.index != index || oldDelegate.p.theme != p.theme;
}

class _PageData {
  const _PageData({required this.tag, required this.tagBn, required this.title, required this.titleBn,
    required this.accent, required this.accentBn, required this.description, required this.descriptionBn,
    required this.art, required this.artBn, required this.chips, required this.chipsBn,
    required this.first, required this.firstBn, required this.firstSub, required this.firstSubBn, required this.firstIcon,
    required this.second, required this.secondBn, required this.secondSub, required this.secondSubBn, required this.secondIcon});
  final String tag, tagBn, title, titleBn, accent, accentBn, description, descriptionBn, art, artBn;
  final List<String> chips, chipsBn;
  final String first, firstBn, firstSub, firstSubBn, second, secondBn, secondSub, secondSubBn;
  final IconData firstIcon, secondIcon;
}

const _pages = [
  _PageData(tag:'THE CAMPUS EDITION', tagBn:'ক্যাম্পাস এডিশন', title:'Your campus.', titleBn:'তোমার ক্যাম্পাস।',
    accent:'Your marketplace.', accentBn:'তোমার মার্কেটপ্লেস।',
    description:'Discover a student community that buys, shares and grows together.',
    descriptionBn:'কেনাবেচা, ভাগাভাগি ও একসঙ্গে এগিয়ে যাওয়ার শিক্ষার্থী কমিউনিটি।',
    art:'JAGANNATH UNIVERSITY', artBn:'জগন্নাথ বিশ্ববিদ্যালয়', chips:['Campus community','Made for JnU'], chipsBn:['ক্যাম্পাস কমিউনিটি','জবির শিক্ষার্থীদের জন্য'],
    first:'One campus', firstBn:'একটি ক্যাম্পাস', firstSub:'Many possibilities', firstSubBn:'অসংখ্য সম্ভাবনা', firstIcon:Icons.auto_awesome_outlined,
    second:'Made for JnU', secondBn:'জবির জন্য তৈরি', secondSub:'For students', secondSubBn:'শিক্ষার্থীদের জন্য', secondIcon:Icons.school_outlined),
  _PageData(tag:'THE STUDENT MARKETPLACE', tagBn:'শিক্ষার্থী মার্কেটপ্লেস', title:'Good things.', titleBn:'পুরোনো জিনিস।',
    accent:'New beginnings.', accentBn:'নতুন সম্ভাবনা।', description:'Find affordable essentials and give your unused items a second life.',
    descriptionBn:'সাশ্রয়ী মূল্যে প্রয়োজনীয় পণ্য খুঁজে নাও এবং পুরোনো জিনিসকে নতুন জীবন দাও।',
    art:'PASS IT FORWARD', artBn:'নতুন করে ব্যবহার', chips:['Buy & Sell','Pre-owned essentials'], chipsBn:['কেনাবেচা','ব্যবহৃত পণ্য'],
    first:'Save more', firstBn:'সাশ্রয়ী কেনাকাটা', firstSub:'Spend smarter', firstSubBn:'কম খরচে কেনাকাটা', firstIcon:Icons.savings_outlined,
    second:'Reuse more', secondBn:'পুনঃব্যবহার', secondSub:'A second life', secondSubBn:'নতুন সম্ভাবনা', secondIcon:Icons.recycling_rounded),
  _PageData(tag:'BEYOND THE MARKET', tagBn:'কেনাবেচার বাইরেও', title:'Share more.', titleBn:'ভাগাভাগি বাড়ুক।',
    accent:'Own less.', accentBn:'সম্পর্ক গড়ে উঠুক।', description:'Borrow, swap and connect with fellow students through Campus Spaces.',
    descriptionBn:'ধার নাও, বিনিময় করো এবং ক্যাম্পাস স্পেসে সহপাঠীদের সঙ্গে যুক্ত হও।',
    art:'CAMPUS CONNECTIONS', artBn:'ক্যাম্পাস সংযোগ', chips:['Borrow','Swap','Campus Spaces'], chipsBn:['ধার','বিনিময়','ক্যাম্পাস স্পেস'],
    first:'Swap & share', firstBn:'বিনিময় ও শেয়ার', firstSub:'Connect & grow', firstSubBn:'একসঙ্গে এগিয়ে যাই', firstIcon:Icons.swap_horiz_rounded,
    second:'Campus Spaces', secondBn:'ক্যাম্পাস স্পেস', secondSub:'Connect with peers', secondSubBn:'সহপাঠীদের সঙ্গে', secondIcon:Icons.favorite_border_rounded),
  _PageData(tag:'BUILT FOR STUDENTS', tagBn:'শিক্ষার্থীদের জন্য তৈরি', title:'Real students.', titleBn:'শিক্ষার্থীর পরিচয়।',
    accent:'Stronger connections.', accentBn:'আস্থার বন্ধন।', description:'Verify your student identity to unlock buying and selling within your campus.',
    descriptionBn:'ক্যাম্পাসে কেনাবেচার জন্য তোমার শিক্ষার্থী পরিচয় যাচাই করো।',
    art:'STUDENT IDENTITY', artBn:'শিক্ষার্থীর পরিচয়', chips:['Student verification','Trust Passport'], chipsBn:['পরিচয় যাচাই','ট্রাস্ট পাসপোর্ট'],
    first:'Student ID', firstBn:'শিক্ষার্থী পরিচয়', firstSub:'Verification', firstSubBn:'পরিচয় যাচাই', firstIcon:Icons.badge_outlined,
    second:'Trust Passport', secondBn:'ট্রাস্ট পাসপোর্ট', secondSub:'Build your reputation', secondSubBn:'আস্থা গড়ে তোলো', secondIcon:Icons.verified_user_outlined),
];
