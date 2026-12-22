// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/widgets/catalogue_pages.dart';
import '../../core/widgets/item_photo.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../core/localization/ui_translations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

import 'item_details_screen.dart';

class SearchScreen extends StatefulWidget {
  final String initialQuery;

  const SearchScreen({
    super.key,
    this.initialQuery = '',
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _muted => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);

  late final TextEditingController _searchController;
  late final AnimationController _animationController;

  String _selectedCategory = 'All';
  String _selectedCondition = 'All';
  String _selectedSort = 'Newest';

  bool _negotiableOnly = false;

  double _minimumPrice = 0;
  double _maximumPrice = 100000;

  String _locationFilter = '';

  final List<String> _categories = const [
    'All',
    'Plastic',
    'Paper',
    'Metal',
    'Glass',
    'E-Waste',
    'Textile',
    'Organic',
    'Industrial',
  ];

  final List<String> _conditions = const [
    'All',
    'Clean',
    'Good',
    'Used',
    'Mixed',
    'Fresh',
  ];

  final List<String> _sortOptions = const [
    'Newest',
    'Price: Low to High',
    'Price: High to Low',
  ];

  @override
  void initState() {
    super.initState();

    _searchController = TextEditingController(
      text: widget.initialQuery,
    );

    _searchController.addListener(_refreshSearch);

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
  }

  @override
  void dispose() {
    _searchController.removeListener(_refreshSearch);
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _refreshSearch() {
    if (mounted) {
      setState(() {});
    }
  }

  List<_SearchListing> _prepareListings(
    List<CatalogueDocument> documents,
  ) {
    final String query =
        _searchController.text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

    List<_SearchListing> results = documents
        .map(
          (document) => _SearchListing.fromDocument(document),
        )
        .where((listing) {
      if (listing.status.toLowerCase() != 'active' && listing.status.toLowerCase() != 'sold_out') {
        return false;
      }

      final bool matchesQuery =
          query.isEmpty ||
          listing.title.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').contains(query) ||
          listing.category.toLowerCase().contains(query) ||
          listing.seller.toLowerCase().contains(query) ||
          listing.location.toLowerCase().contains(query) ||
          listing.condition.toLowerCase().contains(query);

      final bool matchesCategory =
          _selectedCategory == 'All' ||
          listing.category.toLowerCase() ==
              _selectedCategory.toLowerCase();

      final bool matchesCondition =
          _selectedCondition == 'All' ||
          listing.condition.toLowerCase() ==
              _selectedCondition.toLowerCase();

      final bool matchesNegotiable =
          !_negotiableOnly || listing.negotiable;

      final bool matchesPrice =
          listing.price >= _minimumPrice &&
          (_maximumPrice == 100000 || listing.price <= _maximumPrice);

      final String location =
          _locationFilter.trim().toLowerCase();

      final bool matchesLocation =
          location.isEmpty ||
          listing.location.toLowerCase().contains(location);

      return matchesQuery &&
          matchesCategory &&
          matchesCondition &&
          matchesNegotiable &&
          matchesPrice &&
          matchesLocation;
    }).toList();

    switch (_selectedSort) {
      case 'Price: Low to High':
        results.sort(
          (a, b) => a.price.compareTo(b.price),
        );
        break;

      case 'Price: High to Low':
        results.sort(
          (a, b) => b.price.compareTo(a.price),
        );
        break;

      default:
        results.sort(
          (a, b) => b.createdAt.compareTo(a.createdAt),
        );
    }

    return results;
  }

  int get _activeFilterCount {
    int count = 0;

    if (_selectedCategory != 'All') count++;
    if (_selectedCondition != 'All') count++;
    if (_negotiableOnly) count++;

    if (_minimumPrice > 0 ||
        _maximumPrice < 100000) {
      count++;
    }

    if (_locationFilter.trim().isNotEmpty) {
      count++;
    }

    return count;
  }

  Route<T> _smoothRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 430),
      reverseTransitionDuration:
          const Duration(milliseconds: 340),
      pageBuilder: (_, animation, secondaryAnimation) => page,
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

        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.08, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  void _openListing(_SearchListing listing) {
    Navigator.push(
      context,
      _smoothRoute(
        ItemDetailsScreen(
          listingId: listing.id,
          title: listing.title,
          category: listing.category,
          quantity:
              '${_formatNumber(listing.availableQuantity)} ${listing.unit}',
          price: listing.price.round(),
          location: listing.location,
          seller: listing.seller,
          condition: listing.condition,
          negotiable: listing.negotiable,
        ),
      ),
    );
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }

    return value.toStringAsFixed(2).replaceFirst(
          RegExp(r'\.?0+$'),
          '',
        );
  }

