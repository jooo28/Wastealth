import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../../core/widgets/wastealth_brand.dart';
import '../spaces/campus_spaces.dart';
import '../campus_tools/campus_control_center.dart';
import '../campus_tools/campus_search.dart';
import '../notifications/notifications_screen.dart';
import '../chat/messages_screen.dart';
import '../profile/profile_screen.dart';
import '../profile/settings_screen.dart';
import '../legal/privacy_policy_screen.dart';
import '../legal/terms_conditions_screen.dart';
import '../recycle/recycle_tips_screen.dart';
import '../support/help_support_screen.dart';
import '../about/about_screen.dart';
import '../safety/safety_screen.dart';
import '../sell/my_listings_screen.dart';
import '../orders/orders_screen.dart';
import '../favorites/favorites_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onTabChange});
  final ValueChanged<int>? onTabChange;
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scaffold = GlobalKey<ScaffoldState>();
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _profile;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _notifications;
  String? _uid;

  void _bind(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    _profile = uid == null ? null : FirebaseFirestore.instance.collection('users').doc(uid).snapshots();
    _notifications = uid == null ? null : FirebaseFirestore.instance.collection('notifications').where('userId', isEqualTo: uid).where('isRead', isEqualTo: false).limit(1).snapshots(includeMetadataChanges: true);
  }

  void _market() {
    if (widget.onTabChange != null) {
      widget.onTabChange!(1);
    } else {
      openCampusPage(context, const CampusMarketplace());
    }
  }

  void _showProfile() {
    // Push instead of switching tabs so Back returns to this exact viewport.
    openCampusPage(context, const ProfileScreen());
  }

  Widget _header(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(children: [
      IconButton(tooltip: campusText(context, 'Menu', 'মেনু'), onPressed: () => _scaffold.currentState?.openDrawer(), icon: const Icon(Icons.menu_rounded)),
      const WastealthBrandMark(size: 34),
      const SizedBox(width: 5),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text('wastealth.', style: TextStyle(color: scheme.primary, fontSize: 24, fontWeight: FontWeight.w800, height: 1, letterSpacing: -.7), maxLines: 1),
        Text(campusText(context, 'The circular campus', 'টেকসই ক্যাম্পাস'), style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
      ])),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(key: ValueKey(_uid), stream: _notifications, builder: (context, snapshot) {
        final data = snapshot.data;
        final unread = !snapshot.hasError && data != null && !data.metadata.isFromCache &&
            !data.metadata.hasPendingWrites && data.docs.isNotEmpty;
        return IconButton(tooltip: campusText(context, 'Notifications', 'বিজ্ঞপ্তি'), onPressed: () => openCampusPage(context, const NotificationsScreen()), icon: Badge(isLabelVisible: unread, smallSize: 8, child: const Icon(Icons.notifications_none_rounded)));
      }),
      IconButton(tooltip: campusText(context, 'Messages', 'বার্তা'), onPressed: () => openCampusPage(context, const MessagesScreen()), icon: const Icon(Icons.chat_bubble_outline_rounded)),
    ]);
  }

  Widget _welcome(BuildContext context, User? user) => Row(children: [
    Expanded(child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(stream: _profile, builder: (context, snapshot) {
      final saved = snapshot.data?.data()?['fullName']?.toString().trim() ?? '';
      final fallback = user?.displayName?.trim() ?? '';
      final name = saved.isNotEmpty ? saved : fallback.isNotEmpty ? fallback : campusText(context, 'Student', 'শিক্ষার্থী');
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(campusText(context, 'WELCOME BACK', 'স্বাগতম'), style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10, letterSpacing: .7)),
        Text('${campusText(context, 'Hello,', 'হ্যালো,')} $name.', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w700)),
      ]);
    })),
    IconButton.filledTonal(onPressed: _showProfile, tooltip: campusText(context, 'Profile', 'প্রোফাইল'), icon: const Icon(Icons.person_outline_rounded)),
  ]);

  Drawer _drawer(BuildContext context) {
    Widget entry(String en, String bn, IconData icon, Widget page) => ListTile(
      leading: Icon(icon), title: Text(campusText(context, en, bn)), trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () { _scaffold.currentState?.closeDrawer(); openCampusPage(this.context, page); },
    );
    return Drawer(child: SafeArea(child: ListView(padding: const EdgeInsets.all(12), children: [
      Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const WastealthBrandMark(size: 58),
        const SizedBox(height: 6),
        Text('wastealth.', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Theme.of(context).colorScheme.primary)),
        Text(campusText(context, 'Your campus. Your possibilities.', 'আপনার ক্যাম্পাস। আপনার সম্ভাবনা।')),
      ])),
      const Divider(),
      const Align(alignment: Alignment.centerLeft, child: AppPreferenceActions()),
      entry('Campus control center', 'ক্যাম্পাস নিয়ন্ত্রণ কেন্দ্র', Icons.dashboard_customize_outlined, const CampusControlCenter()),
      entry('Campus search', 'ক্যাম্পাস অনুসন্ধান', Icons.search, const CampusUniversalSearch()),
      entry('Settings', 'সেটিংস', Icons.settings_outlined, const SettingsScreen()),
      entry('Privacy Policy', 'গোপনীয়তা নীতি', Icons.lock_outline, const PrivacyPolicyScreen()),
      entry('Terms & Conditions', 'শর্তাবলি', Icons.description_outlined, const TermsConditionsScreen()),
      entry('Recycle Tips', 'রিসাইকেল পরামর্শ', Icons.eco_outlined, const RecycleTipsScreen()),
      entry('Help & Support', 'সাহায্য ও সহায়তা', Icons.help_outline, const HelpSupportScreen()),
      entry('About Wastealth', 'Wastealth সম্পর্কে', Icons.info_outline, const AboutScreen()),
      entry('Safety Center', 'নিরাপত্তা কেন্দ্র', Icons.shield_outlined, const SafetyCenter()),
    ])));
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    _bind(user?.uid);
    return Scaffold(key: _scaffold, drawer: _drawer(context), body: SafeArea(bottom: false, child: CampusHomeContent(
      onMarket: _market,
      onOpenPage: (page) => openCampusPage(context, page),
      introBuilder: (context) => [
        _header(context),
        const SizedBox(height: 4),
        _welcome(context, user),
        const SizedBox(height: 6),
        const CampusHomeIntro(),
        const SizedBox(height: 6),
        CampusHomeSectionHeader(onMarket: _market),
      ],
    )));
  }
}

