// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/widgets/paged_query_panel.dart';
import '../../core/release/favorite_mutation.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

import '../marketplace/item_details_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen>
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
  static Color get _heart => AppAppearance.color(0xFFA8564F);
  static Color get _softHeart => AppAppearance.color(0xFFF1DDD5);

  final TextEditingController searchController =
      TextEditingController();

  late final AnimationController _animationController;

  String searchQuery = '';
  String selectedCategory = 'All';

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..forward();
  }

  @override
  void dispose() {
    searchController.dispose();
    _animationController.dispose();
    super.dispose();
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

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(
              color: _surface,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: _deepOlive,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }

  void _openListing(_FavoriteListing listing) {
    Navigator.push(
      context,
      _smoothRoute(
        ItemDetailsScreen(
          listingId: listing.listingId,
          title: listing.title,
          category: listing.category,
          quantity:
              '${_formatNumber(listing.quantity)} ${listing.unit}',
          price: listing.price.round(),
          location: listing.location,
          seller: listing.seller,
          condition: listing.condition,
          negotiable: listing.negotiable,
        ),
      ),
    );
  }

  Future<void> _removeFavorite(
    _FavoriteListing listing,
  ) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || listing.favoriteId != '${uid}_${listing.listingId}') return;
    try {
      await FavoriteMutation.apply(uid: uid, listingId: listing.listingId, desired: false, payload: const {}, shownCreatedAt: listing.createdAt);

      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) return;

      _showMessage(
        '${listing.title} removed from Favorites.',
      );
    } on FirebaseException catch (e) {
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) return;

      if (e.code == 'permission-denied') {
        _showMessage(
          'You do not have permission to remove this favorite.',
        );
      } else {
        _showMessage(
          (AppLanguage.isBangla ? 'Unable to remove favorite.' : (e.message ?? 'Unable to remove favorite.')),
        );
      }
    } catch (_) {
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) return;

      _showMessage(
        'Unable to remove favorite. Please try again.',
      );
    }
  }

  void _confirmRemove(_FavoriteListing listing) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor:
          _deepOlive.withValues(alpha: 0.25),
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            22,
            11,
            22,
            25,
          ),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(32),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 43,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius:
                        BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: _softHeart,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.heart_broken_rounded,
                    size: 31,
                    color: _heart,
                  ),
                ),
                const SizedBox(height: 17),
                Text(
                  (AppLanguage.isBangla ? 'পছন্দের তালিকা থেকে সরাবেন?' : 'Remove this favorite?'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '“${listing.title}” will be removed from your saved materials.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: _muted,
                  ),
                ),
                const SizedBox(height: 23),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 51,
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(
                              bottomSheetContext,
                            );
                          },
                          style:
                              OutlinedButton.styleFrom(
                            foregroundColor: _deepOlive,
                            side: BorderSide(
                              color: _border,
                            ),
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                16,
                              ),
                            ),
                          ),
                          child: Text(
                            (AppLanguage.isBangla ? 'সংরক্ষিত রাখুন' : 'Keep saved'),
                            style: TextStyle(
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 51,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(
                              bottomSheetContext,
                            );
                            _removeFavorite(listing);
                          },
                          style:
                              ElevatedButton.styleFrom(
                            backgroundColor: _heart,
                            foregroundColor:
                                AppAppearance.color(0xFFFFFFFF),
                            elevation: 0,
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                16,
                              ),
                            ),
                          ),
                          child: Text(
                            (AppLanguage.isBangla ? 'সরিয়ে দিন' : 'Remove'),
                            style: TextStyle(
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<String> _availableCategories(
    List<_FavoriteListing> favorites,
  ) {
    final List<String> categories = favorites
        .map((listing) => listing.category)
        .where(
          (category) => category.trim().isNotEmpty,
        )
        .toSet()
        .toList();

    categories.sort();

    return [
      'All',
      ...categories,
    ];
  }

  List<_FavoriteListing> _filteredFavorites(
    List<_FavoriteListing> favorites,
  ) {
    final String query =
        searchQuery.toLowerCase().trim();

    return favorites.where((listing) {
      final bool matchesSearch =
          query.isEmpty ||
          listing.title.toLowerCase().contains(query) ||
          listing.category.toLowerCase().contains(query) ||
          listing.seller.toLowerCase().contains(query) ||
          listing.location.toLowerCase().contains(query);

      final bool matchesCategory =
          selectedCategory == 'All' ||
          listing.category == selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final User? user =
        FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: user == null
            ? Column(
                children: [
                  _reveal(
                    _buildTopBar(),
                    begin: 0,
                    end: 0.30,
                  ),
                  const Expanded(
                    child: _LoggedOutView(),
                  ),
                ],
              )
            : PagedQueryPanel(
                uid:user.uid,scope:'favorites',
                query:FirebaseFirestore.instance.collection('favorites').where('userId',isEqualTo:user.uid),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Column(
                      children: [
                        _buildTopBar(),
                        Expanded(
                          child: _buildErrorState(
                            snapshot.error,
                          ),
                        ),
                      ],
                    );
                  }

                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return Column(
                      children: [
                        _buildTopBar(),
                        const Expanded(
                          child:
                              _FavoritesLoadingView(),
                        ),
                      ],
                    );
                  }

                  final List<_FavoriteListing>
                      favorites =
                      snapshot.data?.docs.map(
                            (document) {
                              return _FavoriteListing
                                  .fromDocument(
                                document,
                              );
                            },
                          ).toList() ??
                          [];

                  favorites.sort((a, b) {
                    final DateTime aDate =
                        a.createdAt?.toDate() ??
                            DateTime(1970);

                    final DateTime bDate =
                        b.createdAt?.toDate() ??
                            DateTime(1970);

                    return bDate.compareTo(aDate);
                  });

                  final List<String> categories =
                      _availableCategories(
                    favorites,
                  );

                  if (!categories.contains(
                    selectedCategory,
                  )) {
                    selectedCategory = 'All';
                  }

                  final List<_FavoriteListing>
                      visibleFavorites =
                      _filteredFavorites(
                    favorites,
                  );

                  return Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      _reveal(
                        _buildTopBar(),
                        begin: 0,
                        end: 0.27,
                        offset: 8,
                      ),
                      _reveal(
                        _buildHero(
                          favorites.length,
                        ),
                        begin: 0.08,
                        end: 0.40,
                      ),
                      _reveal(
                        _buildSearchBar(),
                        begin: 0.16,
                        end: 0.48,
                      ),
                      if (favorites.isNotEmpty)
                        _reveal(
                          Padding(
                            padding:
                                const EdgeInsets.only(
                              top: 13,
                            ),
                            child:
                                _buildCategoryFilters(
                              categories,
                            ),
                          ),
                          begin: 0.23,
                          end: 0.56,
                        ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: favorites.isEmpty
                            ? _buildNoFavoritesState()
                            : visibleFavorites.isEmpty
                                ? _buildNoResultsState()
                                : Column(
                                    children: [
                                      _buildResultsHeader(
                                        visibleFavorites
                                            .length,
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      Expanded(
                                        child: ListView
                                            .separated(
                                          physics:
                                              const BouncingScrollPhysics(),
                                          padding:
                                              const EdgeInsets
                                                  .fromLTRB(
                                            20,
                                            0,
                                            20,
                                            32,
                                          ),
                                          itemCount:
                                              visibleFavorites
                                                  .length,
                                          separatorBuilder:
                                              (_, _) =>
                                                  const SizedBox(
                                            height: 12,
                                          ),
                                          itemBuilder:
                                              (context,
                                                  index) {
                                            return _animatedFavoriteCard(
                                              visibleFavorites[
                                                  index],
                                              index,
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                      ),
                    ],
                  );
                },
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
                  (AppLanguage.isBangla ? 'আপনার সংগ্রহ' : 'YOUR COLLECTION'),
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  (AppLanguage.isBangla ? 'পছন্দের তালিকা' : 'Favorites'),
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
              color: _softHeart,
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.favorite_rounded,
              size: 20,
              color: _heart,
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

  Widget _buildHero(int favoriteCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20,
        10,
        20,
        17,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
          20,
          20,
          18,
          19,
        ),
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
              right: -23,
              bottom: -31,
              child: Icon(
                Icons.favorite_border_rounded,
                size: 120,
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
                      Container(
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _heroInk.withValues(
                            alpha: 0.09,
                          ),
                          borderRadius:
                              BorderRadius.circular(30),
                        ),
                        child: Text(
                          '$favoriteCount SAVED',
                          style: TextStyle(
                            fontSize: 8,
                            letterSpacing: 1.2,
                            fontWeight:
                                FontWeight.w700,
                            color: _heroMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),
                       Text(
                        'Worth keeping\nclose.',
                        style: TextStyle(
                          fontSize: 24,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                          color: _heroInk,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        (AppLanguage.isBangla ? 'আপনার সংরক্ষিত উপকরণগুলো প্রয়োজনের সময় হাতের কাছেই।' : 'Your saved materials, ready whenever inspiration strikes.'),
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.45,
                          color: _heroMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                 Icon(
                  Icons.favorite_border_rounded,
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

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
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
              color:
                  _deepOlive.withValues(alpha: 0.04),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: TextField(
          controller: searchController,
          style: TextStyle(
            fontSize: 12,
            color: _deepOlive,
          ),
          onChanged: (value) {
            setState(() {
              searchQuery = value;
            });
          },
          decoration: InputDecoration(
            hintText:
                UiTranslations.translate('Search your saved materials...'),
            hintStyle: TextStyle(
              fontSize: 11,
              color: _muted,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 21,
              color: _olive,
            ),
            suffixIcon: searchQuery.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      searchController.clear();

                      setState(() {
                        searchQuery = '';
                      });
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
    );
  }

  Widget _buildCategoryFilters(
    List<String> categories,
  ) {
    return SizedBox(
      height: 37,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
        ),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final String category =
              categories[index];

          final bool selected =
              category == selectedCategory;

          return ChoiceChip(
            label: Text(category),
            selected: selected,
            showCheckmark: false,
            selectedColor: _olive,
            backgroundColor: _surface,
            side: BorderSide(
              color:
                  selected ? _olive : _border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(30),
            ),
            labelStyle: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color:
                  selected ? _surface : _muted,
            ),
            onSelected: (_) {
              setState(() {
                selectedCategory = category;
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildResultsHeader(int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      child: Row(
        children: [
          Text(
            '$count saved material${count == 1 ? '' : 's'}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
          const Spacer(),
           Icon(
            Icons.eco_outlined,
            size: 15,
            color: _olive,
          ),
        ],
      ),
    );
  }

  Widget _animatedFavoriteCard(
    _FavoriteListing listing,
    int index,
  ) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(listing.favoriteId),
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
              17 * (1 - value),
            ),
            child: child,
          ),
        );
      },
      child: _buildFavoriteCard(listing),
    );
  }

  Widget _buildFavoriteCard(
    _FavoriteListing listing,
  ) {
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: () => _openListing(listing),
        borderRadius: BorderRadius.circular(23),
        splashColor:
            _softOlive.withValues(alpha: 0.4),
        child: Container(
          height: 151,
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
                            listing.category
                                .toUpperCase(),
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 8,
                              letterSpacing: 1,
                              fontWeight:
                                  FontWeight.w700,
                              color: _olive,
                            ),
                          ),
                        ),
                        Material(
                          color: _softHeart,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () =>
                                _confirmRemove(
                              listing,
                            ),
                            customBorder:
                                const CircleBorder(),
                            child: SizedBox(
                              width: 32,
                              height: 32,
                              child: Icon(
                                Icons.favorite_rounded,
                                size: 17,
                                color: _heart,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text.raw(
                      listing.title,
                      maxLines: 2,
                      overflow:
                          TextOverflow.ellipsis,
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
                                    const EdgeInsets
                                        .symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                decoration:
                                    BoxDecoration(
                                  color: _paleOlive,
                                  borderRadius:
                                      BorderRadius
                                          .circular(8),
                                ),
                                child: Text(
                                  listing.condition,
                                  style:
                                       TextStyle(
                                    fontSize: 8.5,
                                    fontWeight:
                                        FontWeight.w600,
                                    color: _olive,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '${_formatNumber(listing.quantity)} ${listing.unit}',
                                  maxLines: 1,
                                  overflow:
                                      TextOverflow
                                          .ellipsis,
                                  style:
                                       TextStyle(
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
                          '৳${_formatNumber(listing.price)}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight:
                                FontWeight.w800,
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
    _FavoriteListing listing,
  ) {
    if (listing.imageUrls.isEmpty ||
        listing.imageUrls.first.trim().isEmpty) {
      return _buildListingImageFallback(
        listing.category,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: 108,
        height: 131,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              listing.imageUrls.first,
              fit: BoxFit.cover,
              loadingBuilder: (
                context,
                child,
                loadingProgress,
              ) {
                if (loadingProgress == null) {
                  return child;
                }

                return _buildListingImageFallback(
                  listing.category,
                  width: 108,
                  height: 131,
                );
              },
              errorBuilder: (
                context,
                error,
                stackTrace,
              ) {
                return _buildListingImageFallback(
                  listing.category,
                  width: 108,
                  height: 131,
                );
              },
            ),
            if (listing.negotiable)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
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
                    (AppLanguage.isBangla ? 'আলোচনাসাপেক্ষ' : 'Flexible'),
                    style: TextStyle(
                      fontSize: 7.5,
                      fontWeight:
                          FontWeight.w700,
                      color: _deepOlive,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildListingImageFallback(
    String category, {
    double width = 108,
    double height = 131,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: _categoryColor(category),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: -20,
            bottom: -17,
            child: Icon(
              Icons.eco_outlined,
              size: 80,
              color:
                  _olive.withValues(alpha: 0.06),
            ),
          ),
          Container(
            width: 53,
            height: 53,
            decoration: BoxDecoration(
              color:
                  _surface.withValues(alpha: 0.75),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _categoryIcon(category),
              size: 25,
              color: _olive,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoFavoritesState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(35),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 105,
              height: 105,
              decoration: BoxDecoration(
                color: _softHeart,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.favorite_border_rounded,
                size: 44,
                color: _heart,
              ),
            ),
            const SizedBox(height: 21),
            Text(
              (AppLanguage.isBangla ? 'এখনো কিছু সংরক্ষণ করা হয়নি' : 'Nothing saved yet'),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _deepOlive,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              (AppLanguage.isBangla ? 'পছন্দের উপকরণে হার্ট চিহ্নে চাপ দিন। পরে দেখার জন্য সেটি এখানে সংরক্ষিত থাকবে।' : 'Tap the heart on a material you like and it will stay here for later.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.55,
                color: _muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(35),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: _softOlive,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 40,
                color: _olive,
              ),
            ),
            const SizedBox(height: 19),
            Text(
              (AppLanguage.isBangla ? 'মিলে যাওয়া সংরক্ষিত উপকরণ নেই' : 'No saved matches'),
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: _deepOlive,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              (AppLanguage.isBangla ? 'অন্য কিছু খুঁজুন অথবা ভিন্ন ক্যাটাগরি বেছে নিন।' : 'Try another search or choose a different category.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                searchController.clear();

                setState(() {
                  searchQuery = '';
                  selectedCategory = 'All';
                });
              },
              icon: const Icon(
                Icons.restart_alt_rounded,
                size: 17,
              ),
              label: Text((AppLanguage.isBangla ? 'রিসেট' : 'Reset')),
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
        ),
      ),
    );
  }

  Widget _buildErrorState(Object? error) {
    String message =
        'Unable to load your favorites.';

    if (error is FirebaseException &&
        error.code == 'permission-denied') {
      message =
          'This action is not permitted. Make sure your student verification is approved, then try again.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Container(
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: _border,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               Icon(
                Icons.cloud_off_outlined,
                size: 48,
                color: _olive,
              ),
              const SizedBox(height: 15),
              Text(
                (AppLanguage.isBangla ? 'পছন্দের তালিকা লোড করা যাচ্ছে না' : 'Unable to load favorites'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _deepOlive,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.5,
                  color: _muted,
                ),
              ),
            ],
          ),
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

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }

    return value
        .toStringAsFixed(2)
        .replaceFirst(
          RegExp(r'\.?0+$'),
          '',
        );
  }
}

class _LoggedOutView extends StatelessWidget {
  const _LoggedOutView();

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(35),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite_border_rounded,
              size: 55,
              color: AppAppearance.color(0xFFA8564F),
            ),
            SizedBox(height: 17),
            Text(
              (AppLanguage.isBangla ? 'পছন্দের তালিকা দেখতে লগইন করুন' : 'Log in to see favorites'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppAppearance.color(0xFF343A2B),
              ),
            ),
            SizedBox(height: 7),
            Text(
              (AppLanguage.isBangla ? 'আপনার সংরক্ষিত উপকরণগুলো এখানে দেখা যাবে।' : 'Your saved marketplace materials will appear here.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppAppearance.color(0xFF777468),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoritesLoadingView extends StatelessWidget {
  const _FavoritesLoadingView();

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        20,
        18,
        20,
        30,
      ),
      itemCount: 4,
      separatorBuilder: (_, _) =>
          const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return Container(
          height: 151,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppAppearance.color(0xFFF8F2E8),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: AppAppearance.color(0xFFDCD1C1),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 108,
                height: 131,
                decoration: BoxDecoration(
                  color: AppAppearance.color(0xFFE8E4D5),
                  borderRadius:
                      BorderRadius.circular(18),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  mainAxisAlignment:
                      MainAxisAlignment.center,
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    _bar(65, 8),
                    const SizedBox(height: 10),
                    _bar(double.infinity, 13),
                    const SizedBox(height: 7),
                    _bar(125, 13),
                    const SizedBox(height: 17),
                    _bar(90, 9),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _bar(
    double width,
    double height,
  ) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppAppearance.color(0xFFE5DCCF),
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }
}

class _FavoriteListing {
  final String favoriteId;
  final String listingId;
  final String title;
  final String category;
  final double quantity;
  final String unit;
  final double price;
  final String location;
  final String seller;
  final String condition;
  final bool negotiable;
  final List<String> imageUrls;
  final Timestamp? createdAt;

  const _FavoriteListing({
    required this.favoriteId,
    required this.listingId,
    required this.title,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.price,
    required this.location,
    required this.seller,
    required this.condition,
    required this.negotiable,
    required this.imageUrls,
    required this.createdAt,
  });

  factory _FavoriteListing.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>>
        document,
  ) {
    final Map<String, dynamic> data =
        document.data();

    final num quantityValue =
        data['quantity'] is num
            ? data['quantity'] as num
            : 0;

    final num priceValue =
        data['price'] is num
            ? data['price'] as num
            : 0;

    return _FavoriteListing(
      favoriteId: document.id,
      listingId:
          (data['listingId'] ?? '').toString(),
      title:
          (data['title'] ?? 'Untitled Material')
              .toString(),
      category:
          (data['category'] ?? 'Other')
              .toString(),
      quantity: quantityValue.toDouble(),
      unit: (data['unit'] ?? 'kg').toString(),
      price: priceValue.toDouble(),
      location:
          (data['location'] ??
                  'Location not provided')
              .toString(),
      seller:
          (data['sellerName'] ??
                  'Wastealth User')
              .toString(),
      condition:
          (data['condition'] ??
                  'Not specified')
              .toString(),
      negotiable:
          data['negotiable'] == true,
      imageUrls:
          _toStringList(data['imageUrls']),
      createdAt:
          data['createdAt'] is Timestamp
              ? data['createdAt'] as Timestamp
              : null,
    );
  }

  static List<String> _toStringList(
    dynamic value,
  ) {
    if (value is! List) {
      return const <String>[];
    }

    return value
        .map(
          (item) =>
              item?.toString().trim() ?? '',
        )
        .where(
          (url) => url.isNotEmpty,
        )
        .toList();
  }
}