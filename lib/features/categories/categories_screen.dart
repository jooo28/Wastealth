// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/localization/ui_translations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

import '../marketplace/category_listings_screen.dart';
import '../../core/widgets/catalogue_pages.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen>
    with TickerProviderStateMixin {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _text => AppAppearance.color(0xFF34372E);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);

  bool get _isBangla => Localizations.localeOf(context).languageCode == 'bn';

  String _localize(String english, String bangla) =>
      _isBangla ? bangla : english;

  String _localizedNumber(int number) {
    if (!_isBangla) return number.toString();
    const digits = '০১২৩৪৫৬৭৮৯';
    return number.toString().replaceAllMapped(
      RegExp(r'[0-9]'),
      (match) => digits[int.parse(match.group(0)!)],
    );
  }

  String _categoryDescription(String english) {
    const translations = <String, String>{
      'Bottles, containers & packaging': 'বোতল, পাত্র ও প্যাকেজিং',
      'Paper, books & cardboard': 'কাগজ, বই ও কার্ডবোর্ড',
      'Iron, steel & aluminium': 'লোহা, ইস্পাত ও অ্যালুমিনিয়াম',
      'Bottles, jars & glass items': 'বোতল, জার ও কাচের সামগ্রী',
      'Devices, cables & electronics': 'ডিভাইস, তার ও ইলেকট্রনিক সামগ্রী',
      'Fabric, clothes & scraps': 'কাপড়, পোশাক ও কাপড়ের টুকরা',
      'Food & agricultural waste': 'খাদ্য ও কৃষিজ বর্জ্য',
      'Reusable industrial materials': 'পুনর্ব্যবহারযোগ্য শিল্প উপকরণ',
    };
    return _isBangla ? (translations[english] ?? english) : english;
  }

  final TextEditingController searchController = TextEditingController();
  final ScrollController _categoriesScrollController = ScrollController();

  late final AnimationController _entranceController;
  late final AnimationController _floatController;

  List<_WasteCategory> get categories => [
    _WasteCategory(
      name: 'Plastic',
      description: 'Bottles, containers & packaging',
      icon: Icons.local_drink_outlined,
      backgroundColor: AppAppearance.color(0xFFE2DDCB),
      iconColor: AppAppearance.color(0xFF596047),
      accentIcon: Icons.water_drop_outlined,
    ),
    _WasteCategory(
      name: 'Paper',
      description: 'Paper, books & cardboard',
      icon: Icons.description_outlined,
      backgroundColor: AppAppearance.color(0xFFE8D8C1),
      iconColor: AppAppearance.color(0xFF806B47),
      accentIcon: Icons.auto_stories_outlined,
    ),
    _WasteCategory(
      name: 'Metal',
      description: 'Iron, steel & aluminium',
      icon: Icons.settings_outlined,
      backgroundColor: AppAppearance.color(0xFFD9D7CF),
      iconColor: AppAppearance.color(0xFF5F625B),
      accentIcon: Icons.build_outlined,
    ),
    _WasteCategory(
      name: 'Glass',
      description: 'Bottles, jars & glass items',
      icon: Icons.wine_bar_outlined,
      backgroundColor: AppAppearance.color(0xFFD8DDD3),
      iconColor: AppAppearance.color(0xFF59675D),
      accentIcon: Icons.local_drink_outlined,
    ),
    _WasteCategory(
      name: 'E-Waste',
      description: 'Devices, cables & electronics',
      icon: Icons.devices_outlined,
      backgroundColor: AppAppearance.color(0xFFE2D7CA),
      iconColor: AppAppearance.color(0xFF705E4F),
      accentIcon: Icons.memory_rounded,
    ),
    _WasteCategory(
      name: 'Textile',
      description: 'Fabric, clothes & scraps',
      icon: Icons.checkroom_outlined,
      backgroundColor: AppAppearance.color(0xFFDDD5CD),
      iconColor: AppAppearance.color(0xFF6B615A),
      accentIcon: Icons.content_cut_rounded,
    ),
    _WasteCategory(
      name: 'Organic',
      description: 'Food & agricultural waste',
      icon: Icons.eco_outlined,
      backgroundColor: AppAppearance.color(0xFFD8DCC7),
      iconColor: AppAppearance.color(0xFF536046),
      accentIcon: Icons.energy_savings_leaf_outlined,
    ),
    _WasteCategory(
      name: 'Industrial',
      description: 'Reusable industrial materials',
      icon: Icons.factory_outlined,
      backgroundColor: AppAppearance.color(0xFFE0D9CC),
      iconColor: AppAppearance.color(0xFF6A5D48),
      accentIcon: Icons.precision_manufacturing_outlined,
    ),
  ];

  List<_WasteCategory> filteredCategories = [];

  @override
  void initState() {
    super.initState();

    filteredCategories = categories;

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2700),
    );

    _entranceController.forward();
    _floatController.repeat(reverse: true);
  }

  @override
  void dispose() {
    searchController.dispose();
    _categoriesScrollController.dispose();
    _entranceController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  void _searchCategory(String value) {
    final String query = value.trim().toLowerCase();

    setState(() {
      if (query.isEmpty) {
        filteredCategories = categories;
      } else {
        filteredCategories = categories.where((category) {
          return category.name.toLowerCase().contains(query) ||
              category.description.toLowerCase().contains(query) ||
              _categoryDescription(category.description).toLowerCase().contains(query) ||
              UiTranslations.translate(category.name).toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  Route<T> _smoothRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 520),
      reverseTransitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (
        context,
        animation,
        secondaryAnimation,
      ) {
        return page;
      },
      transitionsBuilder: (
        context,
        animation,
        secondaryAnimation,
        child,
      ) {
        final Animation<double> curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        final Animation<Offset> slide = Tween<Offset>(
          begin: const Offset(0.08, 0),
          end: Offset.zero,
        ).animate(curved);

        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: slide,
            child: child,
          ),
        );
      },
    );
  }

  void _showAllCategories() {
    if (_categoriesScrollController.hasClients) {
      _categoriesScrollController.animateTo(
        235.0.clamp(0.0, _categoriesScrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _showAllActiveListings() {
    Navigator.push(
      context,
      _smoothRoute(const CategoryListingsScreen(categoryName: 'All')),
    );
  }

  void _openCategory(_WasteCategory category) {
    Navigator.push(
      context,
      _smoothRoute(
        CategoryListingsScreen(
          categoryName: category.name,
        ),
      ),
    );
  }

  Map<String, int> _calculateCategoryCounts(
    List<CatalogueDocument> documents,
  ) {
    final Map<String, int> counts = <String, int>{};

    for (final _WasteCategory category in categories) {
      counts[category.name.toLowerCase()] = 0;
    }

    for (final QueryDocumentSnapshot<Map<String, dynamic>> document
        in documents) {
      final Map<String, dynamic> data = document.data();

      final String category =
          (data['category'] ?? '').toString().trim().toLowerCase();

      final String status =
          (data['status'] ?? 'active').toString().trim().toLowerCase();

      final dynamic rawStock = data['availableQuantity'] ?? data['quantity'];
      final double stock = rawStock is num
          ? rawStock.toDouble()
          : double.tryParse(rawStock?.toString() ?? '') ?? 0;
      if (status != 'active' || stock <= 0) {
        continue;
      }

      if (counts.containsKey(category)) {
        counts[category] = (counts[category] ?? 0) + 1;
      }
    }

    return counts;
  }

  int _totalActiveListings(
    Map<String, int> categoryCounts,
  ) {
    return categoryCounts.values.fold<int>(
      0,
      (total, itemCount) => total + itemCount,
    );
  }

  Widget _reveal({
    required Widget child,
    required double begin,
    required double end,
    double offsetY = 22,
    double offsetX = 0,
  }) {
    final Animation<double> animation = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(
        begin,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        return Opacity(
          opacity: animation.value,
          child: Transform.translate(
            offset: Offset(
              offsetX * (1 - animation.value),
              offsetY * (1 - animation.value),
            ),
            child: child,
          ),
        );
      },
    );
  }

  Widget _floating({
    required Widget child,
    double distance = 3,
  }) {
    return AnimatedBuilder(
      animation: _floatController,
      child: child,
      builder: (context, child) {
        final double movement =
            (_floatController.value - 0.5) * distance * 2;

        return Transform.translate(
          offset: Offset(0, movement),
          child: child,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _reveal(
              begin: 0.00,
              end: 0.24,
              offsetY: -12,
              child: _buildHeader(),
            ),
            const SizedBox(height: 20),
            _reveal(
              begin: 0.12,
              end: 0.36,
              offsetY: 20,
              child: _buildSearchBar(),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: CataloguePages(
                scope: 'category-counts',
                query: FirebaseFirestore.instance.collection('listings'),
                loading: () => Center(child: CircularProgressIndicator(color: _olive, strokeWidth: 2.4)),
                builder: (context, documents) {
                  final categoryCounts = _calculateCategoryCounts(documents);

                  if (filteredCategories.isEmpty) {
                    return _buildEmptyState();
                  }

                  return CustomScrollView(
                    controller: _categoriesScrollController,
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _reveal(
                          begin: 0.22,
                          end: 0.48,
                          offsetY: 26,
                          child: _floating(
                            distance: 3,
                            child: _buildOverviewCard(categoryCounts),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 29),
                      ),
                      SliverToBoxAdapter(
                        child: _reveal(
                          begin: 0.34,
                          end: 0.58,
                          offsetX: -18,
                          offsetY: 0,
                          child: _buildSectionHeading(),
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 17),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          22,
                          0,
                          22,
                          135,
                        ),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.82,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final _WasteCategory category =
                                  filteredCategories[index];

                              final int itemCount = categoryCounts[
                                      category.name.toLowerCase()] ??
                                  0;

                              return _buildCategoryCard(
                                category,
                                itemCount,
                                index,
                              );
                            },
                            childCount: filteredCategories.length,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        22,
        19,
        22,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (Navigator.of(context).canPop()) const BackButton(),
           Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DISCOVER',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Explore materials',
                  style: TextStyle(
                    fontSize: 29,
                    height: 1.05,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.6,
                    color: _deepOlive,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Find reusable resources by category.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _floating(
            distance: 2.5,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: _paleOlive,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: _border,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x16000000),
                    blurRadius: 17,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                   Icon(
                    Icons.grid_view_rounded,
                    size: 25,
                    color: _deepOlive,
                  ),
                  Positioned(
                    right: 7,
                    top: 7,
                    child: Icon(
                      Icons.eco_rounded,
                      size: 14,
                      color: _olive.withValues(
                        alpha: 0.72,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(
            color: _border,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 18,
              offset: Offset(0, 7),
            ),
          ],
        ),
        child: TextField(
          controller: searchController,
          onChanged: _searchCategory,
          textInputAction: TextInputAction.search,
          style: TextStyle(
            color: _text,
          ),
          decoration: InputDecoration(
            hintText: UiTranslations.translate('Search material categories'),
            hintStyle: TextStyle(
              fontSize: 13,
              color: _mutedText,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: _olive,
            ),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      searchController.clear();
                      _searchCategory('');
                    },
                    icon: Icon(
                      Icons.close_rounded,
                      color: _mutedText,
                      size: 20,
                    ),
                  )
                : null,
            filled: true,
            fillColor: _surface,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 17,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(19),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(19),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(19),
              borderSide: BorderSide(
                color: _olive,
                width: 1.3,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color get _heroPanel => AppAppearance.heroSurface(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroInk => AppAppearance.heroInk(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroMuted => AppAppearance.heroMuted(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroAccent => AppAppearance.heroAccent(dark: Theme.of(context).brightness == Brightness.dark);

  Widget _buildOverviewCard(
    Map<String, int> categoryCounts,
  ) {
    final int activeListings = _totalActiveListings(
      categoryCounts,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
      ),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(
          minHeight: 142,
        ),
        decoration: BoxDecoration(
          color: _heroPanel,
          borderRadius: BorderRadius.circular(28),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26000000),
              blurRadius: 25,
              offset: Offset(0, 12),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -27,
              top: -43,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: _softOlive.withValues(
                    alpha: 0.10,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              right: 14,
              bottom: -27,
              child: Transform.rotate(
                angle: -0.18,
                child: Icon(
                  Icons.energy_savings_leaf_outlined,
                  size: 112,
                  color: _sand.withValues(
                    alpha: 0.10,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         Text(
                          'A place for every material',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: _heroInk,
                          ),
                        ),
                        const SizedBox(height: 7),
                         Text(
                          'Browse the marketplace and give useful resources another life.',
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.45,
                            color: _heroMuted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 7,
                          children: [
                            InkWell(
                              onTap: _showAllCategories,
                              borderRadius: BorderRadius.circular(30),
                              child: _buildStatPill(
                                _localizedNumber(categories.length),
                                _localize('categories', 'ক্যাটাগরি'),
                              ),
                            ),
                            InkWell(
                              onTap: _showAllActiveListings,
                              borderRadius: BorderRadius.circular(30),
                              child: _buildStatPill(
                                _localizedNumber(activeListings),
                                _localize('active items', 'সক্রিয় উপকরণ'),
                              ),
                            ),
                            Tooltip(message: _localize('Counts reflect loaded listings.', 'হিসাব দেখানো লিস্টিংয়ের জন্য।'), triggerMode: TooltipTriggerMode.tap, child: Icon(Icons.info_outline, size: 17, color: _heroMuted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 53,
                    height: 53,
                    decoration: BoxDecoration(
                      color: _heroAccent.withValues(alpha: .15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.recycling_rounded,
                      color: _heroAccent,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatPill(
    String value,
    String label,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.09,
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.white.withValues(
            alpha: 0.07,
          ),
        ),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$value ',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _heroInk,
              ),
            ),
            TextSpan(
              text: label,
              style: TextStyle(
                fontSize: 9.5,
                color: _heroMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeading() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
           Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Material categories',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: _deepOlive,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Choose what you want to explore',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: _paleOlive,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: _border,
              ),
            ),
            child: Text(
              _localize('${filteredCategories.length} shown',
                  '${_localizedNumber(filteredCategories.length)}টি দেখানো হচ্ছে'),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: _olive,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(
    _WasteCategory category,
    int itemCount,
    int index,
  ) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(
        '${category.name}-$itemCount',
      ),
      tween: Tween<double>(
        begin: 0,
        end: 1,
      ),
      duration: Duration(
        milliseconds: 450 + ((index % 8) * 70),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(
              index.isEven
                  ? -16 * (1 - value)
                  : 16 * (1 - value),
              18 * (1 - value),
            ),
            child: child,
          ),
        );
      },
      child: _FloatingCategoryCard(
        floatController: _floatController,
        index: index,
        child: Material(
          color: _surface,
          borderRadius: BorderRadius.circular(25),
          elevation: 0,
          child: InkWell(
            onTap: () {
              _openCategory(category);
            },
            borderRadius: BorderRadius.circular(25),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: _border,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x16000000),
                    blurRadius: 20,
                    offset: Offset(0, 9),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: category.backgroundColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Positioned(
                            right: -11,
                            bottom: -12,
                            child: Icon(
                              category.accentIcon,
                              size: 70,
                              color: category.iconColor.withValues(
                                alpha: 0.11,
                              ),
                            ),
                          ),
                          Positioned(
                            left: 11,
                            top: 11,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _surface.withValues(
                                  alpha: 0.72,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _localizedNumber(itemCount),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: category.iconColor,
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: _surface.withValues(
                                  alpha: 0.72,
                                ),
                                borderRadius: BorderRadius.circular(19),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0E000000),
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Icon(
                                category.icon,
                                size: 29,
                                color: category.iconColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    category.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _deepOlive,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    category.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.3,
                      height: 1.35,
                      color: _mutedText,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isBangla
                               ? '${_localizedNumber(itemCount)}টি উপকরণ'
                               : '$itemCount ${itemCount == 1 ? 'item' : 'items'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: category.iconColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Container(
                        width: 29,
                        height: 29,
                        decoration: BoxDecoration(
                          color: _deepOlive,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x22000000),
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 15,
                          color: AppAppearance.color(0xFFF5EEDF),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return _reveal(
      begin: 0.20,
      end: 0.55,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            30,
            30,
            30,
            120,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: _paleOlive,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.search_off_rounded,
                  size: 41,
                  color: _olive,
                ),
              ),
              const SizedBox(height: 20),
               Text(
                'No category found',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: _deepOlive,
                ),
              ),
              const SizedBox(height: 7),
               Text(
                'Try another category name or clear your search.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: _mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


}

class _FloatingCategoryCard extends StatelessWidget {
  final AnimationController floatController;
  final int index;
  final Widget child;

  const _FloatingCategoryCard({
    required this.floatController,
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return AnimatedBuilder(
      animation: floatController,
      child: child,
      builder: (context, child) {
        final double direction = index.isEven ? 1 : -1;

        final double movement =
            (floatController.value - 0.5) * 2.5 * direction;

        return Transform.translate(
          offset: Offset(0, movement),
          child: child,
        );
      },
    );
  }
}

class _WasteCategory {
  final String name;
  final String description;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final IconData accentIcon;

  const _WasteCategory({
    required this.name,
    required this.description,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    required this.accentIcon,
  });
}