/// Home-only hero: full-width copy, with the JnU emblem in the eyebrow row.
/// Other screens retain their existing CampusIntro design.
class CampusHomeIntro extends StatelessWidget {
  const CampusHomeIntro({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? const Color(0xFFF8F2E7) : AppAppearance.moyaInk;
    return Container(
      key: const ValueKey('home-intro-hero'),
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 136),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: dark
          ? const [Color(0xFF353B2C), Color(0xFF20251D)]
          : const [AppAppearance.moyaCard, AppAppearance.moyaCardSoft]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dark ? const Color(0xFF47503C) : AppAppearance.moyaOutline),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(children: [
            Expanded(child: Text(campusText(context, 'THE CIRCULAR CAMPUS', 'টেকসই ক্যাম্পাস'),
              style: TextStyle(color: ink.withValues(alpha: .78), fontSize: 9,
                letterSpacing: 1.2, fontWeight: FontWeight.w700))),
            const SizedBox(width: 6),
            // Preserve the university emblem's original colors in both themes.
            // A small cream backing keeps the dark emblem strokes legible.
            Container(
              width: 36, height: 36,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F2E8),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.colorScheme.primary.withValues(alpha: .35)),
              ),
              child: Image.asset(
                'assets/images/jnu_emblem.png',
                key: const ValueKey('home-intro-jnu-emblem'),
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                semanticLabel: campusText(context, 'Jagannath University logo', 'জগন্নাথ বিশ্ববিদ্যালয়ের লোগো'),
              ),
            ),
          ]),
          const SizedBox(height: 3),
          Text(campusText(context, 'Your campus. Your community. Your marketplace.',
            'তোমার ক্যাম্পাস। তোমার কমিউনিটি। তোমার মার্কেটপ্লেস।'),
            key: const ValueKey('home-intro-headline'),
            style: TextStyle(color: ink, fontSize: 21, height: 1.12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(campusText(context, 'Made for JnU students to buy, share and connect.',
            'জবির শিক্ষার্থীদের কেনাকাটা, ভাগাভাগি ও সংযোগের জন্য তৈরি।'),
            key: const ValueKey('home-intro-subtitle'),
            style: TextStyle(color: ink.withValues(alpha: .90), fontSize: 12, height: 1.25)),
        ],
      ),
    );
  }
}

