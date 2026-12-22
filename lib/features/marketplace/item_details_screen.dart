// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../safety/safety_screen.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/release/favorite_mutation.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/localization/ui_translations.dart';
import '../../core/localization/app_language.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

import '../chat/chat_screen.dart';
import '../checkout/checkout_screen.dart';
import '../cart/cart_screen.dart';
import '../profile/public_profile_screen.dart';
import '../discovery/discovery_screen.dart' show PriceWatchButton;

class ItemDetailsScreen extends StatefulWidget {
  final String? listingId;
  final String title;
  final String category;
  final String quantity;
  final int price;
  final String location;
  final String seller;
  final String condition;
  final bool negotiable;

  const ItemDetailsScreen({
    super.key,
    this.listingId,
    required this.title,
    required this.category,
    required this.quantity,
    required this.price,
    required this.location,
    required this.seller,
    required this.condition,
    required this.negotiable,
  });

  @override
  State<ItemDetailsScreen> createState() =>
      _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen>
    with TickerProviderStateMixin {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _gold => AppAppearance.color(0xFFC5A56A);
  
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9A5A50);

  bool isFavorite = false;
  Object? _favoriteCreatedAt;
  String? _favoriteConfirmedUid;
  bool isFavoriteLoading = false;
  bool isCheckingFavorite = true;

  List<String> imageUrls = <String>[];
  bool isLoadingImages = true;
  int selectedImageIndex = 0;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _stockSubscription;
  double? _liveAvailableQuantity;
  String? _liveUnit;

  bool get _isOutOfStock => _liveAvailableQuantity != null && _liveAvailableQuantity! <= 0;

  String get _outOfStockMessage => AppLanguage.isBangla
      ? 'দুঃখিত, এই পণ্যটির স্টক শেষ। বর্তমানে কার্টে যোগ করা যাবে না।'
      : 'Sorry, this product is out of stock and cannot be added to cart.';

  String get _outOfStockLabel => AppLanguage.isBangla ? 'স্টক শেষ' : 'Out of Stock';

  String get _displayQuantity {
    final double? available = _liveAvailableQuantity;
    if (available == null) return widget.quantity;
    final String unit = _liveUnit ?? _parseQuantity(widget.quantity).unit;
    final String number = available == available.roundToDouble()
        ? available.toInt().toString()
        : available.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return '$number $unit';
  }


  String get _quantityLabel {
    final raw = _displayQuantity;
    if (!AppLanguage.isBangla) return raw;
    final parts = raw.trim().split(RegExp(r'\s+'));
    return [
      UiTranslations.digits(parts.first),
      if (parts.length > 1) UiTranslations.translate(parts.skip(1).join(' ')),
    ].join(' ');
  }

  String? sellerId;
  double sellerRating = 0;
  int sellerReviewCount = 0;
  bool isLoadingSellerData = true;

  late final AnimationController _entranceController;
  late final AnimationController _floatController;
  late final Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    _floatAnimation = Tween<double>(
      begin: -2,
      end: 2,
    ).animate(
      CurvedAnimation(
        parent: _floatController,
        curve: Curves.easeInOut,
      ),
    );

    _checkFavoriteStatus();
    _loadListingImages();
    _loadSellerData();
    final String? listingId = _validListingId;
    if (listingId != null) {
      _stockSubscription = FirebaseFirestore.instance
          .collection('listings')
          .doc(listingId)
          .snapshots()
          .listen((snapshot) {
        if (!mounted || !snapshot.exists) return;
        final data = snapshot.data();
        final raw = data?['availableQuantity'] ?? data?['quantity'];
        final double? available = raw is num
            ? raw.toDouble()
            : double.tryParse(raw?.toString() ?? '');
        if (available == null) return;
        setState(() {
          _liveAvailableQuantity = available < 0 ? 0 : available;
          _liveUnit = data?['unit']?.toString();
        });
      });
    }


    _entranceController.forward();
    _floatController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _stockSubscription?.cancel();
    _entranceController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  String? get _validListingId {
    final String id = widget.listingId?.trim() ?? '';

    if (id.isEmpty) {
      return null;
    }

    return id;
  }

