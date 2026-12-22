import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../campus_tools/local_workspace_preferences.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../categories/categories_screen.dart';
import '../marketplace/search_screen.dart';
import '../cart/cart_screen.dart';
import '../sell/sell_screen.dart';
import '../sell/my_listings_screen.dart';
import '../orders/orders_screen.dart';
import '../lending/lending_screen.dart';
import '../campus/campus_screen.dart';
import '../swap/swap_screen.dart';
import '../discovery/discovery_screen.dart';
import '../favorites/favorites_screen.dart';
import 'workspace_ui.dart';
import 'workspace_personal_activity.dart';

String campusText(BuildContext context, String en, String bn) =>
    Localizations.localeOf(context).languageCode == 'bn' ? bn : en;

class CampusSpace {
  const CampusSpace(this.id, this.en, this.bn, this.icon, this.description, this.descriptionBn, this.accent);
  final String id, en, bn, description, descriptionBn;
  final IconData icon;
  final Color accent;
  String title(BuildContext c) => campusText(c, en, bn);
  String subtitle(BuildContext c) => campusText(c, description, descriptionBn);
  Color ink(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? accent : Theme.of(c).colorScheme.primary;
}

const campusSpaces = <CampusSpace>[
  CampusSpace('buy', 'Buy', 'কিনুন', Icons.shopping_bag_outlined, 'Find your essentials', 'প্রয়োজনীয় পণ্য খুঁজুন', Color(0xFFDDBB7D)),
  CampusSpace('sell', 'Sell', 'বিক্রি', Icons.sell_outlined, 'Give items a new life', 'পণ্যকে নতুন জীবন দিন', Color(0xFFDDBB7D)),
  CampusSpace('lend', 'Lend', 'ধার দিন', Icons.volunteer_activism_outlined, 'Share what you own', 'নিজের পণ্য ধার দিন', Color(0xFFA2C4A6)),
  CampusSpace('borrow', 'Borrow', 'ধার নিন', Icons.inventory_2_outlined, 'Borrow for free', 'বিনামূল্যে ধার নিন', Color(0xFFA2C4A6)),
  CampusSpace('giveaway', 'Giveaway', 'উপহার', Icons.card_giftcard_outlined, 'Give a little good', 'বিনামূল্যে উপহার দিন', Color(0xFFD6A6B9)),
  CampusSpace('lostFound', 'Lost & Found', 'হারানো ও প্রাপ্তি', Icons.search_rounded, 'Find what matters', 'হারানো জিনিস খুঁজুন', Color(0xFF9FBAD7)),
  CampusSpace('kit', 'Starter Kits', 'স্টার্টার কিট', Icons.backpack_outlined, 'Start with confidence', 'ক্যাম্পাসের প্রয়োজনীয় কিট', Color(0xFFC5B3DC)),
  CampusSpace('swap', 'Swap', 'বিনিময়', Icons.swap_horiz_rounded, 'Exchange, not waste', 'পণ্য বিনিময় করুন', Color(0xFFDDBB7D)),
  CampusSpace('smart', 'Smart Match', 'স্মার্ট ম্যাচ', Icons.auto_awesome_outlined, 'Find what you need', 'প্রয়োজন অনুযায়ী মিল খুঁজুন', Color(0xFFC5B3DC)),
  CampusSpace('wish', 'Wishlist', 'পছন্দের তালিকা', Icons.favorite_border_rounded, 'Save it for later', 'পছন্দের পণ্য সংরক্ষণ', Color(0xFFD6A6B9)),
  CampusSpace('sos', 'Campus SOS', 'জরুরি সাহায্য', Icons.bolt_rounded, 'Help when it matters', 'জরুরি প্রয়োজনে সহযোগিতা', Color(0xFFDFA18F)),
];

Future<void> openCampusPage(BuildContext context, Widget page) async {
  await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
}

// In-memory navigation hints scoped to the current Navigator. Stable route IDs
// are additionally persisted per signed-in account; no transaction data is stored.
class _WorkspaceNavigationMemory {
  _WorkspaceNavigationMemory(this.uid);
  final String? uid;
  final recentSpace = ValueNotifier<String?>(null);
  final recentActions = <String, String>{};
}

final _workspaceNavigation = Expando<_WorkspaceNavigationMemory>();
_WorkspaceNavigationMemory _navigationMemory(BuildContext context) {
  final navigator = Navigator.of(context);
  final uid = _workspaceUid();
  final current = _workspaceNavigation[navigator];
  if (current != null && current.uid == uid) return current;
  final memory = _WorkspaceNavigationMemory(uid);
  _workspaceNavigation[navigator] = memory;
  return memory;
}

String? _workspaceUid() {
  try { return FirebaseAuth.instance.currentUser?.uid; } catch (_) { return null; }
}

void _rememberWorkspace(String space, {String? action}) {
  final uid = _workspaceUid();
  if (uid != null) unawaited(LocalWorkspacePreferences(uid).remember(space, action: action));
}

Future<void> openCampusSpace(BuildContext context, CampusSpace space, {String? initialActionId}) async {
  final memory = _navigationMemory(context);
  memory.recentSpace.value = space.id;
  _rememberWorkspace(space.id);
  // Keep the original platform route and system back behavior. The entrance
  // motion is inside the workspace; the quick panel uses a modal slide-up.
  await openCampusPage(context, CampusSpacePage(space: space, initialActionId: initialActionId));
}

class CampusIntro extends StatelessWidget {
  const CampusIntro({super.key, required this.eyebrow, required this.title, required this.subtitle, this.icon = Icons.eco_outlined, this.compact = false});
  final String eyebrow, title, subtitle;
  final IconData icon;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? const Color(0xFFF8F2E7) : AppAppearance.moyaInk;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 12 : 19),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: dark ? const [Color(0xFF353B2C), Color(0xFF20251D)] : const [AppAppearance.moyaCard, AppAppearance.moyaCardSoft]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dark ? const Color(0xFF47503C) : AppAppearance.moyaOutline),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(eyebrow, style: TextStyle(color: ink.withValues(alpha: .78), fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          SizedBox(height: compact ? 3 : 7),
          Text(title, style: TextStyle(color: ink, fontSize: compact ? 22 : 27, height: 1.12, fontWeight: FontWeight.w600)),
          SizedBox(height: compact ? 3 : 7),
          Text(subtitle, style: TextStyle(color: ink.withValues(alpha: .85), fontSize: 11, height: 1.2)),
        ])),
        const SizedBox(width: 8),
        Icon(icon, color: ink.withValues(alpha: .65), size: compact ? 39 : 53),
      ]),
    );
  }
}