class CampusHomeSectionHeader extends StatelessWidget {
  const CampusHomeSectionHeader({super.key, required this.onMarket});
  final VoidCallback onMarket;

  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: Text(campusText(context, 'At a glance', 'এক নজরে'),
      style: Theme.of(context).textTheme.titleLarge)),
    Flexible(child: Align(alignment: Alignment.centerRight, child: TextButton(
      key: const ValueKey('home-view-all'),
      style: TextButton.styleFrom(minimumSize: const Size(0, 34),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      onPressed: onMarket,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(child: Text(campusText(context, 'View all', 'সব দেখুন'))),
        const SizedBox(width: 5),
        const Icon(Icons.arrow_outward_rounded, size: 16),
      ]),
    ))),
  ]);
}

/// Uses the actual laid-out intro height and available viewport, not an
/// estimate of the header. Discover starts at or after the first viewport.
/// Short screens / large accessibility text may scroll through the intro.
class CampusHomeContent extends StatelessWidget {
  const CampusHomeContent({super.key, required this.introBuilder,
    required this.onMarket, required this.onOpenPage});
  final List<Widget> Function(BuildContext) introBuilder;
  final VoidCallback onMarket;
  final ValueChanged<Widget> onOpenPage;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, bounds) {
    final horizontal = bounds.maxWidth < 355 ? 10.0 : 16.0;
    return CustomScrollView(
      key: const PageStorageKey('campus-home-scroll'),
      slivers: [
        SliverToBoxAdapter(child: Padding(
          padding: EdgeInsets.fromLTRB(horizontal, 3, horizontal, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: introBuilder(context)),
        )),
        SliverLayoutBuilder(builder: (context, constraints) {
          final remaining = math.max(0.0, constraints.viewportMainAxisExtent - constraints.precedingScrollExtent);
          const orbitInset = 6.0;
          final maxOrbit = math.min(400.0, math.max(1.0, constraints.crossAxisExtent - orbitInset * 2));
          // Retain a usable orbit on smaller phones rather than clipping
          // the lettering or shrinking accessible content without limit.
          final minOrbit = math.min(maxOrbit, constraints.viewportMainAxisExtent < 540 ? 220.0 : 245.0);
          const gap = 2.0;
          // Home controls sit on the sides of the ribbon, outside its lettering.
          // Recover their former separate row and the extra bottom padding.
          final size = ((remaining - gap) / CampusOrbit.artHeightFactor).clamp(minOrbit, maxOrbit).toDouble();
          return SliverToBoxAdapter(child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: remaining),
            child: Padding(padding: const EdgeInsets.fromLTRB(orbitInset, 0, orbitInset, gap),
              child: Align(alignment: Alignment.bottomCenter,
                child: CampusOrbit(size: size, homeLayout: true))),
          ));
        }),
        SliverToBoxAdapter(child: Padding(
          padding: EdgeInsets.fromLTRB(horizontal, 18, horizontal, 24),
          child: CampusHomeDiscover(onMarket: onMarket, onOpenPage: onOpenPage),
        )),
      ],
    );
  });
}