  Route<T> _smoothRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 430),
      reverseTransitionDuration: const Duration(milliseconds: 350),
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

        final Animation<Offset> slide = Tween<Offset>(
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
    );
  }

  Widget _reveal(
    Widget child, {
    required double begin,
    required double end,
    double y = 18,
  }) {
    final Animation<double> animation = CurvedAnimation(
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
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(
              0,
              y * (1 - animation.value),
            ),
            child: child,
          );
        },
      ),
    );
  }

  Widget _floating(Widget child) {
    return AnimatedBuilder(
      animation: _floatAnimation,
      child: child,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatAnimation.value),
          child: child,
        );
      },
    );
  }

  String _favoriteDocumentId(
    String uid,
    String listingId,
  ) {
    return '${uid}_$listingId';
  }

  Future<void> _loadListingImages() async {
    final String? listingId = _validListingId;

    if (listingId == null) {
      if (mounted) {
        setState(() {
          imageUrls = <String>[];
          isLoadingImages = false;
        });
      }
      return;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>> document =
          await FirebaseFirestore.instance
              .collection('listings')
              .doc(listingId)
              .get();

      if (!mounted) return;

      final dynamic rawImages =
          document.data()?['imageUrls'];

      final List<String> loadedImages =
          rawImages is List
              ? rawImages
                  .map(
                    (item) =>
                        item?.toString().trim() ?? '',
                  )
                  .where(
                    (url) => url.isNotEmpty,
                  )
                  .toList()
              : <String>[];

      setState(() {
        imageUrls = loadedImages;
        selectedImageIndex = 0;
        isLoadingImages = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        imageUrls = <String>[];
        isLoadingImages = false;
      });
    }
  }

  Future<void> _loadSellerData() async {
    final String? listingId = _validListingId;

    if (listingId == null) {
      if (mounted) {
        setState(() {
          sellerId = null;
          sellerRating = 0;
          sellerReviewCount = 0;
          isLoadingSellerData = false;
        });
      }
      return;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>>
          listingSnapshot =
          await FirebaseFirestore.instance
              .collection('listings')
              .doc(listingId)
              .get();

      if (!listingSnapshot.exists) {
        if (mounted) {
          setState(() {
            sellerId = null;
            sellerRating = 0;
            sellerReviewCount = 0;
            isLoadingSellerData = false;
          });
        }
        return;
      }

      final String loadedSellerId =
          (listingSnapshot.data()?['sellerId'] ?? '')
              .toString()
              .trim();

      if (loadedSellerId.isEmpty) {
        if (mounted) {
          setState(() {
            sellerId = null;
            sellerRating = 0;
            sellerReviewCount = 0;
            isLoadingSellerData = false;
          });
        }
        return;
      }

      final QuerySnapshot<Map<String, dynamic>>
          reviewSnapshot =
          await FirebaseFirestore.instance
              .collection('reviews')
              .where(
                'reviewedUserId',
                isEqualTo: loadedSellerId,
              )
              .get();

      double totalRating = 0;
      int validReviewCount = 0;

      for (final document in reviewSnapshot.docs) {
        final dynamic rawRating =
            document.data()['rating'];

        final double? rating = rawRating is num
            ? rawRating.toDouble()
            : double.tryParse(
                rawRating?.toString() ?? '',
              );

        if (rating != null &&
            rating >= 1 &&
            rating <= 5) {
          totalRating += rating;
          validReviewCount++;
        }
      }

      if (!mounted) return;

      setState(() {
        sellerId = loadedSellerId;
        sellerReviewCount = validReviewCount;
        sellerRating = validReviewCount == 0
            ? 0
            : totalRating / validReviewCount;
        isLoadingSellerData = false;
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() {
        sellerRating = 0;
        sellerReviewCount = 0;
        isLoadingSellerData = false;
      });

      if (e.code == 'permission-denied') {
        _showMessage(
          'Seller reviews need updated Firestore permissions.',
        );
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        sellerRating = 0;
        sellerReviewCount = 0;
        isLoadingSellerData = false;
      });
    }
  }

  Future<void> _checkFavoriteStatus() async {
    _favoriteConfirmedUid = null;
    final User? user =
        FirebaseAuth.instance.currentUser;

    final String? listingId = _validListingId;

    if (user == null || listingId == null) {
      if (mounted) {
        setState(() {
          isFavorite = false;
          isCheckingFavorite = false;
        });
      }
      return;
    }

    try {
      final String favoriteId =
          _favoriteDocumentId(
        user.uid,
        listingId,
      );

      final DocumentSnapshot<Map<String, dynamic>> document =
          await FirebaseFirestore.instance
              .collection('favorites')
              .doc(favoriteId)
              .get(const GetOptions(source: Source.server));

      if (!mounted) return;
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
        setState(() { isFavorite = false; isCheckingFavorite = false; });
        return;
      }
      if (document.metadata.isFromCache || document.metadata.hasPendingWrites) throw StateError('Unconfirmed favorite');
      setState(() {
        _favoriteConfirmedUid = user.uid;
        isFavorite = document.exists;
        _favoriteCreatedAt = document.data()?['createdAt'];
        isCheckingFavorite = false;
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() {
        isCheckingFavorite = false;
      });

      if (e.code == 'permission-denied') {
        _showMessage(
          'Unable to check Favorites. Please check Firestore permissions.',
        );
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        isCheckingFavorite = false;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    if (isFavoriteLoading ||
        isCheckingFavorite) {
      return;
    }

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'Please log in to use Favorites.',
      );
      return;
    }

    final String? listingId = _validListingId;

    if (listingId == null) {
      _showMessage(
        'This material is not connected to a marketplace listing yet.',
      );
      return;
    }

    setState(() {
      isFavoriteLoading = true;
    });

    if (_favoriteConfirmedUid != user.uid) {
      setState(() { isFavoriteLoading = false; isCheckingFavorite = true; });
      await _checkFavoriteStatus();
      return;
    }
    final desired = !isFavorite;
    try {
      final quantityData = _parseQuantity(_displayQuantity);
      await FavoriteMutation.apply(uid: user.uid, listingId: listingId, desired: desired, shownCreatedAt: _favoriteCreatedAt, payload: {
        'title': widget.title, 'category': widget.category,
        'quantity': quantityData.quantity, 'unit': quantityData.unit,
        'price': widget.price, 'location': widget.location, 'sellerName': widget.seller,
        'condition': widget.condition, 'negotiable': widget.negotiable, 'imageUrls': imageUrls,
      });
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      _favoriteConfirmedUid = null;
      await _checkFavoriteStatus();
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      _showMessage(desired ? 'Added to Favorites.' : 'Removed from Favorites.');
    } on FirebaseException catch (e) {
      _favoriteConfirmedUid = null;
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;

      if (e.code == 'permission-denied') {
        _showMessage(
          'You do not have permission to update Favorites.',
        );
      } else {
        _showMessage(
          AppLanguage.isBangla ? 'Unable to update Favorites.' : (e.message ?? 'Unable to update Favorites.'),
        );
      }
    } catch (_) {
      _favoriteConfirmedUid = null;
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;

      _showMessage(
        'Unable to update Favorites. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          isFavoriteLoading = false;
        });
      }
    }
  }

  _QuantityData _parseQuantity(
    String value,
  ) {
    final String cleaned = value.trim();

    if (cleaned.isEmpty) {
      return const _QuantityData(
        quantity: 0,
        unit: 'unit',
      );
    }

    final List<String> parts =
        cleaned.split(RegExp(r'\s+'));

    final double quantity =
        double.tryParse(parts.first) ?? 0;

    String unit = 'unit';

    if (parts.length > 1) {
      unit = parts.sublist(1).join(' ');
    }

    return _QuantityData(
      quantity: quantity,
      unit: unit,
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(UiTranslations.translate(message)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _deepOlive,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }

  Future<void> _openChat() async {
    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'Please log in to chat with the seller.',
      );
      return;
    }

    final String? listingId = _validListingId;

    if (listingId == null) {
      _showMessage(
        'This material is not connected to a marketplace listing yet.',
      );
      return;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>>
          listingSnapshot =
          await FirebaseFirestore.instance
              .collection('listings')
              .doc(listingId)
              .get();

      if (!mounted) return;

      if (!listingSnapshot.exists) {
        _showMessage(
          'This marketplace listing could not be found.',
        );
        return;
      }

      final Map<String, dynamic>? listingData =
          listingSnapshot.data();

      final String resolvedSellerId =
          (listingData?['sellerId'] ?? '')
              .toString()
              .trim();

      final String resolvedSellerName =
          (listingData?['sellerName'] ??
                  widget.seller)
              .toString()
              .trim();

      if (resolvedSellerId.isEmpty) {
        _showMessage(
          'Seller information is unavailable for this listing.',
        );
        return;
      }

      if (resolvedSellerId == user.uid) {
        _showMessage(
          'You cannot start a chat with yourself.',
        );
        return;
      }

      Navigator.push(
        context,
        _smoothRoute(
          ChatScreen(
            sellerName: resolvedSellerName.isEmpty
                ? widget.seller
                : resolvedSellerName,
            itemTitle: widget.title,
            itemPrice: widget.price,
            listingId: listingId,
            otherUserId: resolvedSellerId,
          ),
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      if (e.code == 'permission-denied') {
        _showMessage(
          'Unable to open chat. Please check Firestore permissions.',
        );
      } else {
        _showMessage(
          AppLanguage.isBangla ? 'Unable to open chat.' : (e.message ?? 'Unable to open chat.'),
        );
      }
    } catch (_) {
      if (!mounted) return;

      _showMessage(
        'Unable to open chat. Please try again.',
      );
    }
  }

  Future<void> _openSellerProfile() async {
    String? resolvedSellerId = sellerId;

    if (resolvedSellerId == null ||
        resolvedSellerId.trim().isEmpty) {
      final String? listingId = _validListingId;

      if (listingId == null) {
        _showMessage(
          'Seller profile is unavailable for this listing.',
        );
        return;
      }

      try {
        final DocumentSnapshot<Map<String, dynamic>>
            listingSnapshot =
            await FirebaseFirestore.instance
                .collection('listings')
                .doc(listingId)
                .get();

        resolvedSellerId =
            (listingSnapshot.data()?['sellerId'] ?? '')
                .toString()
                .trim();
      } on FirebaseException catch (e) {
        if (!mounted) return;

        _showMessage(
          AppLanguage.isBangla ? 'Unable to load seller profile.' : (e.message ?? 'Unable to load seller profile.'),
        );
        return;
      } catch (_) {
        if (!mounted) return;

        _showMessage(
          'Unable to load seller profile. Please try again.',
        );
        return;
      }
    }

    if (!mounted) return;

    if (resolvedSellerId.trim().isEmpty) {
      _showMessage(
        'Seller information is unavailable for this listing.',
      );
      return;
    }

    Navigator.push(
      context,
      _smoothRoute(
        PublicProfileScreen(
          userId: resolvedSellerId,
          userName: widget.seller,
        ),
      ),
    );
  }

  Future<void> _addToCart() async {
    final user = FirebaseAuth.instance.currentUser;
    final id = _validListingId;
    if (user == null || id == null) { _showMessage('Log in and open a valid listing.'); return; }
    if (_isOutOfStock) {
      _showMessage(_outOfStockMessage);
      return;
    }
    try {
      final listing = await FirebaseFirestore.instance.collection('listings').doc(id).get();
      final data = listing.data();
      if (data == null) {
        _showMessage(AppLanguage.isBangla ? 'পণ্যটি পাওয়া যাচ্ছে না।' : 'Listing unavailable.');
        return;
      }
      if (data['status'] != 'active') {
        _showMessage(AppLanguage.isBangla ? 'এই পণ্যটি এখন উপলব্ধ নেই।' : 'This listing is unavailable.');
        return;
      }
      if (data['sellerId'] == user.uid) throw StateError('You cannot buy your own listing');
      final stock = (data['availableQuantity'] as num?)?.toDouble() ??
          (data['quantity'] as num?)?.toDouble() ?? 0;
      if (stock <= 0) {
        _showMessage(_outOfStockMessage);
        return;
      }
      final ref = FirebaseFirestore.instance.collection('users').doc(user.uid).collection('cart').doc(id);
      final bool added = await FirebaseFirestore.instance.runTransaction<bool>((tx) async {
        final current = await tx.get(ref);
        // Keep quantity changes exclusively inside the Cart screen.
        if (current.exists) return false;
        tx.set(ref, {
          'listingId': id,
          'quantity': 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return true;
      });
      if (!mounted) return;
      _showMessage(added ? 'Added to cart.' : 'Already in your cart. Open Cart to change quantity.');
    } catch (e) { _showMessage(AppLanguage.isBangla
          ? (e is StateError && e.message == 'You cannot buy your own listing'
              ? 'নিজের পণ্য কেনা যাবে না।' : 'কার্টে পণ্যটি যোগ করা যায়নি।')
          : (e is StateError && e.message == 'You cannot buy your own listing'
              ? 'You cannot buy your own listing.' : 'Could not add to cart. Please try again.')); }
  }

  Future<void> _buyNow() async {
    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'Please log in to buy this material.',
      );
      return;
    }

    final String? listingId = _validListingId;

    if (listingId == null) {
      _showMessage(
        'This material is not connected to a marketplace listing yet.',
      );
      return;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>>
          listingSnapshot =
          await FirebaseFirestore.instance
              .collection('listings')
              .doc(listingId)
              .get();

      if (!mounted) return;

      if (!listingSnapshot.exists ||
          listingSnapshot.data() == null) {
        _showMessage(
          'This marketplace listing could not be found.',
        );
        return;
      }

      final Map<String, dynamic> data =
          listingSnapshot.data()!;

      final String resolvedSellerId =
          (data['sellerId'] ?? '')
              .toString()
              .trim();

      final String resolvedSellerName =
          (data['sellerName'] ??
                  widget.seller)
              .toString()
              .trim();

      final String status =
          (data['status'] ?? 'active')
              .toString()
              .trim()
              .toLowerCase();

      if (resolvedSellerId.isEmpty) {
        _showMessage(
          'Seller information is unavailable.',
        );
        return;
      }

      if (resolvedSellerId == user.uid) {
        _showMessage(
          'You cannot buy your own listing.',
        );
        return;
      }

      final dynamic stockValue = data['availableQuantity'] ?? data['quantity'];
      final double availableStock = stockValue is num ? stockValue.toDouble() : 0;
      if (availableStock <= 0) {
        _showMessage(_outOfStockMessage);
        return;
      }

      if (status != 'active') {
        _showMessage(
          'This listing is no longer available.',
        );
        return;
      }

      _showPurchaseSheet(
        sellerName: resolvedSellerName.isEmpty
            ? widget.seller
            : resolvedSellerName,
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      _showMessage(
        AppLanguage.isBangla ? 'Unable to continue with this purchase.' : (e.message ?? 'Unable to continue with this purchase.'),
      );
    } catch (_) {
      if (!mounted) return;

      _showMessage(
        'Unable to continue with this purchase. Please try again.',
      );
    }
  }

  void _showPurchaseSheet({
    required String sellerName,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor:
          _deepOlive.withValues(alpha: 0.28),
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(
            22,
            11,
            22,
            26,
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
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _softOlive,
                        borderRadius:
                            BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.shopping_bag_outlined,
                        color: _olive,
                      ),
                    ),
                    const SizedBox(width: 12),
                     Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Confirm purchase',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight:
                                  FontWeight.w800,
                              color: _deepOlive,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Review the material before checkout.',
                            style: TextStyle(
                              fontSize: 11,
                              color: _mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: _background,
                    borderRadius:
                        BorderRadius.circular(22),
                    border: Border.all(
                      color: _border,
                    ),
                  ),
                  child: Column(
                    children: [
                      _purchaseRow(
                        'Material',
                        widget.title,
                      ),
                      const SizedBox(height: 13),
                      _purchaseRow(
                        'Quantity',
                        _quantityLabel,
                      ),
                      const SizedBox(height: 13),
                      _purchaseRow(
                        'Seller',
                        sellerName,
                      ),
                       Divider(
                        height: 29,
                        color: _border,
                      ),
                      _purchaseRow(
                        'Price per unit',
                        UiTranslations.digits('৳${widget.price}'),
                        highlight: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(
                        bottomSheetContext,
                      );

                      Navigator.push(
                        context,
                        _smoothRoute(
                          CheckoutScreen(
                            listingId:
                                widget.listingId,
                            itemTitle: widget.title,
                            quantity: _displayQuantity,
                            price: widget.price,
                            sellerName: sellerName,
                            location: widget.location,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 19,
                    ),
                    label: const Text(
                      'Continue to Checkout',
                      style: TextStyle(
                        fontSize: 14,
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor: _background,
      bottomNavigationBar: _buildBottomActions(),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _reveal(
                _buildTopSection(),
                begin: 0.00,
                end: 0.30,
                y: 10,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  22,
                  23,
                  22,
                  125,
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    _reveal(
                      _buildTitleSection(),
                      begin: 0.08,
                      end: 0.40,
                    ),
                    if (_isOutOfStock) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: AppAppearance.color(0xFFF4E3DF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(children: [
                           Icon(Icons.inventory_2_outlined, color: _danger, size: 19),
                          const SizedBox(width: 9),
                          Text(_outOfStockLabel, style: TextStyle(
                            color: _danger, fontWeight: FontWeight.w800, fontSize: 15,
                          )),
                        ]),
                      ),
                    ],
                    if (_validListingId != null && !_isOutOfStock)
                      PriceWatchButton(listingId: _validListingId!),
                    if (_validListingId != null)
                      Align(alignment: Alignment.centerRight, child: SafetyActions(kind: 'listing', target: _validListingId!)),
                    const SizedBox(height: 21),

                    _reveal(
                      _buildQuickInfo(),
                      begin: 0.16,
                      end: 0.47,
                    ),

                    const SizedBox(height: 29),

                    _reveal(
                      _sectionHeading(
                        eyebrow: 'MATERIAL',
                        title: 'About this material',
                      ),
                      begin: 0.23,
                      end: 0.52,
                    ),
                    const SizedBox(height: 11),

                    _reveal(
                      _buildDescription(),
                      begin: 0.29,
                      end: 0.58,
                    ),

                    const SizedBox(height: 29),

                    _reveal(
                      _sectionHeading(
                        eyebrow: 'DETAILS',
                        title: 'Material information',
                      ),
                      begin: 0.35,
                      end: 0.64,
                    ),
                    const SizedBox(height: 12),

                    _reveal(
                      _buildMaterialDetails(),
                      begin: 0.40,
                      end: 0.69,
                    ),

                    const SizedBox(height: 29),

                    _reveal(
                      _sectionHeading(
                        eyebrow: 'SELLER',
                        title: 'Who listed it',
                      ),
                      begin: 0.46,
                      end: 0.73,
                    ),
                    const SizedBox(height: 12),

                    _reveal(
                      _buildSellerCard(),
                      begin: 0.51,
                      end: 0.78,
                    ),

                    const SizedBox(height: 29),

                    _reveal(
                      _sectionHeading(
                        eyebrow: 'LOCATION',
                        title: 'Where it is',
                      ),
                      begin: 0.56,
                      end: 0.82,
                    ),
                    const SizedBox(height: 12),

                    _reveal(
                      _buildLocationCard(),
                      begin: 0.61,
                      end: 0.86,
                    ),

                    const SizedBox(height: 29),

                    _reveal(
                      _sectionHeading(
                        eyebrow: 'EXCHANGE',
                        title: 'Pickup & delivery',
                      ),
                      begin: 0.66,
                      end: 0.89,
                    ),
                    const SizedBox(height: 12),

                    _reveal(
                      _buildDeliveryOptions(),
                      begin: 0.71,
                      end: 0.93,
                    ),

                    const SizedBox(height: 25),

                    _reveal(
                      _buildSafetyNotice(),
                      begin: 0.77,
                      end: 1.00,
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

  Widget _buildTopSection() {
    return Container(
      height: 430,
      margin: const EdgeInsets.fromLTRB(
        12,
        10,
        12,
        0,
      ),
      decoration: BoxDecoration(
        color: _softOlive,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: AppAppearance.color(0xFFCFCCB9),
        ),
        boxShadow: [
          BoxShadow(
            color:
                _deepOlive.withValues(alpha: 0.10),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: _buildImageArea(),
          ),
          Positioned(
            top: 16,
            left: 16,
            child: _circleButton(
              icon: Icons.arrow_back_rounded,
              onPressed: () {
                Navigator.pop(context);
              },
            ),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: _favoriteButton(),
          ),
          Positioned(
            left: 16,
            bottom: 17,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: _deepOlive.withValues(
                  alpha: 0.88,
                ),
                borderRadius:
                    BorderRadius.circular(20),
              ),
              child: Text(
                widget.category,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _surface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageArea() {
    if (isLoadingImages) {
      return Center(
        child: CircularProgressIndicator(
          color: _olive,
        ),
      );
    }

    if (imageUrls.isEmpty) {
      return _buildImageFallback();
    }

    return Stack(
      children: [
        Positioned.fill(
          child: PageView.builder(
            itemCount: imageUrls.length,
            onPageChanged: (index) {
              setState(() {
                selectedImageIndex = index;
              });
            },
            itemBuilder: (context, index) {
              return AnimatedSwitcher(
                duration:
                    const Duration(milliseconds: 300),
                child: Image.network(
                  imageUrls[index],
                  key: ValueKey<String>(
                    imageUrls[index],
                  ),
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.contain,
                  loadingBuilder: (
                    context,
                    child,
                    loadingProgress,
                  ) {
                    if (loadingProgress == null) {
                      return child;
                    }

                    return Center(
                      child: CircularProgressIndicator(
                        color: _olive,
                      ),
                    );
                  },
                  errorBuilder: (
                    context,
                    error,
                    stackTrace,
                  ) {
                    return _buildImageFallback();
                  },
                ),
              );
            },
          ),
        ),
        if (selectedImageIndex >= 0 && selectedImageIndex < imageUrls.length && ItemPhoto.isPublicUrl(imageUrls[selectedImageIndex]))
          Positioned(
            top: 12,
            right: 12,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: AppLanguage.isBangla ? 'পূর্ণস্ক্রিনে ছবি দেখুন' : 'View full photo',
                icon: const Icon(Icons.fullscreen),
                onPressed: () {
                  final url = imageUrls[selectedImageIndex];
                  Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => PublicPhotoViewer(url: url)));
                },
              ),
            ),
          ),
        if (imageUrls.length > 1)
          Positioned(
            right: 16,
            bottom: 17,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: _surface.withValues(
                  alpha: 0.92,
                ),
                borderRadius:
                    BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  imageUrls.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(
                      milliseconds: 230,
                    ),
                    curve: Curves.easeOutCubic,
                    width:
                        selectedImageIndex == index
                            ? 18
                            : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 2,
                    ),
                    decoration: BoxDecoration(
                      color:
                          selectedImageIndex == index
                              ? _olive
                              : AppAppearance.color(0xFFBDB8A8),
                      borderRadius:
                          BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildImageFallback() {
    return Container(
      color: _softOlive,
      child: Center(
        child: _floating(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  color: _surface.withValues(
                    alpha: 0.88,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _border,
                  ),
                ),
                child: Icon(
                  _categoryIcon(widget.category),
                  size: 54,
                  color: _olive,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.category,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _olive,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _favoriteButton() {
    if (isCheckingFavorite ||
        isFavoriteLoading) {
      return Container(
        width: 47,
        height: 47,
        decoration: BoxDecoration(
          color: _surface.withValues(alpha: 0.94),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color:
                  _deepOlive.withValues(alpha: 0.10),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color:
                  isFavorite ? _danger : _olive,
            ),
          ),
        ),
      );
    }

    return _circleButton(
      icon: isFavorite
          ? Icons.favorite_rounded
          : Icons.favorite_border_rounded,
      iconColor:
          isFavorite ? _danger : _deepOlive,
      onPressed: _toggleFavorite,
    );
  }

  Widget _buildTitleSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text.raw(
                widget.title,
                style: TextStyle(
                  fontSize: 27,
                  height: 1.12,
                  fontWeight: FontWeight.w800,
                  color: _deepOlive,
                ),
              ),
            ),
            const SizedBox(width: 15),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: _sand,
                borderRadius:
                    BorderRadius.circular(16),
              ),
              child: Text(
                UiTranslations.digits('৳${widget.price}'),
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: _deepOlive,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
             Icon(
              Icons.location_on_outlined,
              size: 17,
              color: _olive,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text.raw(
                widget.location,
                style: TextStyle(
                  fontSize: 12.5,
                  color: _mutedText,
                ),
              ),
            ),
          ],
        ),
        if (widget.negotiable) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: _paleOlive,
              borderRadius:
                  BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.handshake_outlined,
                  size: 14,
                  color: _olive,
                ),
                SizedBox(width: 5),
                Text(
                  'Price negotiable',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuickInfo() {
    return Row(
      children: [
        Expanded(
          child: _quickInfoCard(
            icon: Icons.scale_outlined,
            label: 'Quantity',
            value: _quantityLabel,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _quickInfoCard(
            icon: Icons.auto_awesome_outlined,
            label: 'Condition',
            value: widget.condition,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _quickInfoCard(
            icon: Icons.category_outlined,
            label: 'Category',
            value: widget.category,
          ),
        ),
      ],
    );
  }

  Widget _quickInfoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      height: 105,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: _border,
        ),
        boxShadow: [
          BoxShadow(
            color:
                _deepOlive.withValues(alpha: 0.045),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Container(
            width: 31,
            height: 31,
            decoration: BoxDecoration(
              color: _paleOlive,
              borderRadius:
                  BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 17,
              color: _olive,
            ),
          ),
          const Spacer(),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: _mutedText,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading({
    required String eyebrow,
    required String title,
  }) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: TextStyle(
            fontSize: 9,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w700,
            color: _olive,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: _deepOlive,
          ),
        ),
      ],
    );
  }

  Widget _buildDescription() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: _border,
        ),
        boxShadow: [
          BoxShadow(
            color:
                _deepOlive.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Text(
        'Reusable material available for recycling or further processing. '
        'Contact the seller if you need additional information about the '
        'material, quantity, quality, pickup or delivery before purchasing.',
        style: TextStyle(
          fontSize: 12,
          height: 1.65,
          color: _mutedText,
        ),
      ),
    );
  }

  Widget _buildMaterialDetails() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _border,
        ),
        boxShadow: [
          BoxShadow(
            color:
                _deepOlive.withValues(alpha: 0.045),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          _detailRow(
            icon: Icons.category_outlined,
            label: 'Category',
            value: widget.category,
          ),
          _detailDivider(),
          _detailRow(
            icon: Icons.scale_outlined,
            label: 'Quantity',
            value: _quantityLabel,
          ),
          _detailDivider(),
          _detailRow(
            icon: Icons.auto_awesome_outlined,
            label: 'Condition',
            value: widget.condition,
          ),
          _detailDivider(),
          _detailRow(
            icon: Icons.payments_outlined,
            label: 'Price per unit',
            value: UiTranslations.digits('৳${widget.price}'),
          ),
          _detailDivider(),
          _detailRow(
            icon: Icons.handshake_outlined,
            label: 'Negotiable',
            value:
                widget.negotiable ? 'Yes' : 'No',
          ),
        ],
      ),
    );
  }

  Widget _detailDivider() {
    return Padding(
      padding: EdgeInsets.only(left: 45),
      child: Divider(
        height: 23,
        color: _border,
      ),
    );
  }

  Widget _detailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _paleOlive,
            borderRadius:
                BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 17,
            color: _olive,
          ),
        ),
        const SizedBox(width: 11),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: _mutedText,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSellerCard() {
    String ratingText;

    if (isLoadingSellerData) {
      ratingText = 'Loading seller feedback...';
    } else if (sellerReviewCount == 0) {
      ratingText = 'No reviews yet';
    } else {
      ratingText = AppLanguage.isBangla
          ? UiTranslations.digits('${sellerRating.toStringAsFixed(1)} • $sellerReviewCountটি পর্যালোচনা')
          : '${sellerRating.toStringAsFixed(1)} • '
          '$sellerReviewCount '
          '${sellerReviewCount == 1 ? 'review' : 'reviews'}';
    }

    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: _openSellerProfile,
        borderRadius: BorderRadius.circular(23),
        splashColor:
            _softOlive.withValues(alpha: 0.45),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(23),
            border: Border.all(
              color: _border,
            ),
            boxShadow: [
              BoxShadow(
                color: _deepOlive.withValues(
                  alpha: 0.045,
                ),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              _floating(
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: _softOlive,
                    borderRadius:
                        BorderRadius.circular(19),
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: _olive,
                    size: 29,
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
                      'MARKETPLACE SELLER',
                      style: TextStyle(
                        fontSize: 8,
                        letterSpacing: 1.1,
                        fontWeight:
                            FontWeight.w700,
                        color: _olive,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text.raw(
                      widget.seller,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight:
                            FontWeight.w800,
                        color: _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        if (!isLoadingSellerData &&
                            sellerReviewCount >
                                0) ...[
                           Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: _gold,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            ratingText,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: _mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: _paleOlive,
                  borderRadius:
                      BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: _olive,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _deepOlive,
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color:
                _deepOlive.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -15,
            bottom: -27,
            child: Icon(
              Icons.eco_outlined,
              size: 95,
              color:
                  _surface.withValues(alpha: 0.05),
            ),
          ),
          Row(
            children: [
              Container(
                width: 49,
                height: 49,
                decoration: BoxDecoration(
                  color: _surface.withValues(
                    alpha: 0.10,
                  ),
                  borderRadius:
                      BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  color: _surface,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                     Text(
                      'MATERIAL LOCATION',
                      style: TextStyle(
                        fontSize: 8,
                        letterSpacing: 1.1,
                        fontWeight:
                            FontWeight.w700,
                        color: _softOlive,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text.raw(
                      widget.location,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.3,
                        fontWeight:
                            FontWeight.w700,
                        color: _surface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryOptions() {
    return Row(
      children: [
        Expanded(
          child: _optionCard(
            icon: Icons.inventory_2_outlined,
            title: 'Buyer Pickup',
            subtitle: 'Arrange with seller',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _optionCard(
            icon: Icons.local_shipping_outlined,
            title: 'Delivery',
            subtitle: 'Confirm at checkout',
          ),
        ),
      ],
    );
  }

  Widget _optionCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      height: 111,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: _border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _paleOlive,
                  borderRadius:
                      BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 17,
                  color: _olive,
                ),
              ),
              const Spacer(),

              // Neutral info icon instead of a fake
              // availability/check indicator.
               Icon(
                Icons.info_outline_rounded,
                size: 17,
                color: _mutedText,
              ),
            ],
          ),
          const Spacer(),
          Text(
            title,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyNotice() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _sand,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppAppearance.color(0xFFD8C3A6),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            size: 22,
            color: AppAppearance.color(0xFF80663D),
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Trade carefully',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Confirm material quality, quantity and collection details with the seller before completing the exchange.',
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.5,
                    color: AppAppearance.color(0xFF74664E),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        18,
        11,
        18,
        11,
      ),
      decoration: BoxDecoration(
        color: _surface.withValues(alpha: 0.98),
        border: Border(
          top: BorderSide(
            color: _border,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color:
                _deepOlive.withValues(alpha: 0.10),
            blurRadius: 22,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _floating(
              SizedBox(
                width: 57,
                height: 55,
                child: OutlinedButton(
                  onPressed: _openChat,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _olive,
                    backgroundColor: _surface,
                    padding: EdgeInsets.zero,
                    side: BorderSide(
                      color: _olive,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(17),
                    ),
                  ),
                  child: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 21,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(width: 48, height: 55, child: OutlinedButton(
              onPressed: _addToCart,
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
              child: const Icon(Icons.add_shopping_cart, size: 21),
            )),
            const SizedBox(width: 8),
            SizedBox(width: 48, height: 55, child: OutlinedButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute<void>(builder: (_) => const CartScreen())),
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
              child: const Icon(Icons.shopping_cart_outlined, size: 21),
            )),
            const SizedBox(width: 8),
            Expanded(
              child: _floating(
                SizedBox(
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _buyNow,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _olive,
                      foregroundColor: _surface,
                      elevation: 0,
                      shadowColor: _deepOlive
                          .withValues(alpha: 0.15),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(17),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.shopping_bag_outlined,
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Buy Now',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: _surface.withValues(
                              alpha: 0.55,
                            ),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          UiTranslations.digits('৳${widget.price}'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _purchaseRow(
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: highlight ? 13 : 11.5,
            color: _mutedText,
            fontWeight: highlight
                ? FontWeight.w600
                : FontWeight.w400,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: highlight ? 19 : 11.5,
              fontWeight: highlight
                  ? FontWeight.w800
                  : FontWeight.w700,
              color:
                  highlight ? _olive : _deepOlive,
            ),
          ),
        ),
      ],
    );
  }

  Widget _circleButton({
    required IconData icon,
    required VoidCallback onPressed,
    Color? iconColor,
  }) {
    iconColor ??= _deepOlive;
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color:
                _deepOlive.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: _surface.withValues(alpha: 0.95),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 47,
            height: 47,
            child: Icon(
              icon,
              color: iconColor,
              size: 22,
            ),
          ),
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
}

class _QuantityData {
  final double quantity;
  final String unit;

  const _QuantityData({
    required this.quantity,
    required this.unit,
  });
}