class CampusSpaceTile extends StatelessWidget {
  const CampusSpaceTile({super.key, required this.space, required this.onTap});
  final CampusSpace space;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19), side: BorderSide(color: scheme.outlineVariant)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Container(width: 42, height: 42, decoration: BoxDecoration(color: space.ink(context).withValues(alpha: .12), borderRadius: BorderRadius.circular(13)), child: Icon(space.icon, color: space.ink(context))), const Spacer(), Icon(Icons.arrow_outward_rounded, size: 17, color: scheme.onSurfaceVariant)]),
        const SizedBox(height: 10),
        Text(space.title(context), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(space.subtitle(context), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
      ]))),
    );
  }
}

class CampusAction extends StatelessWidget {
  const CampusAction({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5), leading: Icon(icon, color: Theme.of(context).colorScheme.primary), title: Text(title), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right_rounded), onTap: onTap),
  );
}

class CampusMarketplace extends StatelessWidget {
  const CampusMarketplace({super.key, this.onBack});
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(toolbarHeight: MediaQuery.textScalerOf(context).scale(16)>20?80:56, leading: BackButton(onPressed: onBack), title: Text(campusText(context, 'Marketplace', 'মার্কেটপ্লেস'), maxLines: 2), actions: [
      ValueListenableBuilder<String?>(
        valueListenable: _navigationMemory(context).recentSpace,
        builder: (context, id, _) {
          if (id == null) return const SizedBox.shrink();
          final space = campusSpaces.firstWhere((space) => space.id == id);
          return IconButton(
            key: const ValueKey('workspace-reopen-recent'),
            tooltip: campusText(context, 'Reopen ${space.en}', '${space.bn} আবার খুলুন'),
            onPressed: () => openCampusSpace(context, space),
            icon: const Icon(Icons.history_rounded),
          );
        },
      ),
      const AppPreferenceActions(),
    ]),
    body: LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 650 ? 3 : 2;
      final w = (constraints.maxWidth - 32 - (columns - 1) * 10) / columns;
      return ListView(key: const PageStorageKey<String>('campus-marketplace-scroll'), padding: const EdgeInsets.fromLTRB(16, 8, 16, 135), children: [
        CampusIntro(eyebrow: campusText(context, 'THE CAMPUS COLLECTIVE', 'ক্যাম্পাস কমিউনিটি'), title: campusText(context, 'One campus.\nEndless possibilities.', 'এক ক্যাম্পাস।\nঅসীম সম্ভাবনা।'), subtitle: campusText(context, 'Choose your dedicated workspace.', 'নিজের কাজের স্পেস বেছে নিন।'), icon: Icons.grid_view_rounded),
        const SizedBox(height: 18),
        Text(campusText(context, 'Explore spaces', 'স্পেস বেছে নিন'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [for (final space in campusSpaces) SizedBox(width: space.id == 'sos' && columns == 2 ? constraints.maxWidth - 32 : w, child: CampusSpaceTile(space: space, onTap: () => openCampusSpace(context, space)))]),
      ]);
    }),
  );
}