/// Home-only additions: existing destinations, no new database reads.
class CampusHomeDiscover extends StatelessWidget {
  const CampusHomeDiscover({super.key, required this.onMarket, required this.onOpenPage});
  final VoidCallback onMarket;
  final ValueChanged<Widget> onOpenPage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    String t(String en, String bn) => campusText(context, en, bn);
    Widget heading(String en, String bn, String title, String titleBn, String desc, String descBn) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t(en, bn), style: theme.textTheme.labelSmall?.copyWith(color: scheme.primary, fontWeight: FontWeight.w700, letterSpacing: .7)),
        const SizedBox(height: 3),
        Text(t(title, titleBn), style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(t(desc, descBn), style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
      ],
    );
    final shortcuts = <(String, IconData, String, String, String, String, Widget)>[
      ('listings', Icons.inventory_2_outlined, 'My Listings', 'আমার পণ্য', 'Manage your items', 'পণ্য পরিচালনা করুন', const MyListingsScreen()),
      ('orders', Icons.receipt_long_outlined, 'My Orders', 'আমার অর্ডার', 'Track your activity', 'অর্ডারের অবস্থা দেখুন', const OrdersScreen()),
      ('saved', Icons.favorite_border_rounded, 'Saved Items', 'সংরক্ষিত পণ্য', 'Keep favourites close', 'পছন্দের পণ্য দেখুন', const FavoritesScreen()),
      ('messages', Icons.chat_bubble_outline_rounded, 'Messages', 'বার্তা', 'Stay connected', 'যোগাযোগ রাখুন', const MessagesScreen()),
    ];
    return Column(key: const ValueKey('home-discover'), crossAxisAlignment: CrossAxisAlignment.start, children: [
      heading('THE CAMPUS COLLECTIVE', 'আমাদের ক্যাম্পাস', 'Discover', 'এক্সপ্লোর করুন', 'Make more of every campus day.', 'ক্যাম্পাসের প্রতিদিন হোক সম্ভাবনাময়।'),
      const SizedBox(height: 12),
      CampusAction(icon: Icons.grid_view_rounded, title: t('Explore your marketplace', 'মার্কেটপ্লেস দেখুন'), subtitle: t('11 dedicated spaces. Endless possibilities.', '১১টি আলাদা স্পেস। অসীম সম্ভাবনা।'), onTap: onMarket),
      LayoutBuilder(builder: (context, bounds) {
        final columns = bounds.maxWidth >= 300 && MediaQuery.textScalerOf(context).scale(14) <= 21 ? 2 : 1;
        final width = (bounds.maxWidth - (columns - 1) * 10) / columns;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final space in [campusSpaces[8], campusSpaces[10]])
            SizedBox(width: width, child: CampusSpaceTile(space: space, onTap: () => onOpenPage(CampusSpacePage(space: space)))),
        ]);
      }),
      const SizedBox(height: 22),
      heading('QUICK ACCESS', 'সহজ প্রবেশ', 'Your campus desk', 'আপনার ক্যাম্পাস ডেস্ক', 'Everything important, within reach.', 'প্রয়োজনীয় সবকিছু হাতের নাগালে।'),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, bounds) {
        final columns = bounds.maxWidth >= 300 && MediaQuery.textScalerOf(context).scale(14) <= 21 ? 2 : 1;
        final width = (bounds.maxWidth - (columns - 1) * 10) / columns;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final item in shortcuts) SizedBox(width: width, child: _HomeShortcut(
            key: ValueKey('home-shortcut-${item.$1}'), icon: item.$2, title: t(item.$3, item.$4), subtitle: t(item.$5, item.$6), onTap: () => onOpenPage(item.$7))),
        ]);
      }),
      const SizedBox(height: 20),
      CampusAction(icon: Icons.dashboard_customize_outlined, title: t('Campus control center', 'ক্যাম্পাস নিয়ন্ত্রণ কেন্দ্র'), subtitle: t('Search, pinned spaces and activity', 'অনুসন্ধান, পিন করা স্পেস ও কার্যক্রম'), onTap: () => onOpenPage(const CampusControlCenter())),
      _HomeSafetyCard(onTap: () => onOpenPage(const SafetyCenter())),
      const SizedBox(height: 12),
      CampusAction(icon: Icons.eco_outlined, title: t('A smarter way to recycle', 'স্মার্ট রিসাইকেল'), subtitle: t('Reuse and share responsibly.', 'দায়িত্বশীলভাবে পুনঃব্যবহার ও শেয়ার করুন।'), onTap: () => onOpenPage(const RecycleTipsScreen())),
      Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Center(child: Column(children: [
        Icon(Icons.eco_outlined, color: scheme.primary, size: 27),
        const SizedBox(height: 6),
        Text(t('Less waste. More community.', 'কম অপচয়। বেশি সহযোগিতা।'), textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
        const SizedBox(height: 4),
        Text('WASTEALTH · JnU', style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant, letterSpacing: 1)),
      ]))),
    ]);
  }
}

