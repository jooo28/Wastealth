// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/widgets/paged_query_panel.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/release/online_mutation.dart';
import '../verification/student_verification.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

import '../marketplace/item_details_screen.dart';
import 'edit_listing_screen.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key, this.initialFilter = 'All'});

  final String initialFilter;

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen>
    with TickerProviderStateMixin {
  // ─────────────────────────────────────────────────────────────
  // MOYA / WASTE2WEALTH THEME
  // ─────────────────────────────────────────────────────────────

  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _surfaceDark => AppAppearance.color(0xFFE7DCCB);

  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);

  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);

  static Color get _sand => AppAppearance.color(0xFFE5D4BC);

  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);

  static Color get _danger => AppAppearance.color(0xFFB85B52);
  static Color get _dangerSoft => AppAppearance.color(0xFFF2DDD7);

  late String selectedFilter;

  late final AnimationController _entranceController;
  late final AnimationController _floatController;

  late final Animation<double> _pageFade;
  late final Animation<Offset> _pageSlide;
  late final Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();
    selectedFilter = widget.initialFilter;

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    _pageFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(
        0.0,
        0.72,
        curve: Curves.easeOutCubic,
      ),
    );

    _pageSlide = Tween<Offset>(
      begin: const Offset(0, 0.035),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
      ),
    );

    _floatAnimation = Tween<double>(
      begin: -2.0,
      end: 2.0,
    ).animate(
      CurvedAnimation(
        parent: _floatController,
        curve: Curves.easeInOut,
      ),
    );

    _entranceController.forward();

    _floatController.repeat(
      reverse: true,
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────
  // MESSAGE
  // ─────────────────────────────────────────────────────────────

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: _deepOlive,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(
            18,
            0,
            18,
            18,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }

  // ─────────────────────────────────────────────────────────────
  // NAVIGATION
  // ─────────────────────────────────────────────────────────────

  void _openListing(_MyListing listing) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(
          milliseconds: 430,
        ),
        reverseTransitionDuration: const Duration(
          milliseconds: 330,
        ),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return ItemDetailsScreen(
            listingId: listing.id,
            title: listing.title,
            category: listing.category,
            quantity:
                '${_formatNumber(listing.quantity)} ${listing.unit}',
            price: listing.price.round(),
            location: listing.location,
            seller: listing.sellerName,
            condition: listing.condition,
            negotiable: listing.negotiable,
          );
        },
        transitionsBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
        ) {
          final Animation<double> curved =
              CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );

          final Animation<Offset> slide =
              Tween<Offset>(
            begin: const Offset(0.075, 0),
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
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // EDIT PLACEHOLDER
  // ─────────────────────────────────────────────────────────────

  void _editListing(_MyListing listing) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => EditListingScreen(listingId: listing.id),
    ));
  }

  // ─────────────────────────────────────────────────────────────
  // CHANGE STATUS — FIRESTORE LOGIC PRESERVED
  // ─────────────────────────────────────────────────────────────

  Future<void> _commitListingStatus(String uid, _MyListing listing, String status) async {
    final ref = FirebaseFirestore.instance.collection('listings').doc(listing.id);
    await OnlineMutation.run(uid, (tx) async {
      final current = await OnlineMutation.read(tx, ref);
      if (current['sellerId'] != uid || (current['status'] ?? 'active').toString().toLowerCase() != listing.rawStatus ||
          current['updatedAt'] != listing.updatedAt) {
        throw StateError('Listing changed. Refresh before retrying.');
      }
      tx.update(ref, {'status': status, 'updatedAt': FieldValue.serverTimestamp()});
    });
  }

  Future<void> _changeStatus(
    _MyListing listing,
    String newStatus,
  ) async {
    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        (AppLanguage.isBangla ? 'আপনি লগইন করেননি।' : 'You are not logged in.'),
      );
      return;
    }

    if (listing.rawStatus == 'sold_out' && newStatus.toLowerCase() == 'active') {
      _showMessage('This listing is sold out. Stock cannot be restored manually.');
      return;
    }

    if (newStatus.toLowerCase() == 'active' && (!await StudentGate.authorize(context) || !mounted)) return;
    try {
      await _commitListingStatus(user.uid, listing, newStatus.toLowerCase());

      if (!mounted) return;

      _showMessage(
        newStatus == 'Sold'
            ? (AppLanguage.isBangla ? '“${listing.title}” বিক্রি হয়েছে বলে চিহ্নিত করা হয়েছে।' : '${listing.title} marked as sold.')
            : (AppLanguage.isBangla ? '“${listing.title}” আবার বিক্রির জন্য চালু করা হয়েছে।' : '${listing.title} is active again.'),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      if (e.code == 'permission-denied') {
        _showMessage(
          'You do not have permission to update this listing.',
        );
      } else {
        _showMessage(
          AppLanguage.isBangla ? 'Unable to update listing.' : (e.message ?? 'Unable to update listing.'),
        );
      }
    } catch (_) {
      if (!mounted) return;

      _showMessage(
        'Unable to update listing.',
      );
    }
  }

  // ─────────────────────────────────────────────────────────────
  // DELETE LISTING
  // ─────────────────────────────────────────────────────────────

  Future<void> _deleteListing(
    _MyListing listing,
  ) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final bool? shouldDelete =
        await showDialog<bool>(
      context: context,
      barrierColor: _deepOlive.withValues(
        alpha: 0.32,
      ),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(
            horizontal: 26,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              22,
              24,
              22,
              20,
            ),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius:
                  BorderRadius.circular(30),
              border: Border.all(
                color: _border,
              ),
              boxShadow: [
                BoxShadow(
                  color: _deepOlive.withValues(
                    alpha: 0.10,
                  ),
                  blurRadius: 35,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration:
                       BoxDecoration(
                    color: _dangerSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons
                        .delete_outline_rounded,
                    color: _danger,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  (AppLanguage.isBangla ? 'তালিকাটি সরাবেন?' : 'Remove listing?'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.1,
                    fontWeight:
                        FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  (AppLanguage.isBangla ? 'ক্রেতারা আর “${listing.title}” দেখতে পাবেন না। আগের অর্ডারগুলোর জন্য পণ্যটির তথ্য সংরক্ষিত থাকবে।' : '“${listing.title}” will be hidden from buyers. Its record will be kept for order history.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.55,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child:
                            OutlinedButton(
                          onPressed: () {
                            Navigator.pop(
                              dialogContext,
                              false,
                            );
                          },
                          style: OutlinedButton
                              .styleFrom(
                            foregroundColor:
                                _deepOlive,
                            side:
                                 BorderSide(
                              color: _border,
                            ),
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                16,
                              ),
                            ),
                          ),
                          child: Text(
                            (AppLanguage.isBangla ? 'রাখুন' : 'Keep'),
                            style: TextStyle(
                              fontWeight:
                                  FontWeight
                                      .w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child:
                            ElevatedButton(
                          onPressed: () {
                            Navigator.pop(
                              dialogContext,
                              true,
                            );
                          },
                          style: ElevatedButton
                              .styleFrom(
                            backgroundColor:
                                _danger,
                            foregroundColor:
                                AppAppearance.color(0xFFFFFFFF),
                            elevation: 0,
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                16,
                              ),
                            ),
                          ),
                          child: Text(
                            (AppLanguage.isBangla ? 'মুছুন' : 'Delete'),
                            style: TextStyle(
                              fontWeight:
                                  FontWeight
                                      .w700,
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

    if (shouldDelete != true || !mounted) return;

    try {
      await _commitListingStatus(uid, listing, 'inactive');

      if (!mounted) return;

      _showMessage(
        'Listing removed from marketplace and My Listings.',
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      if (e.code == 'permission-denied') {
        _showMessage(
          'You do not have permission to hide this listing.',
        );
      } else {
        _showMessage(
          AppLanguage.isBangla ? 'Unable to hide listing.' : (e.message ?? 'Unable to hide listing.'),
        );
      }
    } catch (_) {
      if (!mounted) return;

      _showMessage(
        'Unable to hide listing.',
      );
    }
  }

  // ─────────────────────────────────────────────────────────────
  // LISTING OPTIONS
  // ─────────────────────────────────────────────────────────────

  void _showListingOptions(
    _MyListing listing,
  ) {
    final bool isSold =
        listing.status == 'Sold';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: _deepOlive.withValues(
        alpha: 0.28,
      ),
      isScrollControlled: true,
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            22,
            11,
            22,
            28,
          ),
          decoration: BoxDecoration(
            color: _background,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(34),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius:
                        BorderRadius.circular(
                      20,
                    ),
                  ),
                ),
                const SizedBox(height: 21),

                // Listing preview
                Container(
                  padding:
                      const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius:
                        BorderRadius.circular(
                      21,
                    ),
                    border: Border.all(
                      color: _border,
                    ),
                  ),
                  child: Row(
                    children: [
                      _miniListingImage(
                        listing,
                      ),
                      const SizedBox(
                        width: 12,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              UiTranslations.translate(listing.category).toUpperCase(),
                              style:
                                   TextStyle(
                                fontSize: 8,
                                letterSpacing:
                                    1.25,
                                fontWeight:
                                    FontWeight
                                        .w700,
                                color: _olive,
                              ),
                            ),
                            const SizedBox(
                              height: 5,
                            ),
                            Text.raw(
                              listing.title,
                              maxLines: 2,
                              overflow:
                                  TextOverflow
                                      .ellipsis,
                              style:
                                   TextStyle(
                                fontSize: 16,
                                height: 1.2,
                                fontWeight:
                                    FontWeight
                                        .w800,
                                color:
                                    _deepOlive,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildStatusBadge(
                        listing.status,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                _buildOptionTile(
                  icon:
                      Icons.visibility_outlined,
                  title: 'View listing',
                  subtitle:
                      'Open marketplace details',
                  onTap: () {
                    Navigator.pop(
                      bottomSheetContext,
                    );
                    _openListing(listing);
                  },
                ),

                _buildOptionTile(
                  icon: Icons.edit_outlined,
                  title: 'Edit listing',
                  subtitle:
                      'Update title, description, price and stock',
                  onTap: () {
                    Navigator.pop(
                      bottomSheetContext,
                    );
                    _editListing(listing);
                  },
                ),

                _buildOptionTile(
                  icon: isSold
                      ? Icons.refresh_rounded
                      : Icons
                          .check_circle_outline_rounded,
                  title: listing.rawStatus == 'sold_out'
                      ? 'Sold out (stock exhausted)'
                      : isSold
                      ? 'Mark as active'
                      : 'Mark as sold',
                  subtitle: isSold
                      ? 'Return this material to the marketplace'
                      : 'Remove this material from active sale',
                  onTap: () {
                    Navigator.pop(
                      bottomSheetContext,
                    );

                    if (listing.rawStatus == 'sold_out') {
                      _showMessage('Sold-out listings cannot be reactivated manually.');
                    } else {
                      _changeStatus(
                        listing,
                        isSold ? 'Active' : 'Sold',
                      );
                    }
                  },
                ),

                _buildOptionTile(
                  icon: Icons
                      .delete_outline_rounded,
                  title: 'Remove listing',
                  subtitle:
                      'Remove from marketplace and My Listings; preserve orders',
                  danger: true,
                  onTap: () {
                    Navigator.pop(
                      bottomSheetContext,
                    );
                    _deleteListing(listing);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final User? user =
        FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _pageFade,
          child: SlideTransition(
            position: _pageSlide,
            child: user == null
                ? Column(
                    children: [
                      _buildTopBar(),
                      const Expanded(
                        child:
                            _LoggedOutState(),
                      ),
                    ],
                  )
                : PagedQueryPanel(
                    uid:user.uid,scope:'my-listings',
                    query:FirebaseFirestore.instance.collection('listings').where('sellerId',isEqualTo:user.uid),
                    builder: (
                      context,
                      snapshot,
                    ) {
                      if (snapshot.hasError) {
                        return Column(
                          children: [
                            _buildTopBar(),
                            Expanded(
                              child:
                                  _buildErrorState(
                                snapshot.error,
                              ),
                            ),
                          ],
                        );
                      }

                      if (snapshot
                              .connectionState ==
                          ConnectionState
                              .waiting) {
                        return Column(
                          children: [
                            _buildTopBar(),
                            const Expanded(
                              child:
                                  _ListingsLoadingState(),
                            ),
                          ],
                        );
                      }

                      final List<_MyListing>
                          listings =
                          snapshot.data?.docs
                                  .map(
                                    (
                                      document,
                                    ) {
                                      return _MyListing
                                          .fromDocument(
                                        document,
                                      );
                                    },
                                  )
                                  .toList() ??
                              [];

                      // Firestore query remains index-safe:
                      // sorting is done locally.
                      listings.sort(
                        (a, b) {
                          final DateTime
                              aDate =
                              a.createdAt
                                      ?.toDate() ??
                                  DateTime(
                                    1970,
                                  );

                          final DateTime
                              bDate =
                              b.createdAt
                                      ?.toDate() ??
                                  DateTime(
                                    1970,
                                  );

                          return bDate
                              .compareTo(
                            aDate,
                          );
                        },
                      );

                      final List<_MyListing>
                          visibleListings =
                          _filterListings(
                        listings,
                      );

                      return Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          _buildTopBar(),

                          _staggeredSection(
                            child: _buildHero(
                              listings,
                            ),
                            begin: 0.06,
                            end: 0.52,
                            offset: 18,
                          ),

                          const SizedBox(
                            height: 15,
                          ),

                          _staggeredSection(
                            child:
                                _buildFilterArea(
                              listings,
                              visibleListings
                                  .length,
                            ),
                            begin: 0.16,
                            end: 0.62,
                            offset: 14,
                          ),

                          const SizedBox(
                            height: 12,
                          ),

                          Expanded(
                            child:
                                visibleListings
                                        .isEmpty
                                    ? _buildEmptyState(
                                        listings
                                            .isEmpty,
                                      )
                                    : ListView
                                        .separated(
                                        physics:
                                            const BouncingScrollPhysics(),
                                        padding:
                                            const EdgeInsets
                                                .fromLTRB(
                                          20,
                                          0,
                                          20,
                                          36,
                                        ),
                                        itemCount:
                                            visibleListings
                                                .length,
                                        separatorBuilder:
                                            (
                                          _,
                                          _,
                                        ) =>
                                                const SizedBox(
                                          height:
                                              13,
                                        ),
                                        itemBuilder:
                                            (
                                          context,
                                          index,
                                        ) {
                                          return _animatedListingCard(
                                            visibleListings[
                                                index],
                                            index,
                                          );
                                        },
                                      ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // STAGGERED ENTRANCE
  // ─────────────────────────────────────────────────────────────

  Widget _staggeredSection({
    required Widget child,
    required double begin,
    required double end,
    double offset = 16,
  }) {
    final Animation<double> animation =
        CurvedAnimation(
      parent: _entranceController,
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
        builder: (
          context,
          child,
        ) {
          return Transform.translate(
            offset: Offset(
              0,
              offset *
                  (1 -
                      animation.value),
            ),
            child: child,
          );
        },
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // FILTER LOGIC
  // ─────────────────────────────────────────────────────────────

  List<_MyListing> _filterListings(
    List<_MyListing> listings,
  ) {
    if (selectedFilter == 'All') {
      return listings.where((listing) => listing.rawStatus != 'inactive').toList();
    }

    return listings.where(
      (listing) {
        return listing.rawStatus != 'inactive' &&
            (selectedFilter == 'Sold'
                ? listing.soldQuantity > 0
                : listing.status == 'Active' && listing.quantity > 0);
      },
    ).toList();
  }

  // ─────────────────────────────────────────────────────────────
  // TOP BAR
  // ─────────────────────────────────────────────────────────────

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
          _PressableScale(
            onTap: () {
              Navigator.pop(context);
            },
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _border,
                ),
                boxShadow: [
                  BoxShadow(
                    color:
                        _deepOlive.withValues(
                      alpha: 0.06,
                    ),
                    blurRadius: 15,
                    offset:
                        const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                size: 21,
                color: _deepOlive,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  (AppLanguage.isBangla ? 'আপনার মার্কেটপ্লেস' : 'YOUR MARKETPLACE'),
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.8,
                    fontWeight:
                        FontWeight.w700,
                    color: _olive,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  (AppLanguage.isBangla ? 'আমার পণ্যের তালিকা' : 'My listings'),
                  style: TextStyle(
                    fontSize: 23,
                    height: 1.05,
                    fontWeight:
                        FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
              ],
            ),
          ),
          AnimatedBuilder(
            animation: _floatAnimation,
            builder: (
              context,
              child,
            ) {
              return Transform.translate(
                offset: Offset(
                  0,
                  _floatAnimation.value *
                      0.55,
                ),
                child: child,
              );
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _softOlive,
                borderRadius:
                    BorderRadius.circular(
                  15,
                ),
              ),
              child: Icon(
                Icons
                    .inventory_2_outlined,
                color: _olive,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // HERO
  // ─────────────────────────────────────────────────────────────

  Color get _heroPanel => AppAppearance.heroSurface(dark: Theme.of(context).brightness == Brightness.dark, seller: true);
  Color get _heroInk => AppAppearance.heroInk(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroMuted => AppAppearance.heroMuted(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroAccent => AppAppearance.heroAccent(dark: Theme.of(context).brightness == Brightness.dark);
  Color get _heroShadow => AppAppearance.heroShadow(dark: Theme.of(context).brightness == Brightness.dark);

  Widget _buildHero(
    List<_MyListing> listings,
  ) {
    final int activeCount = listings
        .where(
          (listing) =>
              listing.status == 'Active',
        )
        .length;

    final int soldCount = listings
        .where(
          (listing) =>
              listing.rawStatus != 'inactive' &&
              (listing.soldQuantity > 0 || listing.status == 'Sold'),
        )
        .length;

    final int totalViews =
        listings.fold<int>(
      0,
      (
        total,
        listing,
      ) =>
          total + listing.views,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20,
        10,
        20,
        0,
      ),
      child: AnimatedBuilder(
        animation: _floatAnimation,
        builder: (
          context,
          child,
        ) {
          return Transform.translate(
            offset: Offset(
              0,
              _floatAnimation.value,
            ),
            child: child,
          );
        },
        child: Container(
          width: double.infinity,
          padding:
              const EdgeInsets.fromLTRB(
            20,
            20,
            20,
            18,
          ),
          decoration: BoxDecoration(
            color: _heroPanel,
            borderRadius:
                BorderRadius.circular(
              29,
            ),
            boxShadow: [
              BoxShadow(
                color: _heroShadow,
                blurRadius: 28,
                offset:
                    const Offset(0, 12),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -28,
                top: -32,
                child: Icon(
                  Icons.eco_outlined,
                  size: 140,
                  color:
                      Colors.white.withValues(
                    alpha: 0.055,
                  ),
                ),
              ),
              Positioned(
                right: 38,
                bottom: -35,
                child: Container(
                  width: 78,
                  height: 78,
                  decoration:
                      BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        _heroAccent.withValues(
                      alpha: 0.07,
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  Row(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Container(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                horizontal:
                                    10,
                                vertical: 5,
                              ),
                              decoration:
                                  BoxDecoration(
                                color: _heroInk
                                    .withValues(
                                  alpha:
                                      0.12,
                                ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  30,
                                ),
                                border:
                                    Border.all(
                                  color: Colors
                                      .white
                                      .withValues(
                                    alpha:
                                        0.08,
                                  ),
                                ),
                              ),
                              child:
                                  Text(
                                (AppLanguage.isBangla ? 'বিক্রেতার ড্যাশবোর্ড' : 'SELLER DASHBOARD'),
                                style:
                                    TextStyle(
                                  fontSize: 8,
                                  letterSpacing:
                                      1.15,
                                  fontWeight:
                                      FontWeight
                                          .w700,
                                  color:
                                      _heroMuted,
                                ),
                              ),
                            ),
                            const SizedBox(
                              height: 13,
                            ),
                             Text(
                              'Your materials,\nyour impact.',
                              style:
                                  TextStyle(
                                fontSize: 25,
                                height: 1.04,
                                fontWeight:
                                    FontWeight
                                        .w800,
                                color:
                                    _heroInk,
                              ),
                            ),
                            const SizedBox(
                              height: 8,
                            ),
                            Text(
                              (AppLanguage.isBangla ? 'মার্কেটপ্লেসে প্রকাশিত উপকরণগুলো পরিচালনা করুন।' : 'Manage what you have shared with the circular marketplace.'),
                              style:
                                  TextStyle(
                                fontSize:
                                    10.5,
                                height: 1.45,
                                color: _heroMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(
                        width: 15,
                      ),
                      Container(
                        width: 72,
                        height: 72,
                        decoration:
                            BoxDecoration(
                          color: _heroInk
                              .withValues(
                            alpha: 0.11,
                          ),
                          shape:
                              BoxShape.circle,
                          border:
                              Border.all(
                            color: Colors
                                .white
                                .withValues(
                              alpha: 0.10,
                            ),
                          ),
                        ),
                        child:
                             Icon(
                          Icons
                              .recycling_rounded,
                          size: 32,
                          color:
                              _heroAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(
                    height: 21,
                  ),
                  Container(
                    padding:
                        const EdgeInsets
                            .symmetric(
                      vertical: 13,
                      horizontal: 6,
                    ),
                    decoration:
                        BoxDecoration(
                      color: _heroInk
                          .withValues(
                        alpha: 0.10,
                      ),
                      borderRadius:
                          BorderRadius
                              .circular(
                        19,
                      ),
                      border:
                          Border.all(
                        color: Colors.white
                            .withValues(
                          alpha: 0.08,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child:
                              _buildHeroStat(
                            '$activeCount',
                            'Active',
                            Icons
                                .bolt_rounded,
                          ),
                        ),
                        _heroDivider(),
                        Expanded(
                          child:
                              _buildHeroStat(
                            '$soldCount',
                            'Sold',
                            Icons
                                .check_circle_outline_rounded,
                          ),
                        ),
                        _heroDivider(),
                        Expanded(
                          child:
                              _buildHeroStat(
                            '$totalViews',
                            'Views',
                            Icons
                                .visibility_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroStat(
    String value,
    String label,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(
          icon,
          size: 15,
          color: _heroAccent,
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _heroInk,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 8.5,
            color: _heroMuted,
          ),
        ),
      ],
    );
  }

  Widget _heroDivider() {
    return Container(
      width: 1,
      height: 39,
      color: Colors.white.withValues(
        alpha: 0.13,
      ),
    );
  }
    // ─────────────────────────────────────────────────────────────
  // FILTER AREA
  // ─────────────────────────────────────────────────────────────

  Widget _buildFilterArea(
    List<_MyListing> listings,
    int visibleCount,
  ) {
    final int activeCount = listings
        .where(
          (listing) => listing.status == 'Active',
        )
        .length;

    final int soldCount = listings
        .where(
          (listing) => listing.rawStatus != 'inactive' &&
              (listing.soldQuantity > 0 || listing.status == 'Sold'),
        )
        .length;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      (AppLanguage.isBangla ? 'প্রকাশিত উপকরণ' : 'Published materials'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _deepOlive,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      (AppLanguage.isBangla ? 'অবস্থা পরিচালনা করুন বা তালিকার বিস্তারিত দেখুন' : 'Manage status or open listing details'),
                      style: TextStyle(
                        fontSize: 9.5,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: _paleOlive,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: _softOlive,
                  ),
                ),
                child: Text(
                  (AppLanguage.isBangla ? '$visibleCountটি দেখানো হচ্ছে' : '$visibleCount shown'),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            height: 41,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              children: [
                _buildFilterButton(
                  'All',
                  listings.length,
                ),
                const SizedBox(width: 8),
                _buildFilterButton(
                  'Active',
                  activeCount,
                ),
                const SizedBox(width: 8),
                _buildFilterButton(
                  'Sold',
                  soldCount,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton(
    String label,
    int count,
  ) {
    final bool selected =
        selectedFilter == label;

    return _PressableScale(
      onTap: () {
        setState(() {
          selectedFilter = label;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(
          milliseconds: 240,
        ),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: selected
              ? _olive
              : _surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected
                ? _olive
                : _border,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: _olive.withValues(
                      alpha: 0.15,
                    ),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected
                    ? FontWeight.w700
                    : FontWeight.w600,
                color: selected
                    ? _surface
                    : _mutedText,
              ),
            ),
            const SizedBox(width: 7),
            AnimatedContainer(
              duration: const Duration(
                milliseconds: 240,
              ),
              constraints: const BoxConstraints(
                minWidth: 21,
              ),
              height: 21,
              padding: const EdgeInsets.symmetric(
                horizontal: 5,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? _surface.withValues(
                        alpha: 0.16,
                      )
                    : _paleOlive,
                borderRadius:
                    BorderRadius.circular(20),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? _surface
                      : _olive,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // ANIMATED LISTING CARD
  // ─────────────────────────────────────────────────────────────

  Widget _animatedListingCard(
    _MyListing listing,
    int index,
  ) {
    final double start =
        (0.20 + (index * 0.045))
            .clamp(0.20, 0.68);

    final Animation<double> cardAnimation =
        CurvedAnimation(
      parent: _entranceController,
      curve: Interval(
        start,
        1.0,
        curve: Curves.easeOutCubic,
      ),
    );

    return FadeTransition(
      opacity: cardAnimation,
      child: AnimatedBuilder(
        animation: cardAnimation,
        child: _buildListingCard(
          listing,
        ),
        builder: (
          context,
          child,
        ) {
          return Transform.translate(
            offset: Offset(
              0,
              20 *
                  (1 -
                      cardAnimation.value),
            ),
            child: child,
          );
        },
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // LISTING CARD
  // ─────────────────────────────────────────────────────────────

  Widget _buildListingCard(
    _MyListing listing,
  ) {
    final bool isSold =
        listing.status == 'Sold';

    return _PressableScale(
      onTap: () {
        _openListing(listing);
      },
      pressedScale: 0.985,
      child: Container(
        height: 184,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: _border,
          ),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.055,
              ),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            _buildListingImage(
              listing,
              isSold: isSold,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 3,
                ),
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
                              letterSpacing: 1.05,
                              fontWeight:
                                  FontWeight.w700,
                              color: _olive,
                            ),
                          ),
                        ),
                        _PressableScale(
                          onTap: () {
                            _showListingOptions(
                              listing,
                            );
                          },
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration:
                                 BoxDecoration(
                              color: _paleOlive,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons
                                  .more_horiz_rounded,
                              size: 19,
                              color: _deepOlive,
                            ),
                          ),
                        ),
                      ],
                    ),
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
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _buildStatusBadge(
                          listing.status,
                        ),
                        if (listing.negotiable) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding:
                                const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _sand.withValues(
                                alpha: 0.72,
                              ),
                              borderRadius:
                                  BorderRadius.circular(
                                20,
                              ),
                            ),
                            child: Text(
                              (AppLanguage.isBangla ? 'আলোচনাসাপেক্ষ' : 'Flexible'),
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight:
                                    FontWeight.w700,
                                color: AppAppearance.color(0xFF79633F),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                         Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: _mutedText,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text.raw(
                            listing.location,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              color: _mutedText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                         Icon(
                          Icons.visibility_outlined,
                          size: 12,
                          color: _mutedText,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${listing.views}',
                          style: TextStyle(
                            fontSize: 9,
                            color: _mutedText,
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
                          child: Text(
                            selectedFilter == 'Sold'
                                ? 'Sold: ${_formatNumber(listing.soldQuantity)} ${listing.unit}'
                                : listing.rawStatus == 'sold_out'
                                    ? 'Available: 0 ${listing.unit} · Sold out'
                                    : 'Available: ${_formatNumber(listing.quantity)} ${listing.unit}',
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight:
                                  FontWeight.w500,
                              color: _mutedText,
                            ),
                          ),
                        ),
                        Text(
                          '৳${_formatNumber(listing.price)} / ${listing.unit}',
                          style: TextStyle(
                            fontSize: 17,
                            height: 1,
                            fontWeight:
                                FontWeight.w800,
                            color: _olive,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      selectedFilter == 'Sold'
                          ? 'Available: ${_formatNumber(listing.quantity)} ${listing.unit}  ·  Listed: ${_formatNumber(listing.initialQuantity)} ${listing.unit}'
                          : 'Sold: ${_formatNumber(listing.soldQuantity)} ${listing.unit}  ·  Listed: ${_formatNumber(listing.initialQuantity)} ${listing.unit}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: _olive,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // LISTING IMAGE
  // ─────────────────────────────────────────────────────────────

  Widget _buildListingImage(
    _MyListing listing, {
    required bool isSold,
  }) {
    if (listing.imageUrls.isEmpty ||
        listing.imageUrls.first.trim().isEmpty) {
      return _buildListingImageFallback(
        listing.category,
        isSold: isSold,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(19),
      child: SizedBox(
        width: 112,
        height: 144,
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
                  isSold: isSold,
                  width: 112,
                  height: 144,
                );
              },
              errorBuilder: (
                context,
                error,
                stackTrace,
              ) {
                return _buildListingImageFallback(
                  listing.category,
                  isSold: isSold,
                  width: 112,
                  height: 144,
                );
              },
            ),

            if (isSold)
              Container(
                color: _deepOlive.withValues(
                  alpha: 0.36,
                ),
              ),

            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                width: 29,
                height: 29,
                decoration: BoxDecoration(
                  color: _surface.withValues(
                    alpha: 0.94,
                  ),
                  borderRadius:
                      BorderRadius.circular(9),
                  boxShadow: [
                    BoxShadow(
                      color: _deepOlive.withValues(
                        alpha: 0.08,
                      ),
                      blurRadius: 8,
                      offset:
                          const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  _categoryIcon(
                    listing.category,
                  ),
                  size: 14,
                  color: isSold
                      ? _mutedText
                      : _olive,
                ),
              ),
            ),

            if (isSold)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _surface.withValues(
                      alpha: 0.94,
                    ),
                    borderRadius:
                        BorderRadius.circular(
                      20,
                    ),
                  ),
                  child: Text(
                    (AppLanguage.isBangla ? 'বিক্রি হয়েছে' : 'SOLD'),
                    style: TextStyle(
                      fontSize: 7.5,
                      letterSpacing: 0.8,
                      fontWeight:
                          FontWeight.w800,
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
    required bool isSold,
    double width = 112,
    double height = 144,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isSold
            ? _surfaceDark
            : _categoryColor(
                category,
              ),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: -22,
            bottom: -19,
            child: Icon(
              Icons.eco_outlined,
              size: 88,
              color: _olive.withValues(
                alpha:
                    isSold ? 0.035 : 0.075,
              ),
            ),
          ),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: _surface.withValues(
                alpha: 0.78,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _categoryIcon(category),
              size: 27,
              color: isSold
                  ? _mutedText
                  : _olive,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // MINI LISTING IMAGE
  // ─────────────────────────────────────────────────────────────

  Widget _miniListingImage(
    _MyListing listing,
  ) {
    if (listing.imageUrls.isNotEmpty &&
        listing.imageUrls.first
            .trim()
            .isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          listing.imageUrls.first,
          width: 59,
          height: 59,
          fit: BoxFit.cover,
          errorBuilder: (
            context,
            error,
            stackTrace,
          ) {
            return _miniImageFallback(
              listing.category,
            );
          },
        ),
      );
    }

    return _miniImageFallback(
      listing.category,
    );
  }

  Widget _miniImageFallback(
    String category,
  ) {
    return Container(
      width: 59,
      height: 59,
      decoration: BoxDecoration(
        color: _categoryColor(category),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        _categoryIcon(category),
        color: _olive,
        size: 25,
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // STATUS BADGE
  // ─────────────────────────────────────────────────────────────

  Widget _buildStatusBadge(
    String status,
  ) {
    final bool isSold =
        status == 'Sold';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: isSold
            ? _surfaceDark
            : _softOlive,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: isSold
                  ? _mutedText
                  : _olive,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: isSold
                  ? _mutedText
                  : _olive,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // EMPTY STATE
  // ─────────────────────────────────────────────────────────────

  Widget _buildEmptyState(
    bool hasNoListingsAtAll,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(35),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _floatAnimation,
              builder: (
                context,
                child,
              ) {
                return Transform.translate(
                  offset: Offset(
                    0,
                    _floatAnimation.value,
                  ),
                  child: child,
                );
              },
              child: Container(
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                  color: _softOlive,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _border,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _deepOlive.withValues(
                        alpha: 0.07,
                      ),
                      blurRadius: 22,
                      offset:
                          const Offset(0, 9),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                     Icon(
                      Icons.inventory_2_outlined,
                      size: 44,
                      color: _olive,
                    ),
                    Positioned(
                      right: 17,
                      bottom: 17,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration:
                             BoxDecoration(
                          color: _background,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.eco_outlined,
                          size: 17,
                          color: _olive,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              hasNoListingsAtAll
                  ? (AppLanguage.isBangla ? 'এখনো কোনো তালিকা নেই' : 'No listings yet')
                  : (AppLanguage.isBangla ? 'এই অবস্থায় কোনো তালিকা নেই' : 'No $selectedFilter listings'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: _deepOlive,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasNoListingsAtAll
                  ? (AppLanguage.isBangla ? 'বিক্রির জন্য প্রকাশিত উপকরণগুলো এখানে দেখা যাবে।' : 'Materials you publish for sale will appear here.')
                  : (AppLanguage.isBangla ? 'এই অবস্থায় আপনার কোনো উপকরণের তালিকা নেই।' : 'You currently have no listings with this status.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.55,
                color: _mutedText,
              ),
            ),
            if (!hasNoListingsAtAll) ...[
              const SizedBox(height: 18),
              _PressableScale(
                onTap: () {
                  setState(() {
                    selectedFilter = 'All';
                  });
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius:
                        BorderRadius.circular(
                      15,
                    ),
                    border: Border.all(
                      color: _olive,
                    ),
                  ),
                  child: Row(
                    mainAxisSize:
                        MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.restart_alt_rounded,
                        size: 17,
                        color: _olive,
                      ),
                      SizedBox(width: 7),
                      Text(
                        (AppLanguage.isBangla ? 'সব দেখুন' : 'Show all'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              FontWeight.w700,
                          color: _olive,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // ERROR STATE
  // ─────────────────────────────────────────────────────────────

  Widget _buildErrorState(
    Object? error,
  ) {
    String message =
        'Unable to load your listings.';

    if (error is FirebaseException &&
        error.code == 'permission-denied') {
      message =
          'This action is not permitted. Make sure your student verification is approved, then try again.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(27),
            border: Border.all(
              color: _border,
            ),
            boxShadow: [
              BoxShadow(
                color: _deepOlive.withValues(
                  alpha: 0.055,
                ),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: _sand,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cloud_off_outlined,
                  size: 31,
                  color: AppAppearance.color(0xFF79633F),
                ),
              ),
              const SizedBox(height: 17),
              Text(
                (AppLanguage.isBangla ? 'তালিকা লোড করা যাচ্ছে না' : 'Unable to load listings'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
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
                  color: _mutedText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
    // ─────────────────────────────────────────────────────────────
  // OPTION TILE
  // ─────────────────────────────────────────────────────────────

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 9,
      ),
      child: _PressableScale(
        onTap: onTap,
        pressedScale: 0.985,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: danger
                  ? AppAppearance.color(0xFFE9C8C1)
                  : _border,
            ),
            boxShadow: [
              BoxShadow(
                color: _deepOlive.withValues(
                  alpha: 0.035,
                ),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: danger
                      ? _dangerSoft
                      : _paleOlive,
                  borderRadius:
                      BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: danger
                      ? _danger
                      : _olive,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            FontWeight.w700,
                        color: danger
                            ? _danger
                            : _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 9.5,
                        height: 1.35,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: danger
                    ? _danger
                    : _mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // CATEGORY ICONS
  // ─────────────────────────────────────────────────────────────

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

  // ─────────────────────────────────────────────────────────────
  // CATEGORY COLORS
  // ─────────────────────────────────────────────────────────────

  Color _categoryColor(
    String category,
  ) {
    switch (category.toLowerCase()) {
      case 'plastic':
        return AppAppearance.color(0xFFD9D7C4);

      case 'paper':
        return AppAppearance.color(0xFFEADFC9);

      case 'metal':
        return AppAppearance.color(0xFFDED9CF);

      case 'glass':
        return AppAppearance.color(0xFFD8DFD5);

      case 'e-waste':
        return AppAppearance.color(0xFFDDD7D4);

      case 'textile':
        return AppAppearance.color(0xFFE4D4C6);

      case 'organic':
        return AppAppearance.color(0xFFDDE0C8);

      case 'industrial':
        return AppAppearance.color(0xFFE0D9CD);

      default:
        return _softOlive;
    }
  }

  // ─────────────────────────────────────────────────────────────
  // NUMBER FORMAT
  // ─────────────────────────────────────────────────────────────

  String _formatNumber(
    double value,
  ) {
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

// ─────────────────────────────────────────────────────────────
// PRESS / TAP ANIMATION
// ─────────────────────────────────────────────────────────────

class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double pressedScale;

  const _PressableScale({
    required this.child,
    required this.onTap,
    this.pressedScale = 0.96,
  });

  @override
  State<_PressableScale> createState() =>
      _PressableScaleState();
}

class _PressableScaleState
    extends State<_PressableScale> {
  bool _pressed = false;

  void _setPressed(
    bool value,
  ) {
    if (!mounted) return;

    setState(() {
      _pressed = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        _setPressed(true);
      },
      onTapCancel: () {
        _setPressed(false);
      },
      onTapUp: (_) {
        _setPressed(false);
      },
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed
            ? widget.pressedScale
            : 1,
        duration: const Duration(
          milliseconds: 130,
        ),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// LOGGED OUT STATE
// ─────────────────────────────────────────────────────────────

class _LoggedOutState
    extends StatelessWidget {
  const _LoggedOutState();

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(35),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 108,
              height: 108,
              decoration: BoxDecoration(
                color: AppAppearance.color(0xFFD9D7C4),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppAppearance.color(0xFFDCD1C1),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(
                      0x0C343A2B,
                    ),
                    blurRadius: 22,
                    offset: Offset(
                      0,
                      9,
                    ),
                  ),
                ],
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: 45,
                color: AppAppearance.color(0xFF596047),
              ),
            ),
            const SizedBox(height: 21),
            Text(
              (AppLanguage.isBangla ? 'তালিকা পরিচালনা করতে লগইন করুন' : 'Log in to manage listings'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: AppAppearance.color(0xFF343A2B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              (AppLanguage.isBangla ? 'Wastealth-এ প্রকাশিত উপকরণগুলো এখানে দেখা যাবে।' : 'Materials you publish to Wastealth will appear here.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.55,
                color: AppAppearance.color(0xFF777468),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// LOADING STATE
// ─────────────────────────────────────────────────────────────

class _ListingsLoadingState
    extends StatefulWidget {
  const _ListingsLoadingState();

  @override
  State<_ListingsLoadingState> createState() =>
      _ListingsLoadingStateState();
}

class _ListingsLoadingStateState
    extends State<_ListingsLoadingState>
    with SingleTickerProviderStateMixin {
  late final AnimationController
      _controller;

  late final Animation<double>
      _pulse;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(
        milliseconds: 1100,
      ),
    );

    _pulse = Tween<double>(
      begin: 0.45,
      end: 0.82,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _controller.repeat(
      reverse: true,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return AnimatedBuilder(
      animation: _pulse,
      builder: (
        context,
        child,
      ) {
        return Opacity(
          opacity: _pulse.value,
          child: child,
        );
      },
      child: ListView.separated(
        physics:
            const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          20,
          18,
          20,
          30,
        ),
        itemCount: 4,
        separatorBuilder: (
          _,
          _,
        ) {
          return const SizedBox(
            height: 13,
          );
        },
        itemBuilder: (
          context,
          index,
        ) {
          return Container(
            height: 164,
            padding:
                const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppAppearance.color(0xFFF8F2E8),
              borderRadius:
                  BorderRadius.circular(25),
              border: Border.all(
                color: AppAppearance.color(0xFFDCD1C1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 112,
                  height: 144,
                  decoration: BoxDecoration(
                    color: AppAppearance.color(0xFFE8E4D5),
                    borderRadius:
                        BorderRadius.circular(
                      19,
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment
                            .center,
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      _loadingBar(
                        65,
                        8,
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                      _loadingBar(
                        double.infinity,
                        13,
                      ),
                      const SizedBox(
                        height: 7,
                      ),
                      _loadingBar(
                        125,
                        13,
                      ),
                      const SizedBox(
                        height: 17,
                      ),
                      _loadingBar(
                        90,
                        9,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static Widget _loadingBar(
    double width,
    double height,
  ) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppAppearance.color(0xFFE2DDCF),
        borderRadius:
            BorderRadius.circular(20),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// FIRESTORE LISTING MODEL
// ─────────────────────────────────────────────────────────────

class _MyListing {
  final String id;
  final String title;
  final String category;
  final double quantity;
  final double initialQuantity;
  final String unit;

  double get soldQuantity =>
      (initialQuantity - quantity).clamp(0.0, double.infinity).toDouble();
  final double price;
  final String location;
  final int views;
  final String status;
  final String rawStatus;
  final Object? updatedAt;
  final Timestamp? createdAt;
  final List<String> imageUrls;

  final String sellerName;
  final String condition;
  final bool negotiable;

  const _MyListing({
    required this.id,
    required this.title,
    required this.category,
    required this.quantity,
    required this.initialQuantity,
    required this.unit,
    required this.price,
    required this.location,
    required this.views,
    required this.status,
    required this.rawStatus,
    required this.updatedAt,
    required this.createdAt,
    required this.imageUrls,
    required this.sellerName,
    required this.condition,
    required this.negotiable,
  });

  factory _MyListing.fromDocument(
    QueryDocumentSnapshot<
            Map<String, dynamic>>
        document,
  ) {
    final Map<String, dynamic> data =
        document.data();

    final num quantityValue =
        data['availableQuantity'] is num
            ? data['availableQuantity'] as num
            : data['quantity'] is num
                ? data['quantity'] as num
                : 0;

    final num initialValue = data['initialQuantity'] is num
        ? data['initialQuantity'] as num
        : data['quantity'] is num
            ? data['quantity'] as num
            : quantityValue;

    final num priceValue =
        data['price'] is num
            ? data['price'] as num
            : 0;

    final num viewsValue =
        data['views'] is num
            ? data['views'] as num
            : 0;

    final String rawStatus =
        (data['status'] ?? 'active')
            .toString()
            .toLowerCase();

    return _MyListing(
      id: document.id,
      title:
          (data['title'] ??
                  'Untitled Material')
              .toString(),
      category:
          (data['category'] ?? 'Other')
              .toString(),
      quantity:
          quantityValue.toDouble(),
      initialQuantity: initialValue.toDouble(),
      unit:
          (data['unit'] ?? 'kg')
              .toString(),
      price:
          (data['priceType'] == 'unit' ? priceValue.toDouble() : priceValue.toDouble() / ((data['initialQuantity'] ?? data['quantity']) is num && (data['initialQuantity'] ?? data['quantity']) > 0 ? (data['initialQuantity'] ?? data['quantity']) : 1)),
      location:
          (data['location'] ??
                  'Location not provided')
              .toString(),
      views:
          viewsValue.toInt(),
      status: rawStatus == 'sold' || rawStatus == 'sold_out'
          ? 'Sold'
          : rawStatus == 'inactive'
              ? 'Inactive'
              : 'Active',
      rawStatus: rawStatus,
      updatedAt: data['updatedAt'],
      createdAt:
          data['createdAt'] is Timestamp
              ? data['createdAt']
                  as Timestamp
              : null,
      imageUrls:
          _toStringList(
        data['imageUrls'],
      ),
      sellerName:
          (data['sellerName'] ??
                  'Seller')
              .toString(),
      condition:
          (data['condition'] ??
                  'Not specified')
              .toString(),
      negotiable:
          data['negotiable'] == true,
    );
  }

  static List<String> _toStringList(
    dynamic value,
  ) {
    if (value is! List) {
      return <String>[];
    }

    return value
        .map(
          (item) =>
              item?.toString().trim() ??
              '',
        )
        .where(
          (url) => url.isNotEmpty,
        )
        .toList();
  }
}