/// One dedicated workspace per feature; the hub layout above stays unchanged.
/// Routes are real existing feature screens, not duplicated transaction logic.
class WorkspaceDestination {
  const WorkspaceDestination(this.id, this.title, this.subtitle, this.icon, this.page);
  final String id;
  final WorkspaceWords title, subtitle;
  final IconData icon;
  final Widget page;
}
class WorkspaceDefinition {
  const WorkspaceDefinition(this.headline, this.subtitle, this.actions, this.guide);
  final WorkspaceWords headline, subtitle;
  final List<WorkspaceDestination> actions;
  final List<WorkspaceWords> guide;
}

WorkspaceDefinition workspaceDefinition(String id) {
  WorkspaceDestination a(String key, WorkspaceWords title, WorkspaceWords sub, IconData icon, Widget page) => WorkspaceDestination(key,title,sub,icon,page);
  switch(id) {
    case 'buy': return WorkspaceDefinition(('Find it. Make it yours.','খুঁজে নিন। নিজের করে নিন।'),('Shop within your campus community. Follow purchases from cart to completion.','ক্যাম্পাসের মধ্যেই কেনাকাটা করুন। কার্ট থেকে পণ্য গ্রহণ পর্যন্ত সব দেখুন।'),[
      a('browse',('Browse products','পণ্য দেখুন'),('Search and filter real listings','বাস্তব পণ্য খুঁজুন ও ফিল্টার করুন'),Icons.search,const SearchScreen()),
      a('categories',('Categories','ক্যাটাগরি'),('Find products by category','ক্যাটাগরি অনুযায়ী পণ্য খুঁজুন'),Icons.category_outlined,const CategoriesScreen()),
      a('cart',('Shopping cart','কার্ট'),('Review your selection and checkout','নির্বাচিত পণ্য যাচাই ও চেকআউট'),Icons.shopping_cart_outlined,const CartScreen()),
      a('purchases',('My purchases & history','আমার কেনাকাটা ও ইতিহাস'),('Track, cancel when allowed, and review orders','অর্ডার দেখুন, প্রযোজ্য হলে বাতিল ও মূল্যায়ন করুন'),Icons.receipt_long_outlined,const OrdersScreen(initialTab:0,lockTab:true)),
      a('favorites',('Saved products','সংরক্ষিত পণ্য'),('Return to products you liked','পছন্দের পণ্যে ফিরে যান'),Icons.favorite_border,const FavoritesScreen()),
    ],const [('Find a product and check its details','পণ্য খুঁজে বিস্তারিত যাচাই'),('Review quantity and checkout','পরিমাণ যাচাই ও চেকআউট'),('Place an order and track its status','অর্ডার দিয়ে অবস্থা দেখুন'),('Receive the item and review when available','পণ্য গ্রহণ ও প্রযোজ্য মূল্যায়ন')]);
    case 'sell': return WorkspaceDefinition(('Give items a second life.','পণ্যকে নতুন জীবন দিন।'),('Create listings, manage stock and respond to buyers in one place.','এক জায়গায় পণ্য যোগ, মজুদ পরিচালনা ও ক্রেতার অর্ডার দেখুন।'),[
      a('create',('Create listing','পণ্য যোগ করুন'),('Photo, details, price and stock','ছবি, বিবরণ, মূল্য ও মজুদ'),Icons.add_circle_outline,const SellScreen()),
      a('listings',('My listings','আমার পণ্য'),('Manage and edit your products','পণ্য পরিচালনা ও সম্পাদনা'),Icons.inventory_2_outlined,const MyListingsScreen()),
      a('orders',('Selling orders & history','বিক্রির অর্ডার ও ইতিহাস'),('Review buyer requests and complete sales','ক্রেতার আবেদন ও বিক্রির অগ্রগতি দেখুন'),Icons.receipt_long_outlined,const OrdersScreen(initialTab:1,lockTab:true)),
    ],const [('Add photos and item information','ছবি ও পণ্যের তথ্য দিন'),('Set price, stock and exchange details','মূল্য, মজুদ ও হস্তান্তরের তথ্য দিন'),('Publish and manage orders','প্রকাশ ও অর্ডার পরিচালনা করুন'),('Hand over and complete the order','হস্তান্তর ও অর্ডার সম্পন্ন করুন')]);
    case 'lend':
    case 'borrow':
      final lending=id=='lend';
      return WorkspaceDefinition(lending?('Share what you have.','যা আছে ভাগ করে নিন।'):('Borrow more. Buy less.','ধার নিন। খরচ কমান।'),lending?('Manage your items, incoming requests and returns. No payment or deposit.','পণ্য, আসা আবেদন ও ফেরত পরিচালনা করুন। টাকা বা জামানত নেই।'):('Find free essentials, request them and manage your return dates.','বিনামূল্যে পণ্য খুঁজুন, আবেদন ও ফেরতের সময় পরিচালনা করুন।'),[
        if(lending) ...[
          a('create',('Lend an item','ধার দেওয়ার পণ্য যোগ'),('Post an item with conditions and duration','শর্ত ও সময়সহ পণ্য পোস্ট করুন'),Icons.add_circle_outline,const LendingCreatePage(wanted:false)),
          a('items',('My lending items','আমার ধার দেওয়ার পণ্য'),('Manage availability and item details','পণ্যের প্রাপ্যতা ও তথ্য পরিচালনা'),Icons.inventory_2_outlined,const LendingSpaceScreen(lending:true)),
          a('wanted',('Student needs','শিক্ষার্থীর প্রয়োজন'),('Find needs and offer your item','প্রয়োজন দেখে ধার দেওয়ার প্রস্তাব দিন'),Icons.volunteer_activism_outlined,const LendingSpaceScreen(lending:true,initialTab:1)),
        ] else ...[
          a('browse',('Find items to borrow','ধার নেওয়ার পণ্য খুঁজুন'),('Explore available items','উপলভ্য পণ্য দেখুন'),Icons.search,const LendingSpaceScreen(lending:false)),
          a('create',('Post a need','প্রয়োজন জানিয়ে পোস্ট'),('Ask for an item you cannot find','খুঁজে না পেলে প্রয়োজন জানান'),Icons.add_circle_outline,const LendingCreatePage(wanted:true)),
          a('wanted',('My needs & offers','আমার প্রয়োজন ও প্রস্তাব'),('Review lending offers for your needs','নিজের প্রয়োজনের ধার প্রস্তাব দেখুন'),Icons.bookmark_border,const LendingSpaceScreen(lending:false,initialTab:1)),
        ],
        a('requests',lending?('Incoming requests','আসা আবেদন'):('My requests','আমার আবেদন'),('Pending, accepted and handover confirmation','অপেক্ষমাণ, গৃহীত ও হস্তান্তর নিশ্চয়ন'),Icons.assignment_outlined,LendingPersonalActivity(lending:lending,statusGroup:'requests')),
        a('active',('Active loans & returns','সক্রিয় ধার ও ফেরত'),('Track dates, extensions and return confirmation','সময়, সময় বৃদ্ধি ও ফেরত নিশ্চয়ন'),Icons.calendar_today_outlined,LendingPersonalActivity(lending:lending,statusGroup:'loans')),
        a('history',('History','ইতিহাস'),('Returned, cancelled and rejected activity','ফেরত, বাতিল ও প্রত্যাখ্যাত কার্যক্রম'),Icons.history_rounded,LendingPersonalActivity(lending:lending,history:true)),
      ],const [('Choose or post an item','পণ্য নির্বাচন বা পোস্ট'),('Request and accept','আবেদন ও গ্রহণ'),('Handover and verify receipt','হস্তান্তর ও গ্রহণ যাচাই'),('Use within the agreed period','সম্মত সময়ের মধ্যে ব্যবহার'),('Return and confirm with QR/PIN','ফেরত দিয়ে কিউআর বা পিন যাচাই')]);
    case 'giveaway':
    case 'kit':
    case 'lostFound':
      final lost=id=='lostFound', kit=id=='kit';
      return WorkspaceDefinition(lost?('Find what matters.','হারানো জিনিস ফিরে পান।'):kit?('Start prepared.','প্রস্তুতি নিয়ে শুরু করুন।'):('Give a little. Help a lot.','অল্প দিন। অনেক সাহায্য করুন।'),lost?('Report lost or found property and manage private claims.','হারানো বা পাওয়া পণ্যের পোস্ট ও ব্যক্তিগত দাবি পরিচালনা করুন।'):kit?('Discover or share academic bundles and manage distribution.','একাডেমিক কিট খুঁজুন বা দিন এবং বিতরণ পরিচালনা করুন।'):('Give useful items a new home and follow your applications.','ব্যবহারযোগ্য পণ্য উপহার দিন ও নিজের আবেদন দেখুন।'),[
        if(lost) ...[
          a('lost',('Lost items','হারানো পণ্য'),('Explore lost-item reports','হারানো পণ্যের পোস্ট দেখুন'),Icons.search,const CampusFeed(kind:'lostFound')),
          a('found',('Found items','পাওয়া পণ্য'),('Explore found-item reports','পাওয়া পণ্যের পোস্ট দেখুন'),Icons.find_in_page_outlined,const CampusFeed(kind:'lostFound',initialFound:true)),
          a('report-lost',('Report lost item','হারানো পণ্যের পোস্ট'),('Describe the item and ownership question','পণ্য ও মালিকানা প্রশ্ন লিখুন'),Icons.add_circle_outline,const CampusCreatePage(kind:'lost')),
          a('report-found',('Report found item','পাওয়া পণ্যের পোস্ট'),('Help return an item to its owner','মালিককে পণ্য ফিরিয়ে দিতে সাহায্য করুন'),Icons.add_circle_outline,const CampusCreatePage(kind:'found')),
        ] else ...[
          a('browse',kit?('Explore kits','কিট দেখুন'):('Explore giveaways','উপহার দেখুন'),('Browse and apply for available posts','উপলভ্য পোস্ট দেখে আবেদন করুন'),kit?Icons.backpack_outlined:Icons.card_giftcard_outlined,CampusFeed(kind:id)),
          a('create',kit?('Create a kit','কিট তৈরি'):('Give something away','উপহার দিন'),('Create a post and manage applicants','পোস্ট তৈরি ও আবেদনকারী পরিচালনা'),Icons.add_circle_outline,CampusCreatePage(kind:id)),
        ],
        a('posts',('My posts & applicants','আমার পোস্ট ও আবেদনকারী'),('Select a participant and manage handover','অংশগ্রহণকারী নির্বাচন ও হস্তান্তর পরিচালনা'),Icons.inventory_2_outlined,CampusFeed(kind:id,initialMine:true)),
        a('activity',('My applications & history','আমার আবেদন ও ইতিহাস'),('Find personal claims, selected exchanges and past posts','নিজের দাবি, নির্বাচিত আদান-প্রদান ও আগের পোস্ট খুঁজুন'),Icons.history_rounded,WorkspacePersonalActivity(kind:id)),
      ],const [('Explore or create a post','পোস্ট দেখুন বা তৈরি করুন'),('Apply and review eligible claims','আবেদন ও প্রযোজ্য দাবি যাচাই'),('Select a participant and arrange handover','অংশগ্রহণকারী নির্বাচন ও হস্তান্তর ঠিক করুন'),('Confirm actual receipt with QR/PIN','কিউআর বা পিন দিয়ে প্রকৃত গ্রহণ নিশ্চিত করুন')]);
    case 'swap': return WorkspaceDefinition(('Trade things. Not just money.','শুধু টাকা নয়। পণ্য বিনিময় করুন।'),('Explore exchanges, manage offers and confirm both receipts.','বিনিময় খুঁজুন, অফার পরিচালনা ও উভয়ের গ্রহণ নিশ্চিত করুন।'),[
      a('browse',('Explore swaps','বিনিময় দেখুন'),('Find items offered by students','শিক্ষার্থীদের বিনিময়ের পণ্য খুঁজুন'),Icons.search,const SwapMarketplace()),
      a('create',('List an item','বিনিময়ের পণ্য পোস্ট'),('Offer your own item for exchange','নিজের পণ্য বিনিময়ের প্রস্তাব দিন'),Icons.add_circle_outline,const SwapCreatePage()),
      a('listings',('My swap listings','আমার বিনিময়ের পোস্ট'),('Manage your own items','নিজের পণ্য পরিচালনা'),Icons.inventory_2_outlined,const SwapMarketplace(initialMine:true)),
      a('received',('Received offers','প্রাপ্ত অফার'),('Review and respond to offers','আসা অফার যাচাই ও উত্তর দিন'),Icons.inbox_outlined,const SwapPersonalOffers()),
      a('sent',('Sent offers','প্রেরিত অফার'),('Follow your proposed exchanges','নিজের বিনিময়ের প্রস্তাব দেখুন'),Icons.send_outlined,const SwapPersonalOffers(received:false)),
      a('active',('Active swaps','সক্রিয় বিনিময়'),('Manage accepted agreements and receipt confirmation','সম্মত বিনিময় ও গ্রহণ নিশ্চয়ন'),Icons.swap_horiz_rounded,const SwapPersonalOffers(statusGroup:'active')),
      a('history',('Swap history','বিনিময়ের ইতিহাস'),('Completed, rejected and cancelled exchanges','সম্পন্ন, প্রত্যাখ্যাত ও বাতিল বিনিময়'),Icons.history_rounded,const SwapPersonalOffers(statusGroup:'history')),
    ],const [('Choose two available items','দুটি উপলভ্য পণ্য নির্বাচন'),('Negotiate terms and optional cash','শর্ত ও প্রযোজ্য অতিরিক্ত টাকা নিয়ে আলোচনা'),('Accept and reserve both items','সম্মতি ও দুই পণ্য সংরক্ষণ'),('Exchange in person and both confirm receipt','সরাসরি বিনিময় ও দুজনের গ্রহণ নিশ্চয়ন')]);
    case 'smart': return WorkspaceDefinition(('Find what matters.','যা প্রয়োজন তা খুঁজুন।'),('Save your needs, search relevant items and view match alerts.','প্রয়োজন সংরক্ষণ, প্রাসঙ্গিক পণ্য খোঁজা ও মিলের বার্তা দেখুন।'),[
      a('matches',('Matches & alerts','মিল ও বার্তা'),('Scan and open relevant listings','মিল খুঁজে প্রাসঙ্গিক পোস্ট খুলুন'),Icons.auto_awesome_outlined,const SmartDiscoveryScreen(initialMatches:true,lockMode:true)),
      a('create',('Save a need','প্রয়োজন সংরক্ষণ'),('Set keywords, budget and preference','মূল শব্দ, বাজেট ও পছন্দ নির্ধারণ'),Icons.add_circle_outline,const SmartNeedCreatePage()),
      a('needs',('Manage saved needs','সংরক্ষিত প্রয়োজন পরিচালনা'),('Manage needs and alert preferences','প্রয়োজন ও বার্তার পছন্দ পরিচালনা'),Icons.bookmark_border,const SmartDiscoveryScreen(lockMode:true,smartTitle:true)),
    ],const [('Save a need with budget','বাজেটসহ প্রয়োজন সংরক্ষণ'),('Find matches','মিল খুঁজুন'),('Open the relevant listing','প্রাসঙ্গিক পোস্ট খুলুন')]);
    case 'wish': return WorkspaceDefinition(('Save now. Decide later.','এখন সংরক্ষণ। পরে সিদ্ধান্ত।'),('Keep favourite items and track saved needs or price changes.','পছন্দের পণ্য, সংরক্ষিত প্রয়োজন ও দামের পরিবর্তন দেখুন।'),[
      a('favorites',('Saved products','সংরক্ষিত পণ্য'),('Your existing favourites','আপনার পছন্দের পণ্য'),Icons.favorite_border,const FavoritesScreen()),
      a('needs',('Saved needs','সংরক্ষিত প্রয়োজন'),('Manage needs and price watches','প্রয়োজন ও দামের নজরদারি'),Icons.bookmark_border,const SmartDiscoveryScreen(lockMode:true)),
      a('create',('Save a need','প্রয়োজন সংরক্ষণ'),('Add an item to your needs','প্রয়োজনীয় পণ্য যোগ করুন'),Icons.add_circle_outline,const SmartNeedCreatePage()),
      a('prices',('Price drops & alerts','দাম কমার খবর'),('Check watched prices and alerts','সংরক্ষিত দাম ও বার্তা দেখুন'),Icons.trending_down,const SmartDiscoveryScreen(initialMatches:true,lockMode:true,priceOnly:true)),
    ],const [('Save a favourite or a need','পছন্দের পণ্য বা প্রয়োজন সংরক্ষণ'),('Check availability and prices','প্রাপ্যতা ও দাম যাচাই'),('Open the original listing when ready','প্রস্তুত হলে পণ্যের পোস্ট খুলুন')]);
    case 'sos': return WorkspaceDefinition(('A campus that cares.','সহযোগিতার ক্যাম্পাস।'),('Ask for everyday campus help or offer assistance. Not an emergency service.','দৈনন্দিন ক্যাম্পাস প্রয়োজনে সাহায্য চান বা করুন। এটি জরুরি সেবা নয়।'),[
      a('create',('Ask for help','সাহায্য চাই'),('Describe your need and meeting point','প্রয়োজন ও সাক্ষাতের স্থান লিখুন'),Icons.add_circle_outline,const SosCreatePage()),
      a('browse',('Offer help','সাহায্য করুন'),('Find current campus requests','চলমান ক্যাম্পাস আবেদন দেখুন'),Icons.volunteer_activism_outlined,const CampusSosScreen()),
      a('requests',('My requests','আমার অনুরোধ'),('Choose a helper and resolve requests','সহায়তাকারী নির্বাচন ও অনুরোধ সমাধান'),Icons.assignment_outlined,const CampusSosScreen(initialMine:true)),
      a('activity',('My help offers & history','আমার সাহায্যের প্রস্তাব ও ইতিহাস'),('Find your personal requests and offers','নিজের অনুরোধ ও প্রস্তাব খুঁজুন'),Icons.history_rounded,const WorkspacePersonalActivity(kind:'sos')),
    ],const [('Describe your everyday campus need','দৈনন্দিন ক্যাম্পাস প্রয়োজন লিখুন'),('Offer help or choose a helper','সাহায্যের প্রস্তাব বা সহায়তাকারী নির্বাচন'),('Meet safely and receive help','নিরাপদে দেখা ও সাহায্য গ্রহণ'),('Resolve the request','অনুরোধ সমাধান করুন')]);
    default: throw ArgumentError.value(id,'id','Unknown workspace');
  }
}