class _HomeShortcut extends StatelessWidget {
  const _HomeShortcut({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(color: scheme.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19), side: BorderSide(color: scheme.outlineVariant)), clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Container(width: 36, height: 36, decoration: BoxDecoration(color: scheme.primary.withValues(alpha: .12), borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: scheme.primary, size: 22)), const Spacer(), Icon(Icons.arrow_outward_rounded, size: 16, color: scheme.onSurfaceVariant)]),
        const SizedBox(height: 10),
        Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
      ]))),
    );
  }
}

class _HomeSafetyCard extends StatelessWidget {
  const _HomeSafetyCard({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    String t(String en, String bn) => campusText(context, en, bn);
    return Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: BoxDecoration(
      gradient: LinearGradient(colors: dark ? const [Color(0xFF353B2C), Color(0xFF20251D)] : const [AppAppearance.moyaCard, AppAppearance.moyaCardSoft]),
      border: Border.all(color: scheme.outlineVariant), borderRadius: BorderRadius.circular(20),
    ), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(t('THE SMARTER CAMPUS', 'নিরাপদ ক্যাম্পাস'), style: theme.textTheme.labelSmall?.copyWith(color: scheme.primary, letterSpacing: .6, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t('Trade with', 'আস্থার সঙ্গে'), style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
        Text(t('confidence.', 'কেনাবেচা।'), style: theme.textTheme.headlineSmall?.copyWith(color: scheme.primary, fontStyle: FontStyle.italic, fontWeight: FontWeight.w600)),
      ])), const SizedBox(width: 8), Container(width: 62, height: 62, decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primary.withValues(alpha: .09), border: Border.all(color: scheme.primary.withValues(alpha: .40))), child: Icon(Icons.verified_user_outlined, color: scheme.primary, size: 35))]),
      const SizedBox(height: 8),
      Text(t('Meet safely. Protect your information. Make better campus exchanges.', 'নিরাপদে লেনদেন করুন এবং ব্যক্তিগত তথ্য সুরক্ষিত রাখুন।'), style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurface)),
      const SizedBox(height: 12),
      FilledButton(key: const ValueKey('home-safety-guide'), onPressed: onTap,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: Text(t('Safety guide', 'নিরাপত্তা নির্দেশিকা'))),
          const SizedBox(width: 5),
          const Icon(Icons.arrow_outward_rounded, size: 16),
        ])),
    ]));
  }
}