  void _resetFilters() {
    setState(() {
      _selectedCategory = 'All';
      _selectedCondition = 'All';
      _selectedSort = 'Newest';
      _negotiableOnly = false;
      _minimumPrice = 0;
      _maximumPrice = 100000;
      _locationFilter = '';
    });
  }

  Widget _reveal(
    Widget child, {
    required double begin,
    required double end,
    double offset = 18,
  }) {
    final Animation<double> animation = CurvedAnimation(
      parent: _animationController,
      curve: Interval(
        begin,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(
              0,
              offset * (1 - animation.value),
            ),
            child: child,
          );
        },
      ),
    );
  }

  void _showFilters() {
    String tempCategory = _selectedCategory;
    String tempCondition = _selectedCondition;
    bool tempNegotiable = _negotiableOnly;
    double tempMin = _minimumPrice;
    double tempMax = _maximumPrice;

    final TextEditingController locationController =
        TextEditingController(
      text: _locationFilter,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor:
          _deepOlive.withValues(alpha: 0.25),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight:
                    MediaQuery.of(context).size.height * 0.90,
              ),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    22,
                    11,
                    22,
                    25 +
                        MediaQuery.of(context)
                            .viewInsets
                            .bottom,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 43,
                          height: 4,
                          decoration: BoxDecoration(
                            color: _border,
                            borderRadius:
                                BorderRadius.circular(20),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: _softOlive,
                              borderRadius:
                                  BorderRadius.circular(15),
                            ),
                            child: Icon(
                              Icons.tune_rounded,
                              color: _olive,
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 12),
                           Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'REFINE DISCOVERY',
                                  style: TextStyle(
                                    fontSize: 8,
                                    letterSpacing: 1.5,
                                    fontWeight:
                                        FontWeight.w700,
                                    color: _olive,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Filter materials',
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight:
                                        FontWeight.w800,
                                    color: _deepOlive,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setSheetState(() {
                                tempCategory = 'All';
                                tempCondition = 'All';
                                tempNegotiable = false;
                                tempMin = 0;
                                tempMax = 100000;
                                locationController.clear();
                              });
                            },
                            child: Text(
                              'Reset',
                              style: TextStyle(
                                color: _olive,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 27),
                      _filterHeading(
                        'Category',
                        'Choose a material type',
                      ),
                      const SizedBox(height: 11),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _categories.map((category) {
                          final bool selected =
                              tempCategory == category;

                          return ChoiceChip(
                            label: Text(category),
                            selected: selected,
                            showCheckmark: false,
                            selectedColor: _softOlive,
                            backgroundColor: _background,
                            side: BorderSide(
                              color: selected
                                  ? _olive
                                  : _border,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(30),
                            ),
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected
                                  ? _deepOlive
                                  : _muted,
                            ),
                            onSelected: (_) {
                              setSheetState(() {
                                tempCategory = category;
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 25),
                      _filterHeading(
                        'Condition',
                        'Select material condition',
                      ),
                      const SizedBox(height: 11),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            _conditions.map((condition) {
                          final bool selected =
                              tempCondition == condition;

                          return ChoiceChip(
                            label: Text(condition),
                            selected: selected,
                            showCheckmark: false,
                            selectedColor: _softOlive,
                            backgroundColor: _background,
                            side: BorderSide(
                              color: selected
                                  ? _olive
                                  : _border,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(30),
                            ),
                            labelStyle: TextStyle(
                              fontSize: 11,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected
                                  ? _deepOlive
                                  : _muted,
                            ),
                            onSelected: (_) {
                              setSheetState(() {
                                tempCondition = condition;
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 26),
                      Row(
                        children: [
                           Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Price range',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight:
                                        FontWeight.w800,
                                    color: _deepOlive,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Set your preferred budget',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: _muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _sand,
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                            child: Text(
                              '৳${tempMin.round()} – ৳${tempMax.round()}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: _deepOlive,
                              ),
                            ),
                          ),
                        ],
                      ),
                      RangeSlider(
                        values: RangeValues(
                          tempMin,
                          tempMax,
                        ),
                        min: 0,
                        max: 100000,
                        divisions: 100,
                        activeColor: _olive,
                        inactiveColor: _softOlive,
                        labels: RangeLabels(
                          '৳${tempMin.round()}',
                          '৳${tempMax.round()}',
                        ),
                        onChanged: (values) {
                          setSheetState(() {
                            tempMin = values.start;
                            tempMax = values.end;
                          });
                        },
                      ),
                      const SizedBox(height: 18),
                      _filterHeading(
                        'Location',
                        'Narrow results by area',
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: locationController,
                        style: TextStyle(
                          color: _deepOlive,
                          fontSize: 12,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              UiTranslations.translate('e.g. Dhaka, Mirpur, Uttara'),
                          hintStyle: TextStyle(
                            fontSize: 11,
                            color: _muted,
                          ),
                          prefixIcon: Icon(
                            Icons.location_on_outlined,
                            color: _olive,
                          ),
                          filled: true,
                          fillColor: _background,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(17),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(17),
                            borderSide: BorderSide(
                              color: _border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(17),
                            borderSide: BorderSide(
                              color: _olive,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        decoration: BoxDecoration(
                          color: _background,
                          borderRadius:
                              BorderRadius.circular(19),
                          border: Border.all(
                            color: _border,
                          ),
                        ),
                        child: SwitchListTile(
                          value: tempNegotiable,
                          activeThumbColor: _olive,
                          activeTrackColor: _softOlive,
                          onChanged: (value) {
                            setSheetState(() {
                              tempNegotiable = value;
                            });
                          },
                          secondary: Container(
                            width: 39,
                            height: 39,
                            decoration: BoxDecoration(
                              color: _paleOlive,
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.handshake_outlined,
                              size: 19,
                              color: _olive,
                            ),
                          ),
                          title: Text(
                            'Negotiable only',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _deepOlive,
                            ),
                          ),
                          subtitle: Text(
                            'Only show flexible-price listings.',
                            style: TextStyle(
                              fontSize: 10,
                              color: _muted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              _selectedCategory =
                                  tempCategory;
                              _selectedCondition =
                                  tempCondition;
                              _negotiableOnly =
                                  tempNegotiable;
                              _minimumPrice = tempMin;
                              _maximumPrice = tempMax;
                              _locationFilter =
                                  locationController.text
                                      .trim();
                            });

                            Navigator.pop(sheetContext);
                          },
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                          label: const Text(
                            'Show Results',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: _olive,
                            foregroundColor: _surface,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(17),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(locationController.dispose);
  }

  Widget _filterHeading(
    String title,
    String subtitle,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: _deepOlive,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 10,
            color: _muted,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            _reveal(
              _buildTopBar(),
              begin: 0,
              end: 0.30,
              offset: 8,
            ),
            _reveal(
              _buildHero(),
              begin: 0.08,
              end: 0.40,
            ),
            _reveal(
              _buildSearchArea(),
              begin: 0.16,
              end: 0.48,
            ),
            _reveal(
              _buildQuickFilters(),
              begin: 0.24,
              end: 0.57,
            ),
            Expanded(
              child: _reveal(
                _buildResults(),
                begin: 0.32,
                end: 0.70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        14,
        12,
        20,
        7,
      ),
      child: Row(
        children: [
          Material(
            color: _surface,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: () => Navigator.pop(context),
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 45,
                height: 45,
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 21,
                  color: _deepOlive,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
           Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'MARKETPLACE',
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Discover materials',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _softOlive,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.travel_explore_rounded,
              size: 20,
              color: _olive,
            ),
          ),
        ],
      ),
    );
  }

  Color get _heroPanel => AppAppearance.heroSurface(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroInk => AppAppearance.heroInk(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroMuted => AppAppearance.heroMuted(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroAccent => AppAppearance.heroAccent(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroShadow => AppAppearance.heroShadow(dark: Theme.of(context).brightness == Brightness.dark);

  Widget _buildHero() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20,
        10,
        20,
        17,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _heroPanel,
          borderRadius: BorderRadius.circular(27),
          boxShadow: [
            BoxShadow(
              color: _heroShadow,
              blurRadius: 24,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              bottom: -32,
              child: Icon(
                Icons.recycling_rounded,
                size: 125,
                color:
                    _heroInk.withValues(alpha: 0.045),
              ),
            ),
             Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FIND VALUE',
                        style: TextStyle(
                          fontSize: 8,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                          color: _heroMuted,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'One search.\nA second life.',
                        style: TextStyle(
                          fontSize: 24,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                          color: _heroInk,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Discover reusable materials from sellers across the marketplace.',
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.45,
                          color: _heroMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 14),
                Icon(
                  Icons.eco_outlined,
                  size: 55,
                  color: _heroAccent,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchArea() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _deepOlive.withValues(
                      alpha: 0.045,
                    ),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                style: TextStyle(
                  fontSize: 12,
                  color: _deepOlive,
                ),
                decoration: InputDecoration(
                  hintText:
                      UiTranslations.translate('Search waste, seller, location...'),
                  hintStyle: TextStyle(
                    fontSize: 11,
                    color: _muted,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: _olive,
                    size: 21,
                  ),
                  suffixIcon:
                      _searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                              },
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: _muted,
                              ),
                            )
                          : null,
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(
                    vertical: 17,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Material(
            color: _olive,
            borderRadius: BorderRadius.circular(17),
            child: InkWell(
              onTap: _showFilters,
              borderRadius: BorderRadius.circular(17),
              child: SizedBox(
                width: 54,
                height: 54,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                     Icon(
                      Icons.tune_rounded,
                      color: _surface,
                    ),
                    if (_activeFilterCount > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _sand,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$_activeFilterCount',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              color: _deepOlive,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFilters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20,
        13,
        20,
        11,
      ),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 37,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics:
                    const BouncingScrollPhysics(),
                itemCount: _categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: 7),
                itemBuilder: (context, index) {
                  final String category =
                      _categories[index];

                  final bool selected =
                      category == _selectedCategory;

                  return ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: _olive,
                    backgroundColor: _surface,
                    side: BorderSide(
                      color: selected
                          ? _olive
                          : _border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(30),
                    ),
                    labelStyle: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? _surface
                          : _muted,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            initialValue: _selectedSort,
            color: _surface,
            surfaceTintColor: Colors.transparent,
            onSelected: (value) {
              setState(() {
                _selectedSort = value;
              });
            },
            itemBuilder: (context) {
              return _sortOptions.map((option) {
                return PopupMenuItem<String>(
                  value: option,
                  child: Text(
                    option,
                    style: TextStyle(
                      fontSize: 11,
                      color: _deepOlive,
                    ),
                  ),
                );
              }).toList();
            },
            child: Container(
              height: 37,
              padding: const EdgeInsets.symmetric(
                horizontal: 11,
              ),
              decoration: BoxDecoration(
                color: _sand,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.swap_vert_rounded,
                    size: 17,
                    color: _deepOlive,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Sort',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: _deepOlive,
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

  Widget _buildResults() {
    return CataloguePages(
      query: FirebaseFirestore.instance.collection('listings'),
      scope: 'all-listings',
      allowBatchScan: true,
      loading: _buildLoadingState,
      builder: (context, documents) {
        final listings = _prepareListings(documents);

        if (listings.isEmpty) {
          return _buildEmptyState();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                20,
                2,
                20,
                10,
              ),
              child: Row(
                children: [
                  Text(
                    '${listings.length} material${listings.length == 1 ? '' : 's'} found',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _deepOlive,
                    ),
                  ),
                  const Spacer(),
                  if (_activeFilterCount > 0)
                    GestureDetector(
                      onTap: _resetFilters,
                      child: Text(
                        'Clear filters',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _olive,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                physics:
                    const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  20,
                  0,
                  20,
                  35,
                ),
                itemCount: listings.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  return _animatedListingCard(
                    listings[index],
                    index,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _animatedListingCard(
    _SearchListing listing,
    int index,
  ) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(listing.id),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(
        milliseconds:
            330 + (index.clamp(0, 5) * 70),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(
              0,
              16 * (1 - value),
            ),
            child: child,
          ),
        );
      },
      child: _listingCard(listing),
    );
  }

  Widget _listingCard(_SearchListing listing) {
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: () => _openListing(listing),
        borderRadius: BorderRadius.circular(23),
        splashColor:
            _softOlive.withValues(alpha: 0.40),
        child: Container(
          height: 148,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: _border,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    _deepOlive.withValues(alpha: 0.045),
                blurRadius: 17,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              _buildListingImage(listing),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            listing.category.toUpperCase(),
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 8,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w700,
                              color: _olive,
                            ),
                          ),
                        ),
                        if (listing.negotiable)
                          Container(
                            padding:
                                const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _sand,
                              borderRadius:
                                  BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Flexible',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight:
                                    FontWeight.w700,
                                color: _deepOlive,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text.raw(
                      listing.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: _deepOlive,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                         Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: _muted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text.raw(
                            listing.location,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.5,
                              color: _muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _paleOlive,
                                  borderRadius:
                                      BorderRadius.circular(8),
                                ),
                                child: Text(
                                  listing.condition,
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight:
                                        FontWeight.w600,
                                    color: _olive,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${_formatNumber(listing.availableQuantity)} ${listing.unit}',
                                  maxLines: 1,
                                  overflow:
                                      TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: _muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '৳${_formatNumber(listing.price)} / ${listing.unit}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _olive,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListingImage(
    _SearchListing listing,
  ) {
    if (listing.imageUrls.isEmpty ||
        !ItemPhoto.isPublicUrl(listing.imageUrls.first)) {
      return _imageFallback(listing.category);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: 108,
        height: 128,
        child: Image.network(
          listing.imageUrls.first,
          cacheWidth: kIsWeb ? null : ItemPhoto.decodeWidth(108, MediaQuery.devicePixelRatioOf(context)),
          fit: BoxFit.cover,
          loadingBuilder: (
            context,
            child,
            progress,
          ) {
            if (progress == null) return child;

            return _imageFallback(
              listing.category,
            );
          },
          errorBuilder: (
            context,
            error,
            stackTrace,
          ) {
            return _imageFallback(
              listing.category,
            );
          },
        ),
      ),
    );
  }

  Widget _imageFallback(String category) {
    return Container(
      width: 108,
      height: 128,
      decoration: BoxDecoration(
        color: _categoryColor(category),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: -15,
            bottom: -13,
            child: Icon(
              Icons.eco_outlined,
              size: 72,
              color:
                  _olive.withValues(alpha: 0.07),
            ),
          ),
          Container(
            width: 51,
            height: 51,
            decoration: BoxDecoration(
              color:
                  _surface.withValues(alpha: 0.78),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _categoryIcon(category),
              size: 24,
              color: _olive,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        20,
        10,
        20,
        30,
      ),
      itemCount: 4,
      separatorBuilder: (_, _) =>
          const SizedBox(height: 12),
      itemBuilder: (_, _) {
        return Container(
          height: 145,
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: _border,
            ),
          ),
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _olive,
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 105,
              height: 105,
              decoration: BoxDecoration(
                color: _softOlive,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_rounded,
                size: 44,
                color: _olive,
              ),
            ),
            const SizedBox(height: 20),
             Text(
              Localizations.localeOf(context).languageCode == 'bn' ? 'এখনো কোনো মিল নেই' : 'No matches yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _deepOlive,
              ),
            ),
            const SizedBox(height: 7),
             Text(
              Localizations.localeOf(context).languageCode == 'bn' ? 'আরও দেখুন অথবা অনুসন্ধান পরিবর্তন করুন।' : 'Load more or adjust your filters.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: _muted,
              ),
            ),
            if (_activeFilterCount > 0) ...[
              const SizedBox(height: 17),
              OutlinedButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(
                  Icons.restart_alt_rounded,
                  size: 17,
                ),
                label: const Text(
                  'Clear Filters',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _olive,
                  side: BorderSide(
                    color: _olive,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'plastic':
        return Icons.local_drink_outlined;
      case 'paper':
        return Icons.description_outlined;
      case 'metal':
        return Icons.settings_outlined;
      case 'glass':
        return Icons.wine_bar_outlined;
      case 'e-waste':
        return Icons.devices_outlined;
      case 'textile':
        return Icons.checkroom_outlined;
      case 'organic':
        return Icons.eco_outlined;
      case 'industrial':
        return Icons.factory_outlined;
      default:
        return Icons.recycling_rounded;
    }
  }

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'plastic':
        return AppAppearance.color(0xFFD9D7C4);
      case 'paper':
        return AppAppearance.color(0xFFE8D9BE);
      case 'metal':
        return AppAppearance.color(0xFFDDD9CF);
      case 'glass':
        return AppAppearance.color(0xFFD8DED3);
      case 'e-waste':
        return AppAppearance.color(0xFFDDD6D1);
      case 'textile':
        return AppAppearance.color(0xFFE5D4BC);
      case 'organic':
        return AppAppearance.color(0xFFDCE0C9);
      case 'industrial':
        return AppAppearance.color(0xFFE0D9CC);
      default:
        return _softOlive;
    }
  }
}

class _SearchListing {
  final String id;
  final String sellerId;
  final String title;
  final String category;
  final double quantity;
  final double availableQuantity;
  final String unit;
  final double price;
  final String location;
  final String seller;
  final String condition;
  final bool negotiable;
  final String status;
  final List<String> imageUrls;
  final DateTime createdAt;

  const _SearchListing({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.category,
    required this.quantity,
    required this.availableQuantity,
    required this.unit,
    required this.price,
    required this.location,
    required this.seller,
    required this.condition,
    required this.negotiable,
    required this.status,
    required this.imageUrls,
    required this.createdAt,
  });

  factory _SearchListing.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data =
        document.data();

    DateTime createdAt =
        DateTime.fromMillisecondsSinceEpoch(0);

    final dynamic timestamp = data['createdAt'];

    if (timestamp is Timestamp) {
      createdAt = timestamp.toDate();
    }

    return _SearchListing(
      id: document.id,
      sellerId:
          data['sellerId']?.toString() ?? '',
      title:
          data['title']?.toString() ??
              'Untitled Material',
      category:
          data['category']?.toString() ?? 'Other',
      quantity: _toDouble(data['quantity']),
      availableQuantity: _toDouble(data['availableQuantity'] ?? data['quantity']),
      unit: data['unit']?.toString() ?? 'unit',
      price: (data['priceType'] == 'unit' ? _toDouble(data['price']) : (_toDouble(data['price']) / (_toDouble(data['initialQuantity'] ?? data['quantity']) > 0 ? _toDouble(data['initialQuantity'] ?? data['quantity']) : 1))),
      location:
          data['location']?.toString() ??
              'Location unavailable',
      seller:
          data['sellerName']?.toString() ??
              'Marketplace Seller',
      condition:
          data['condition']?.toString() ?? 'Used',
      negotiable:
          data['negotiable'] == true,
      status:
          data['status']?.toString() ?? 'active',
      imageUrls:
          _toStringList(data['imageUrls']),
      createdAt: createdAt,
    );
  }

  static List<String> _toStringList(
    dynamic value,
  ) {
    if (value is! List) {
      return const [];
    }

    return value
        .map(
          (item) =>
              item?.toString().trim() ?? '',
        )
        .where(
          (item) => item.isNotEmpty,
        )
        .toList();
  }

  static double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value?.toString() ?? '',
        ) ??
        0;
  }
}