class CampusSpacePage extends StatefulWidget {
  const CampusSpacePage({super.key, required this.space, this.onBack, this.initialActionId});
  final String? initialActionId;
  final CampusSpace space;
  final VoidCallback? onBack;
  @override
  State<CampusSpacePage> createState() => _CampusSpacePageState();
}

class _CampusSpacePageState extends State<CampusSpacePage> {
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _rememberWorkspace(widget.space.id);
    final id = widget.initialActionId;
    if (id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        for (final action in workspaceDefinition(widget.space.id).actions) {
          if (action.id == id) { unawaited(_open(action)); break; }
        }
      });
    }
  }

  Future<void> _open(WorkspaceDestination action) async {
    if (_opening) return;
    final memory = _navigationMemory(context);
    setState(() {
      _opening = true;
      memory.recentActions[widget.space.id] = action.id;
      _rememberWorkspace(widget.space.id, action: action.id);
    });
    try {
      await openCampusPage(context, action.page);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _quickActions(WorkspaceDefinition definition) async {
    if (_opening) return;
    setState(() => _opening = true);
    final space = widget.space;
    final recent = _navigationMemory(context).recentActions[space.id];
    String? selected;
    try {
      selected = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        sheetAnimationStyle: workspaceReducedMotion(context) ? AnimationStyle.noAnimation : null,
        builder: (_) => _WorkspaceQuickPanel(space: space, definition: definition, recent: recent),
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
    if (!mounted || selected == null || widget.space.id != space.id) return;
    for (final action in definition.actions) {
      if (action.id == selected) {
        await _open(action);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final space = widget.space;
    final definition = workspaceDefinition(space.id);
    final primary = definition.actions.first;
    final recentId = _navigationMemory(context).recentActions[space.id];
    WorkspaceDestination? recent;
    for (final action in definition.actions) {
      if (action.id == recentId) recent = action;
    }
    final last = recent;
    return Scaffold(
      appBar: AppBar(toolbarHeight: MediaQuery.textScalerOf(context).scale(16)>20?80:56,leading: widget.onBack == null ? null : BackButton(onPressed:widget.onBack), title: Text(space.title(context),maxLines:2,softWrap:true), actions: const [AppPreferenceActions()]),
      body: ListView(key: PageStorageKey('workspace-${space.id}-scroll'), padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children:[
        WorkspaceEntrance(child: WorkspaceHero(key: ValueKey('workspace-${space.id}-hero'), title:workspaceWords(context,definition.headline),subtitle:workspaceWords(context,definition.subtitle),icon:space.icon,action:workspaceWords(context,primary.title),onAction:()=>_open(primary))),
        const SizedBox(height:20),
        Row(children: [
          Expanded(child: Text(campusText(context,'Your workspace','আপনার কর্মক্ষেত্র'),style:Theme.of(context).textTheme.titleLarge)),
          const SizedBox(width: 8),
          Icon(Icons.dashboard_customize_outlined, color: Theme.of(context).colorScheme.primary, size: 22),
        ]),
        const SizedBox(height:10),
        WorkspaceActionGrid(key: ValueKey('workspace-${space.id}-grid'), cards: [
          for (final action in definition.actions) WorkspaceActionCard(
            key: ValueKey('workspace-${space.id}-${action.id}'),
            title: workspaceWords(context, action.title),
            subtitle: workspaceWords(context, action.subtitle),
            icon: action.icon, boxed: true, onTap: () => _open(action),
          ),
        ]),
        const SizedBox(height:6),
        WorkspaceGuide(key:ValueKey('workspace-${space.id}-guide'),steps:definition.guide),
      ]),
      // Reserved layout space: unlike a Stack overlay this never covers a
      // card, form field, or the guide on a small display.
      bottomNavigationBar: WorkspaceActionDock(
        onQuickActions: _opening ? null : () => _quickActions(definition),
        onResume: last == null || _opening ? null : () => _open(last),
        resumeLabel: last == null ? null : campusText(context,
          'Reopen ${last.title.$1}', '${last.title.$2} আবার খুলুন'),
      ),
    );
  }
}

class _WorkspaceQuickPanel extends StatelessWidget {
  const _WorkspaceQuickPanel({required this.space, required this.definition, required this.recent});
  final CampusSpace space;
  final WorkspaceDefinition definition;
  final String? recent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme;
    final ordered = [
      for (final action in definition.actions) if (action.id == recent) action,
      for (final action in definition.actions) if (action.id != recent) action,
    ];
    return FractionallySizedBox(heightFactor: .88, child: Material(
      key: const ValueKey('workspace-quick-surface'),
      color: scheme.surface, surfaceTintColor: Colors.transparent,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(top: false, child: Column(
      children: [
        const SizedBox(height: 10),
        Container(width: 36, height: 4, decoration: BoxDecoration(color: scheme.outlineVariant, borderRadius: BorderRadius.circular(4))),
        Padding(padding: const EdgeInsets.fromLTRB(18, 8, 8, 8), child: Row(children: [
          Icon(space.icon, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(space.title(context), style: theme.textTheme.titleLarge?.copyWith(color: scheme.onSurface))),
          IconButton(key: const ValueKey('workspace-close-quick'), tooltip: campusText(context, 'Close', 'বন্ধ করুন'), onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
        ])),
        Expanded(child: ListView(key: ValueKey('workspace-${space.id}-quick-scroll'), padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), children: [
          Text(campusText(context, 'Choose an action', 'কাজ বেছে নিন'), style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurface)),
          const SizedBox(height: 12),
          for (final action in ordered) ...[
            if (action.id == recent) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(campusText(context, 'Last opened', 'শেষ খোলা কাজ'), style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary))),
            Padding(padding: const EdgeInsets.only(bottom: 10), child: WorkspaceActionCard(
              key: ValueKey('workspace-quick-${space.id}-${action.id}'),
              title: workspaceWords(context, action.title), subtitle: workspaceWords(context, action.subtitle),
              icon: action.icon, onTap: () => Navigator.of(context).pop(action.id),
            )),
          ],
        ])),
      ],
    ))));
  }
}