/// The emblem is a stationary, non-interactive layer. Only feature nodes orbit.
class CampusOrbit extends StatefulWidget {
  const CampusOrbit({super.key, required this.size, this.largeText = false, this.homeLayout = false});
  static const double artHeightFactor = 1.18;
  static const double controlsHeight = 44;
  final double size;
  final bool largeText;
  final bool homeLayout;
  @override State<CampusOrbit> createState() => _CampusOrbitState();
}
class _CampusOrbitState extends State<CampusOrbit> {
  int _selected = 0;
  double _turns = 0;
  double _drag = 0;
  void _choose(int value) {
    final n = campusSpaces.length;
    final next = value % n;
    var delta = next - _selected;
    if (delta > n ~/ 2) delta -= n;
    if (delta < -(n ~/ 2)) delta += n;
    setState(() { _selected = next; _turns -= delta; });
  }
  @override Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final selected = campusSpaces[_selected];
    final s = math.max(1.0, widget.size);
    final nodeWidth = s * .218;
    final nodeHeight = s * .20;
    final bubble = s * .116;
    final radius = s * .375;
    final centerSize = s * (widget.homeLayout ? .54 : .52);
    Widget arrow({required bool next}) => IconButton(
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: const EdgeInsets.all(5),
      tooltip: next ? campusText(context, 'Next feature', 'পরের সুবিধা')
        : campusText(context, 'Previous feature', 'আগের সুবিধা'),
      onPressed: () => _choose(_selected + (next ? 1 : -1)),
      icon: Icon(next ? Icons.chevron_right_rounded : Icons.chevron_left_rounded),
    );
    final sideWidth = math.min(44.0, s * .18);

