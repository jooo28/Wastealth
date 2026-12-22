// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/widgets/catalogue_pages.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/release/favorite_mutation.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../core/localization/ui_translations.dart';
import '../../core/localization/app_language.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'item_details_screen.dart';

class CategoryListingsScreen extends StatefulWidget {
  final String categoryName;

  const CategoryListingsScreen({
    super.key,
    required this.categoryName,
  });

  @override
  State<CategoryListingsScreen> createState() =>
      _CategoryListingsScreenState();
}

class _CategoryListingsScreenState
    extends State<CategoryListingsScreen> {
  final TextEditingController searchController =
      TextEditingController();

  String selectedSort = 'Recommended';

  final List<String> sortOptions = [
    'Recommended',
    'Price: Low to High',
    'Price: High to Low',
    'Newest',
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Query<Map<String,dynamic>> _listingQuery() {
    final collection = FirebaseFirestore.instance.collection('listings');
    return widget.categoryName == 'All' ? collection : collection.where('category', isEqualTo: widget.categoryName);
  }

  List<_MarketplaceListing> _prepareListings(
    List<CatalogueDocument> documents,
  ) {
    final String query =
        searchController.text.trim().toLowerCase();

    List<_MarketplaceListing> listings = documents
        .map(
          (document) =>
              _MarketplaceListing.fromDocument(document),
        )
        .where((listing) {
      if (listing.status.toLowerCase() != 'active' || listing.availableQuantity <= 0) {
        return false;
      }

      if (query.isEmpty) {
        return true;
      }

      return listing.title.toLowerCase().contains(query) ||
          listing.location.toLowerCase().contains(query) ||
          listing.condition.toLowerCase().contains(query) ||
          listing.seller.toLowerCase().contains(query);
    }).toList();

    switch (selectedSort) {
      case 'Price: Low to High':
        listings.sort(
          (a, b) => a.price.compareTo(b.price),
        );
        break;

      case 'Price: High to Low':
        listings.sort(
          (a, b) => b.price.compareTo(a.price),
        );
        break;

      case 'Newest':
        listings.sort(
          (a, b) => b.createdAt.compareTo(a.createdAt),
        );
        break;

      case 'Recommended':
      default:
        listings.sort(
          (a, b) => b.createdAt.compareTo(a.createdAt),
        );
        break;
    }

    return listings;
  }

  void _openListing(_MarketplaceListing listing) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ItemDetailsScreen(
          listingId: listing.id,
          title: listing.title,
          category: listing.category,
          quantity:
              '${_formatQuantity(listing.availableQuantity)} ${listing.unit}',
          price: listing.price.round(),
          location: listing.location,
          seller: listing.seller,
          condition: listing.condition,
          negotiable: listing.negotiable,
        ),
      ),
    );
  }

  String _formatQuantity(double quantity) {
    if (quantity == quantity.roundToDouble()) {
      return quantity.toInt().toString();
    }

    return quantity.toString();
  }

  String _favoriteDocumentId(
    String uid,
    String listingId,
  ) {
    return '${uid}_$listingId';
  }

  final Set<String> _favoriteWrites = {};

  Future<void> _toggleFavorite(_MarketplaceListing listing, {bool? desired, String? viewer, Object? shownCreatedAt}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showMessage('Please log in to use Favorites.');
      return;
    }
    if (desired == null || viewer != user.uid) return;
    final key = _favoriteDocumentId(user.uid, listing.id);
    if (!_favoriteWrites.add(key)) return;
    try {
      await FavoriteMutation.apply(uid: user.uid, listingId: listing.id, desired: desired, shownCreatedAt: shownCreatedAt, payload: {
        'title': listing.title, 'category': listing.category,
        'quantity': listing.quantity, 'unit': listing.unit, 'price': listing.price,
        'location': listing.location, 'sellerName': listing.seller,
        'condition': listing.condition, 'negotiable': listing.negotiable,
        'imageUrls': listing.imageUrls,
      });
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      _showMessage(desired ? '${listing.title} added to Favorites.' : '${listing.title} removed from Favorites.');
    } on FirebaseException catch (e) {
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;

      if (e.code == 'permission-denied') {
        _showMessage(
          'You do not have permission to update Favorites.',
        );
      } else {
        _showMessage(
          (AppLanguage.isBangla ? 'Unable to update Favorites.' : (e.message ?? 'Unable to update Favorites.')),
        );
      }
    } catch (_) {
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;

      _showMessage(
        'Unable to update Favorites. Please try again.',
      );
    } finally {
      _favoriteWrites.remove(key);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _showFilters() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            24,
            12,
            24,
            30,
          ),
          decoration: BoxDecoration(
            color: AppAppearance.color(0xFFF7F5EE),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color:
                          AppAppearance.color(0xFFC8CEC9),
                      borderRadius:
                          BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                 Text(
                  'Filter Listings',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppAppearance.color(0xFF18352A),
                  ),
                ),
                const SizedBox(height: 8),
                 Text(
                  'More marketplace filters will be connected later.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppAppearance.color(0xFF6B726D),
                  ),
                ),
                const SizedBox(height: 22),
                _filterPreviewTile(
                  icon:
                      Icons.location_on_outlined,
                  title: 'Location',
                  value: 'All locations',
                ),
                const SizedBox(height: 10),
                _filterPreviewTile(
                  icon: Icons.payments_outlined,
                  title: 'Price Range',
                  value: 'Any price',
                ),
                const SizedBox(height: 10),
                _filterPreviewTile(
                  icon: Icons.verified_outlined,
                  title: 'Condition',
                  value: 'Any condition',
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(
                        bottomSheetContext,
                      );
                    },
                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          AppAppearance.color(0xFF2F6B4F),
                      foregroundColor:
                          AppAppearance.color(0xFFFFFFFF),
                      elevation: 0,
                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          15,
                        ),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontWeight:
                            FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor:
          AppAppearance.color(0xFFF7F5EE),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                24,
                20,
                24,
                0,
              ),
              child: _buildSearchBar(),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: CataloguePages(
                query: _listingQuery(),
                scope: widget.categoryName,
                loading: () => Center(child: CircularProgressIndicator(color: AppAppearance.color(0xFF2F6B4F))),
                builder: (context, documents) {
                  final listings = _prepareListings(documents);

                  return Column(
                    children: [
                      Padding(
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 24,
                        ),
                        child: _buildResultBar(
                          listings.length,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: listings.isEmpty
                            ? _buildEmptyState()
                            : ListView.separated(
                                padding:
                                    const EdgeInsets
                                        .fromLTRB(
                                  24,
                                  0,
                                  24,
                                  30,
                                ),
                                itemCount:
                                    listings.length,
                                separatorBuilder:
                                    (
                                  context,
                                  index,
                                ) {
                                  return const SizedBox(
                                    height: 14,
                                  );
                                },
                                itemBuilder:
                                    (
                                  context,
                                  index,
                                ) {
                                  return _buildListingCard(
                                    listings[
                                        index],
                                  );
                                },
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
        16,
        18,
        24,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: IconButton.styleFrom(
              backgroundColor: AppAppearance.color(0xFFFFFFFF),
              padding: const EdgeInsets.all(12),
            ),
            icon: Icon(
              Icons.arrow_back_rounded,
              color: AppAppearance.color(0xFF18352A),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  widget.categoryName == 'All'
                      ? (AppLanguage.isBangla ? 'সকল উপকরণ' : 'All materials')
                      : widget.categoryName,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight:
                        FontWeight.w700,
                    color:
                        AppAppearance.color(0xFF18352A),
                  ),
                ),
                const SizedBox(height: 3),
                 Text(
                  'Explore available materials',
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        AppAppearance.color(0xFF6B726D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: searchController,
            onChanged: (_) {
              setState(() {});
            },
            decoration: InputDecoration(
              hintText:
                  AppLanguage.isBangla ? (widget.categoryName == 'All' ? 'সব উপকরণ খুঁজুন...' : '${UiTranslations.translate(widget.categoryName)} খুঁজুন...') : (widget.categoryName == 'All' ? 'Search all materials...' : 'Search ${widget.categoryName.toLowerCase()}...'),
              hintStyle: TextStyle(
                fontSize: 13,
                color: AppAppearance.color(0xFF9A9F9B),
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppAppearance.color(0xFF6B726D),
              ),
              suffixIcon:
                  searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            searchController
                                .clear();
                            setState(() {});
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 19,
                          ),
                        )
                      : null,
              filled: true,
              fillColor: AppAppearance.color(0xFFFFFFFF),
              border: OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(16),
                borderSide:
                     BorderSide(
                  color:
                      AppAppearance.color(0xFFE7E8E4),
                ),
              ),
              focusedBorder:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(16),
                borderSide:
                     BorderSide(
                  color:
                      AppAppearance.color(0xFF2F6B4F),
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 52,
          height: 52,
          child: IconButton(
            onPressed: _showFilters,
            style: IconButton.styleFrom(
              backgroundColor:
                  AppAppearance.color(0xFF18352A),
              foregroundColor: AppAppearance.color(0xFFFFFFFF),
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(15),
              ),
            ),
            icon: const Icon(
              Icons.tune_rounded,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultBar(int count) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '$count ${count == 1 ? 'listing' : 'listings'} found',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppAppearance.color(0xFF6B726D),
            ),
          ),
        ),
        PopupMenuButton<String>(
          initialValue: selectedSort,
          color: AppAppearance.color(0xFFFFFFFF),
          elevation: 5,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(15),
          ),
          onSelected: (value) {
            setState(() {
              selectedSort = value;
            });
          },
          itemBuilder: (context) {
            return sortOptions.map(
              (option) {
                return PopupMenuItem<String>(
                  value: option,
                  child: Text(
                    option,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          selectedSort ==
                                  option
                              ? FontWeight
                                  .w700
                              : FontWeight
                                  .w500,
                      color:
                          selectedSort ==
                                  option
                              ? AppAppearance.color(0xFF2F6B4F)
                              : AppAppearance.color(0xFF18352A),
                    ),
                  ),
                );
              },
            ).toList();
          },
          child: Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: AppAppearance.color(0xFFFFFFFF),
              borderRadius:
                  BorderRadius.circular(12),
              border: Border.all(
                color:
                    AppAppearance.color(0xFFE7E8E4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.swap_vert_rounded,
                  size: 18,
                  color:
                      AppAppearance.color(0xFF2F6B4F),
                ),
                SizedBox(width: 5),
                Text(
                  'Sort',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w600,
                    color:
                        AppAppearance.color(0xFF18352A),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildListingCard(
    _MarketplaceListing listing,
  ) {
    return Material(
      color: AppAppearance.color(0xFFF5EFE4),
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        onTap: () {
          _openListing(listing);
        },
        borderRadius: BorderRadius.circular(21),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(21),
            border: Border.all(
              color: AppAppearance.color(0xFFE8E9E5),
            ),
          ),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              _buildListingImage(listing),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text.raw(
                            listing.title,
                            maxLines: 2,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                 TextStyle(
                              fontSize: 15,
                              height: 1.25,
                              fontWeight:
                                  FontWeight
                                      .w700,
                              color: AppAppearance.color(0xFF18352A),
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 5,
                        ),
                        _favoriteIcon(
                          listing,
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: [
                        _smallTag(
                          listing.condition,
                        ),
                        if (listing.negotiable)
                          _smallTag(
                            'Negotiable',
                            gold: true,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                         Icon(
                          Icons
                              .location_on_outlined,
                          size: 14,
                          color:
                              AppAppearance.color(0xFF8B918D),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text.raw(
                            listing.location,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                 TextStyle(
                              fontSize: 10.5,
                              color: AppAppearance.color(0xFF7B827E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${_formatQuantity(listing.availableQuantity)} ${listing.unit}',
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                 TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  FontWeight
                                      .w600,
                              color: AppAppearance.color(0xFF6B726D),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AppLanguage.isBangla ? '৳${UiTranslations.digits(listing.price.round().toString())} / ${UiTranslations.translate(listing.unit)}' : '৳${listing.price.round()} / ${listing.unit}',
                          style:
                               TextStyle(
                            fontSize: 16,
                            fontWeight:
                                FontWeight.w700,
                            color: AppAppearance.color(0xFF2F6B4F),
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
    _MarketplaceListing listing,
  ) {
    final Widget placeholder = Container(
      width: 92,
      height: 105,
      color: _categoryColor(
        listing.category,
      ),
      alignment: Alignment.center,
      child: Icon(
        _categoryIcon(
          listing.category,
        ),
        size: 39,
        color: AppAppearance.color(0xFF2F6B4F),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(17),
      child: SizedBox(
        width: 92,
        height: 105,
        child: listing.imageUrls.isEmpty || !ItemPhoto.isPublicUrl(listing.imageUrls.first)
            ? placeholder
            : Image.network(
                listing.imageUrls.first,
                cacheWidth: kIsWeb ? null : ItemPhoto.decodeWidth(92, MediaQuery.devicePixelRatioOf(context)),
                width: 92,
                height: 105,
                fit: BoxFit.cover,
                loadingBuilder:
                    (
                  context,
                  child,
                  loadingProgress,
                ) {
                  if (loadingProgress == null) {
                    return child;
                  }

                  return placeholder;
                },
                errorBuilder:
                    (
                  context,
                  error,
                  stackTrace,
                ) {
                  return placeholder;
                },
              ),
      ),
    );
  }

  Widget _favoriteIcon(
    _MarketplaceListing listing,
  ) {
    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      return InkWell(
        onTap: () {
          _toggleFavorite(listing);
        },
        borderRadius:
            BorderRadius.circular(20),
        child: Padding(
          padding: EdgeInsets.all(3),
          child: Icon(
            Icons.favorite_border_rounded,
            size: 21,
            color: AppAppearance.color(0xFF6B726D),
          ),
        ),
      );
    }

    final String favoriteId =
        _favoriteDocumentId(
      user.uid,
      listing.id,
    );

    return StreamBuilder<
        DocumentSnapshot<
            Map<String, dynamic>>>(
      key: ValueKey(favoriteId),
      stream: FirebaseFirestore.instance
          .collection('favorites')
          .doc(favoriteId)
          .snapshots(includeMetadataChanges: true),
      builder: (context, snapshot) {
        final doc = snapshot.data;
        final favorite = doc?.exists ?? false;
        final shownCreatedAt = doc?.data()?['createdAt'];
        final confirmed = !snapshot.hasError && doc != null && !doc.metadata.isFromCache && !doc.metadata.hasPendingWrites;

        return InkWell(
          onTap: confirmed && FirebaseAuth.instance.currentUser?.uid == user.uid
              ? () => _toggleFavorite(listing, desired: !favorite, viewer: user.uid, shownCreatedAt: shownCreatedAt) : null,
          borderRadius:
              BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Icon(
              favorite
                  ? Icons.favorite_rounded
                  : Icons
                      .favorite_border_rounded,
              size: 21,
              color: favorite
                  ? AppAppearance.color(0xFFD9534F)
                  : AppAppearance.color(0xFF6B726D),
            ),
          ),
        );
      },
    );
  }

  Widget _smallTag(
    String text, {
    bool gold = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: gold
            ? AppAppearance.color(0xFFF1E6C9)
            : AppAppearance.color(0xFFDDEBDD),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: gold
              ? AppAppearance.color(0xFF8A651C)
              : AppAppearance.color(0xFF2F6B4F),
        ),
      ),
    );
  }

  Widget _filterPreviewTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppAppearance.color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppAppearance.color(0xFFE8E9E5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppAppearance.color(0xFFDDEBDD),
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 20,
              color: AppAppearance.color(0xFF2F6B4F),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppAppearance.color(0xFF18352A),
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              color: AppAppearance.color(0xFF6B726D),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppAppearance.color(0xFFDDEBDD),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.recycling_rounded,
                size: 43,
                color: AppAppearance.color(0xFF2F6B4F),
              ),
            ),
            const SizedBox(height: 20),
             Text(
              Localizations.localeOf(context).languageCode == 'bn' ? 'এখনো কোনো মিল নেই' : 'No matches yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppAppearance.color(0xFF18352A),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              AppLanguage.isBangla ? 'আরও দেখুন অথবা অনুসন্ধান পরিবর্তন করুন।' : 'Load more or change the search term.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppAppearance.color(0xFF6B726D),
              ),
            ),
          ],
        ),
      ),
    );
  }



  IconData _categoryIcon(
    String category,
  ) {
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

  Color _categoryColor(
    String category,
  ) {
    switch (category.toLowerCase()) {
      case 'plastic':
        return AppAppearance.color(0xFFDDEBDD);

      case 'paper':
        return AppAppearance.color(0xFFF1E6C9);

      case 'metal':
        return AppAppearance.color(0xFFE3E7E4);

      case 'glass':
        return AppAppearance.color(0xFFDDE8E8);

      case 'e-waste':
        return AppAppearance.color(0xFFE4DDEC);

      case 'textile':
        return AppAppearance.color(0xFFE9DFD5);

      case 'organic':
        return AppAppearance.color(0xFFDDEBDD);

      case 'industrial':
        return AppAppearance.color(0xFFE5E3DA);

      default:
        return AppAppearance.color(0xFFDDEBDD);
    }
  }
}

class _MarketplaceListing {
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

  const _MarketplaceListing({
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

  factory _MarketplaceListing.fromDocument(
    QueryDocumentSnapshot<
            Map<String, dynamic>>
        document,
  ) {
    final Map<String, dynamic> data =
        document.data();

    final dynamic createdAtValue =
        data['createdAt'];

    DateTime createdAt =
        DateTime.fromMillisecondsSinceEpoch(0);

    if (createdAtValue is Timestamp) {
      createdAt = createdAtValue.toDate();
    }

    final dynamic imageUrlsValue =
        data['imageUrls'];

    final List<String> imageUrls =
        imageUrlsValue is List
            ? imageUrlsValue
                .map(
                  (item) =>
                      item?.toString() ?? '',
                )
                .where(
                  (url) =>
                      url.trim().isNotEmpty,
                )
                .toList()
            : <String>[];

    return _MarketplaceListing(
      id: document.id,
      sellerId:
          data['sellerId']?.toString() ?? '',
      title:
          data['title']?.toString() ??
              'Untitled Material',
      category:
          data['category']?.toString() ??
              'Other',
      quantity:
          _toDouble(data['quantity']),
      availableQuantity: _toDouble(data['availableQuantity'] ?? data['quantity']),
      unit:
          data['unit']?.toString() ?? 'unit',
      price: (data['priceType'] == 'unit' ? _toDouble(data['price']) : (_toDouble(data['price']) / (_toDouble(data['initialQuantity'] ?? data['quantity']) > 0 ? _toDouble(data['initialQuantity'] ?? data['quantity']) : 1))),
      location:
          data['location']?.toString() ??
              'Location unavailable',
      seller:
          data['sellerName']?.toString() ??
              'Marketplace Seller',
      condition:
          data['condition']?.toString() ??
              'Used',
      negotiable:
          data['negotiable'] == true,
      status:
          data['status']?.toString() ??
              'active',
      imageUrls: imageUrls,
      createdAt: createdAt,
    );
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