    return Column(mainAxisSize: MainAxisSize.min, children: [
      GestureDetector(
        onHorizontalDragStart: (_) => _drag = 0,
        onHorizontalDragUpdate: (details) => _drag += details.delta.dx,
        onHorizontalDragEnd: (_) { if (_drag.abs() > 18) _choose(_selected + (_drag < 0 ? 1 : -1)); },
        child: SizedBox(width: s, height: s * CampusOrbit.artHeightFactor, child: Stack(alignment: Alignment.topCenter, children: [
          // Both masks are extracted from the original 2000 x 1862 emblem.
          // The ribbon letters sit below the rotating node bounds, and the
          // original asset remains unchanged for other screens.
          Positioned(top: s * .28, left: s * .02, width: s * .96, height: s * .96 * 1862 / 2000,
            child: IgnorePointer(child: Opacity(opacity: theme.brightness == Brightness.dark ? .25 : .23,
              child: Image.asset('assets/images/jnu_orbit_watermark.png', fit: BoxFit.contain, color: scheme.primary, colorBlendMode: BlendMode.srcIn, filterQuality: FilterQuality.high, excludeFromSemantics: true)))),
          Positioned(top: s * (.28 + .96 * 1515 / 2000), left: s * (.02 + .96 * 376 / 2000), width: s * .96 * 1270 / 2000, height: s * .96 * 295 / 2000,
            child: IgnorePointer(child: Semantics(label: 'জগন্নাথ বিশ্ববিদ্যালয়', image: true,
              child: Image.asset('assets/images/jnu_orbit_lettering.png', key: const ValueKey('campus-orbit-lettering'), fit: BoxFit.contain,
                color: theme.brightness == Brightness.dark ? const Color(0xFFF8E3B3) : scheme.onSurface,
                colorBlendMode: BlendMode.srcIn, filterQuality: FilterQuality.high, excludeFromSemantics: true)))),
          Positioned(top: 0, left: 0, width: s, height: s, child: IgnorePointer(child: CustomPaint(painter: _OrbitRings(scheme.primary.withValues(alpha: .25))))),
          TweenAnimationBuilder<double>(tween: Tween(end: _turns), duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 360), curve: Curves.easeOutCubic, builder: (context, rotation, child) {
            return Stack(children: [for (var i=0;i<campusSpaces.length;i++)
              Positioned(
                left: s/2 + radius * math.cos((i+rotation)*2*math.pi/campusSpaces.length-math.pi/2) - nodeWidth/2,
                top: s/2 + radius * math.sin((i+rotation)*2*math.pi/campusSpaces.length-math.pi/2) - nodeHeight/2,
                width: nodeWidth, height: nodeHeight,
                child: Semantics(button: true, selected: i == _selected, label: campusSpaces[i].title(context), child: InkWell(
                  key: ValueKey('campus-orbit-node-${campusSpaces[i].id}'), onTap: () => _choose(i), borderRadius: BorderRadius.circular(12),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: bubble, height: bubble, decoration: BoxDecoration(shape: BoxShape.circle, color: i == _selected ? scheme.primary : scheme.surface, border: Border.all(color: i == _selected ? scheme.primary : scheme.outlineVariant), boxShadow: i == _selected ? [BoxShadow(color: scheme.primary.withValues(alpha: .22), blurRadius: 9, spreadRadius: 2)] : null), child: Icon(campusSpaces[i].icon, color: i == _selected ? scheme.onPrimary : campusSpaces[i].ink(context), size: bubble*.53)),
                    SizedBox(height: s * .006),
                    Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(campusSpaces[i].title(context), textAlign: TextAlign.center, maxLines: 1, style: TextStyle(fontSize: (s*.028).clamp(8.0,10.5).toDouble(), height: 1.0, color: i == _selected ? scheme.primary : scheme.onSurface, fontWeight: i == _selected ? FontWeight.w700 : FontWeight.w500)))),
                  ]),
                )),
              ),
            ]);
          }),
          // Keep the icon, selected name and real Explore button together
          // in the center at every size and in both languages. The fitted
          // content avoids the old large-text fallback below the orbit.
          Positioned(top: (s - centerSize) / 2, left: (s - centerSize) / 2, child: Container(
            key: const ValueKey('campus-orbit-center'),
            width: centerSize, height: centerSize,
            decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.surface, border: Border.all(color: scheme.primary.withValues(alpha: .5))),
            child: InkWell(customBorder: const CircleBorder(), onTap: () => openCampusSpace(context, selected), child: Center(child: SizedBox(
              width: centerSize * .84, height: centerSize * .84,
              child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: 106, child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(selected.icon, key: const ValueKey('campus-orbit-selected-icon'), color: scheme.primary, size: 36),
                const SizedBox(height: 4),
                Text(selected.title(context), key: const ValueKey('campus-orbit-selected-title'), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, height: 1.05, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                FilledButton(
                  key: const ValueKey('campus-orbit-explore'),
                  onPressed: () => openCampusSpace(context, selected),
                  style: FilledButton.styleFrom(backgroundColor: scheme.primary, foregroundColor: scheme.onPrimary, minimumSize: const Size(0, 28), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), visualDensity: VisualDensity.compact, tapTargetSize: MaterialTapTargetSize.shrinkWrap, shape: const StadiumBorder()),
                  child: Text(campusText(context,'Explore →','দেখুন →'), maxLines: 1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ]))),
            ))),
          )),
          if (widget.homeLayout) ...[
            // At the very bottom, the controls remain outside the lettering
            // and below the rotating nodes, even at the smallest Home size.
            Positioned(left: 0, bottom: 0, width: sideWidth, height: sideWidth,
              child: arrow(next: false)),
            Positioned(right: 0, bottom: 0, width: sideWidth, height: sideWidth,
              child: arrow(next: true)),
          ],
        ])),
      ),
      if (!widget.homeLayout)
        SizedBox(height: CampusOrbit.controlsHeight, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          arrow(next: false),
          const SizedBox(width: 30),
          arrow(next: true),
        ])),
    ]);
  }
}
class _OrbitRings extends CustomPainter {
  const _OrbitRings(this.color);
  final Color color;
  @override void paint(Canvas canvas, Size size) {
    final p = Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=1;
    final center = size.center(Offset.zero);
    canvas.drawCircle(center, size.width*.375, p);
    canvas.drawCircle(center, size.width*.303, p..color=color.withValues(alpha: .12));
    canvas.drawCircle(center, size.width*.25, p);
  }
  @override bool shouldRepaint(covariant _OrbitRings oldDelegate) => oldDelegate.color != color;
}
