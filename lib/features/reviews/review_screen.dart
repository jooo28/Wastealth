// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/localization/app_language.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewScreen extends StatefulWidget {
  final String itemTitle;
  final String otherUserName;
  final String orderId;
  final int price;
  final bool reviewingSeller;

  const ReviewScreen({
    super.key,
    this.itemTitle = 'PET Plastic Bottles',
    this.otherUserName = 'Green Collection',
    this.orderId = '#W2W-1024',
    this.price = 420,
    this.reviewingSeller = true,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  static Color get _primaryGreen => AppAppearance.color(0xFF2F6B4F);
  static Color get _darkGreen => AppAppearance.color(0xFF18352A);
  static Color get _lightGreen => AppAppearance.color(0xFFDDEBDD);
  static Color get _background => AppAppearance.color(0xFFF7F5EE);
  static Color get _gold => AppAppearance.color(0xFFE5A93D);
  static Color get _greyText => AppAppearance.color(0xFF6B726D);
  static Color get _danger => AppAppearance.color(0xFFD9534F);

  final TextEditingController _reviewController =
      TextEditingController();

  int _rating = 0;
  bool _isSubmitting = false;
  bool _isChecking = true;
  bool _alreadyReviewed = false;

  String _reviewError = '';

  final List<String> _selectedTags = [];

  final List<String> _availableTags = [
    'Accurate Description',
    'Good Material Quality',
    'Fair Price',
    'Clean Material',
    'Correct Quantity',
    'Good Packaging',
  ];

  @override
  void initState() {
    super.initState();
    _checkExistingReview();
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  String get _ratingText {
    switch (_rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Could Be Better';
      case 3:
        return 'Good';
      case 4:
        return 'Very Good';
      case 5:
        return 'Excellent';
      default:
        return _tr('Tap a star to rate', 'রেটিং দিতে একটি তারকা নির্বাচন করুন');
    }
  }

  String _bnDigits(String s) => s.replaceAllMapped(RegExp(r'[0-9]'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m.group(0)!) ]);
  String _tr(String english, String bangla) => AppLanguage.isBangla ? bangla : english;

  Color get _ratingColor {
    if (_rating == 0) {
      return _greyText;
    }

    if (_rating <= 2) {
      return _danger;
    }

    if (_rating == 3) {
      return AppAppearance.color(0xFF9B7425);
    }

    return _primaryGreen;
  }

  String get _cleanOrderId {
    String value = widget.orderId.trim();

    if (value.startsWith('#W2W-')) {
      value = value.substring(5);
    }

    return value.trim();
  }

  String _reviewDocumentId(
    String orderId,
    String reviewerId,
  ) {
    return '${orderId}_$reviewerId';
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

  Future<void> _checkExistingReview() async {
    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isChecking = false;
        _reviewError =
            'Please log in to write a review.';
      });

      return;
    }

    final String orderId = _cleanOrderId;

    if (orderId.isEmpty) {
      if (!mounted) return;

      setState(() {
        _isChecking = false;
        _reviewError =
            'Order information is missing.';
      });

      return;
    }

    try {
      final orderSnapshot = await FirebaseFirestore.instance
          .collection('orders').doc(orderId).get();
      final order = orderSnapshot.data();
      if (order == null || order['buyerId'] != user.uid ||
          order['sellerId'] == user.uid ||
          order['status'] != 'completed' ||
          (order['listingId'] ?? '').toString().trim().isEmpty) {
        if (!mounted) return;
        setState(() {
          _isChecking = false;
          _reviewError = 'Only the buyer of a completed order can rate its purchased product.';
        });
        return;
      }
      final DocumentReference<Map<String, dynamic>>
          reviewReference =
          FirebaseFirestore.instance
              .collection('reviews')
              .doc(
                _reviewDocumentId(
                  orderId,
                  user.uid,
                ),
              );

      final DocumentSnapshot<Map<String, dynamic>>
          reviewDocument =
          await reviewReference.get();

      if (!mounted) return;

      setState(() {
        _alreadyReviewed =
            reviewDocument.exists;
        _isChecking = false;
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() {
        _isChecking = false;

        if (e.code == 'permission-denied') {
          _reviewError =
              'Firestore permission denied while checking this review.';
        } else {
          _reviewError =
              (AppLanguage.isBangla ? 'Unable to check this review.' : (e.message ?? 'Unable to check this review.'));
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isChecking = false;
        _reviewError =
            'Unable to check this review.';
      });
    }
  }

  void _selectRating(int rating) {
    if (_alreadyReviewed) return;

    setState(() {
      _rating = rating;
    });
  }

  void _toggleTag(String tag) {
    if (_alreadyReviewed) return;

    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  Future<void> _submitReview() async {
    if (_isSubmitting ||
        _alreadyReviewed) {
      return;
    }

    if (_rating == 0) {
      _showMessage(
        'Please select a star rating first.',
      );
      return;
    }

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'Please log in before submitting a review.',
      );
      return;
    }

    final String orderId = _cleanOrderId;

    if (orderId.isEmpty) {
      _showMessage(
        'Order information is missing.',
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final FirebaseFirestore firestore =
          FirebaseFirestore.instance;

      final DocumentReference<Map<String, dynamic>>
          orderReference =
          firestore
              .collection('orders')
              .doc(orderId);

      final DocumentSnapshot<Map<String, dynamic>>
          orderDocument =
          await orderReference.get();

      if (!orderDocument.exists ||
          orderDocument.data() == null) {
        _showMessage(
          'This order could not be found.',
        );
        return;
      }

      final Map<String, dynamic> orderData =
          orderDocument.data()!;

      final String buyerId =
          (orderData['buyerId'] ?? '')
              .toString()
              .trim();

      final String sellerId =
          (orderData['sellerId'] ?? '')
              .toString()
              .trim();

      final String orderStatus =
          (orderData['status'] ?? '')
              .toString()
              .trim()
              .toLowerCase();

      if (orderStatus != 'completed') {
        _showMessage('You can review only after the order is completed.');
        return;
      }

      if (buyerId.isEmpty ||
          sellerId.isEmpty) {
        _showMessage(
          'Buyer or seller information is missing.',
        );
        return;
      }

             if (buyerId != user.uid || sellerId == user.uid) {
         _showMessage('Only the buyer can review a purchased product.');
         return;
       }

       final String listingId = (orderData['listingId'] ?? '').toString().trim();
       if (listingId.isEmpty) {
         _showMessage('Product listing information is missing.');
         return;
       }

       final String reviewedUserId = sellerId;
       final String reviewedUserName =
           (orderData['sellerName'] ?? widget.otherUserName).toString().trim();

final DocumentSnapshot<
              Map<String, dynamic>>
          reviewerDocument =
          await firestore
              .collection('users')
              .doc(user.uid)
              .get();

      final Map<String, dynamic>?
          reviewerData =
          reviewerDocument.data();

      final String reviewerName =
          (reviewerData?['fullName'] ??
                  user.displayName ??
                  'Wastealth User')
              .toString()
              .trim();

      final String reviewId =
          _reviewDocumentId(
        orderId,
        user.uid,
      );

      final DocumentReference<
              Map<String, dynamic>>
          reviewReference =
          firestore
              .collection('reviews')
              .doc(reviewId);

      await firestore.runTransaction(
        (transaction) async {
          final DocumentSnapshot<
                  Map<String, dynamic>>
              latestOrder =
              await transaction.get(
            orderReference,
          );

          if (!latestOrder.exists ||
              latestOrder.data() == null) {
            throw StateError(
              'ORDER_NOT_FOUND',
            );
          }

          final Map<String, dynamic>
              latestOrderData =
              latestOrder.data()!;

          final String latestStatus =
              (latestOrderData['status'] ?? '')
                  .toString()
                  .trim()
                  .toLowerCase();

          final String latestBuyerId =
              (latestOrderData['buyerId'] ?? '')
                  .toString()
                  .trim();

          final String latestSellerId =
              (latestOrderData['sellerId'] ?? '')
                  .toString()
                  .trim();

          if (latestStatus !=
              'completed') {
            throw StateError(
              'ORDER_NOT_COMPLETED',
            );
          }

          if (latestBuyerId != user.uid ||
              latestSellerId == user.uid) {
            throw StateError(
              'NOT_ORDER_PARTICIPANT',
            );
          }

          final DocumentSnapshot<
                  Map<String, dynamic>>
              existingReview =
              await transaction.get(
            reviewReference,
          );

          if (existingReview.exists) {
            throw StateError(
              'ALREADY_REVIEWED',
            );
          }

          transaction.set(
            reviewReference,
            {
              'reviewId': reviewId,
              'orderId': orderId,
              'listingId':
                  (latestOrderData[
                              'listingId'] ??
                          '')
                      .toString(),
              'itemTitle':
                  (latestOrderData[
                              'itemTitle'] ??
                          widget.itemTitle)
                      .toString(),
              'reviewerId': user.uid,
              'reviewerName':
                  reviewerName.isEmpty
                      ? 'Wastealth User'
                      : reviewerName,
              'reviewedUserId':
                  reviewedUserId,
              'reviewedUserName':
                  reviewedUserName.isEmpty
                      ? widget.otherUserName
                      : reviewedUserName,
              'reviewingSeller':
                  true,
              'rating': _rating,
              'tags':
                  List<String>.from(
                _selectedTags,
              ),
              'comment':
                  _reviewController.text
                      .trim(),
              'price':
                  latestOrderData[
                          'totalPrice'] ??
                      widget.price,
              'createdAt':
                  FieldValue
                      .serverTimestamp(),
              'updatedAt':
                  FieldValue
                      .serverTimestamp(),
            },
          );
        },
      );

      if (!mounted) return;

      setState(() {
        _alreadyReviewed = true;
      });

      await _showSuccessDialog();

      if (!mounted) return;

      Navigator.pop(context);
    } on FirebaseException catch (e) {
      if (!mounted) return;

      if (e.code == 'permission-denied') {
        _showMessage(
          'Firestore permission denied. Review security rules need to be enabled.',
        );
      } else {
        _showMessage(
          (AppLanguage.isBangla ? 'Unable to submit the review. Please try again.' : (e.message ?? 'Unable to submit the review. Please try again.')),
        );
      }
    } on StateError catch (e) {
      if (!mounted) return;

      final String error =
          e.message.toString();

      if (error.contains(
        'ALREADY_REVIEWED',
      )) {
        setState(() {
          _alreadyReviewed = true;
        });

        _showMessage(
          'You have already reviewed this order.',
        );
      } else if (error.contains(
        'ORDER_NOT_COMPLETED',
      )) {
        _showMessage(
          'You can review only after the order is completed.',
        );
      } else if (error.contains(
        'NOT_ORDER_PARTICIPANT',
      )) {
        _showMessage(
          'You do not have permission to review this order.',
        );
      } else if (error.contains(
        'ORDER_NOT_FOUND',
      )) {
        _showMessage(
          'This order could not be found.',
        );
      } else {
        _showMessage(
          'Unable to submit the review. Please try again.',
        );
      }
    } catch (_) {
      if (!mounted) return;

      _showMessage(
        'Unable to submit the review. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _showSuccessDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppAppearance.color(0xFFFFFFFF),
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(24),
          ),
          contentPadding:
              const EdgeInsets.fromLTRB(
            24,
            28,
            24,
            20,
          ),
          content: Column(
            mainAxisSize:
                MainAxisSize.min,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration:
                     BoxDecoration(
                  color: _lightGreen,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.star_rounded,
                  size: 35,
                  color: _primaryGreen,
                ),
              ),
              const SizedBox(height: 17),
               Text(
                'Review Submitted!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight:
                      FontWeight.w700,
                  color: _darkGreen,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Thanks for rating your purchased product.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.5,
                  color: _greyText,
                ),
              ),
              const SizedBox(height: 21),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  style:
                      ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor:
                        _primaryGreen,
                    foregroundColor:
                        AppAppearance.color(0xFFFFFFFF),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        14,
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor:
            Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(
            Icons.arrow_back_rounded,
            color: _darkGreen,
          ),
        ),
        title: Text(
          'Write a Review',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _darkGreen,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: _isChecking
            ?  Center(
                child:
                    CircularProgressIndicator(
                  color: _primaryGreen,
                ),
              )
            : _reviewError.isNotEmpty
                ? _buildErrorState()
                : _alreadyReviewed
                    ? _buildAlreadyReviewedState()
                    : Column(
                        children: [
                          Expanded(
                            child:
                                SingleChildScrollView(
                              padding:
                                  const EdgeInsets
                                      .fromLTRB(
                                20,
                                10,
                                20,
                                25,
                              ),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment
                                        .start,
                                children: [
                                  _buildOrderCard(),
                                  const SizedBox(
                                    height: 25,
                                  ),
                                  _buildReviewHeader(),
                                  const SizedBox(
                                    height: 22,
                                  ),
                                  _buildRatingSection(),
                                  const SizedBox(
                                    height: 28,
                                  ),
                                  _buildSectionTitle(
                                    _tr('What went well?', 'কোন বিষয়গুলো ভালো লেগেছে?'),
                                    _tr('Choose anything that matches your experience.', 'আপনার অভিজ্ঞতার সঙ্গে মিলে এমন বিষয়গুলো নির্বাচন করুন।'),
                                  ),
                                  const SizedBox(
                                    height: 13,
                                  ),
                                  _buildTags(),
                                  const SizedBox(
                                    height: 28,
                                  ),
                                  _buildSectionTitle(
                                    _tr('Share your experience', 'আপনার অভিজ্ঞতা শেয়ার করুন'),
                                    _tr('Help other Wastealth users make informed decisions.', 'আপনার অভিজ্ঞতা অন্য Wastealth ব্যবহারকারীদের সঠিক সিদ্ধান্ত নিতে সাহায্য করবে।'),
                                  ),
                                  const SizedBox(
                                    height: 13,
                                  ),
                                  _buildReviewField(),
                                  const SizedBox(
                                    height: 20,
                                  ),
                                  _buildGuidelineCard(),
                                  const SizedBox(
                                    height: 18,
                                  ),
                                  _buildFirebaseNotice(),
                                ],
                              ),
                            ),
                          ),
                          _buildBottomButton(),
                        ],
                      ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration:
                   BoxDecoration(
                color: AppAppearance.color(0xFFF5DFDD),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 39,
                color: _danger,
              ),
            ),
            const SizedBox(height: 18),
             Text(
              'Unable to Load Review',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight:
                    FontWeight.w700,
                color: _darkGreen,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _reviewError,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: _greyText,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _isChecking = true;
                  _reviewError = '';
                });

                _checkExistingReview();
              },
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label:
                  const Text('Try Again'),
              style:
                  OutlinedButton.styleFrom(
                foregroundColor:
                    _primaryGreen,
                side: BorderSide(
                  color: _primaryGreen,
                ),
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlreadyReviewedState() {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration:
                   BoxDecoration(
                color: _lightGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.task_alt_rounded,
                size: 43,
                color: _primaryGreen,
              ),
            ),
            const SizedBox(height: 19),
             Text(
              'Review Already Submitted',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight:
                    FontWeight.w700,
                color: _darkGreen,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You have already rated this product for this order.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: _greyText,
              ),
            ),
            const SizedBox(height: 21),
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                },
                style:
                    ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor:
                      _primaryGreen,
                  foregroundColor:
                      AppAppearance.color(0xFFFFFFFF),
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(
                      14,
                    ),
                  ),
                ),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  size: 18,
                ),
                label:
                    const Text('Back to Orders'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppAppearance.color(0xFFFFFFFF),
        borderRadius:
            BorderRadius.circular(20),
        border: Border.all(
          color:
              AppAppearance.color(0xFFE6E8E4),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: _lightGreen,
              borderRadius:
                  BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.recycling_rounded,
              size: 30,
              color: _primaryGreen,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration:
                          BoxDecoration(
                        color: _lightGreen,
                        borderRadius:
                            BorderRadius
                                .circular(
                          20,
                        ),
                      ),
                      child: Text(
                        'COMPLETED',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight:
                              FontWeight.w700,
                          color:
                              _primaryGreen,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Flexible(
                      child: Text(
                        widget.orderId,
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        textAlign:
                            TextAlign.right,
                        style:
                             TextStyle(
                          fontSize: 9.5,
                          color: AppAppearance.color(0xFF929894),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text.raw(
                  widget.itemTitle,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                       TextStyle(
                    fontSize: 13.5,
                    fontWeight:
                        FontWeight.w700,
                    color: _darkGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text.raw(
                        widget.otherUserName,
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style:
                             TextStyle(
                          fontSize: 10.5,
                          color: _greyText,
                        ),
                      ),
                    ),
                    Text(
                      '৳${widget.price}',
                      style:
                           TextStyle(
                        fontSize: 13,
                        fontWeight:
                            FontWeight.w700,
                        color:
                            _primaryGreen,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewHeader() {
    return Center(
      child: Column(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: _darkGreen,
              borderRadius:
                  BorderRadius.circular(24),
            ),
            child: Icon(
              Icons.person_rounded,
              size: 43,
              color: AppAppearance.color(0xFFFFFFFF),
            ),
          ),
          const SizedBox(height: 13),
          Text.raw(
            widget.otherUserName,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight:
                  FontWeight.w700,
              color: _darkGreen,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            widget.reviewingSeller
                ? _tr('How was your experience with this seller?', 'এই বিক্রেতার সঙ্গে আপনার অভিজ্ঞতা কেমন ছিল?')
                : _tr('How was your experience with this buyer?', 'এই ক্রেতার সঙ্গে আপনার অভিজ্ঞতা কেমন ছিল?'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: _greyText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSection() {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 21,
      ),
      decoration: BoxDecoration(
        color: AppAppearance.color(0xFFFFFFFF),
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color:
              AppAppearance.color(0xFFE6E8E4),
        ),
      ),
      child: Column(
        children: [
          Text(
            _tr('Your Rating', 'আপনার রেটিং'),
            style: TextStyle(
              fontSize: 13,
              fontWeight:
                  FontWeight.w600,
              color: _darkGreen,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children:
                List.generate(
              5,
              (index) {
                final int starNumber =
                    index + 1;

                final bool selected =
                    starNumber <= _rating;

                return IconButton(
                  onPressed: () {
                    _selectRating(
                      starNumber,
                    );
                  },
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 4,
                  ),
                  constraints:
                      const BoxConstraints(),
                  icon: Icon(
                    selected
                        ? Icons.star_rounded
                        : Icons
                            .star_border_rounded,
                    size: 39,
                    color: selected
                        ? _gold
                        : AppAppearance.color(0xFFC9CECA),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration:
                const Duration(
              milliseconds: 200,
            ),
            child: Text(
              _ratingText,
              key: ValueKey(_rating),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight:
                    FontWeight.w700,
                color: _ratingColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
    String title,
    String subtitle,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 17,
            fontWeight:
                FontWeight.w700,
            color: _darkGreen,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 10.5,
            height: 1.4,
            color: _greyText,
          ),
        ),
      ],
    );
  }

  Widget _buildTags() {
    return Wrap(
      spacing: 8,
      runSpacing: 9,
      children:
          _availableTags.map(
        (tag) {
          final bool selected =
              _selectedTags
                  .contains(tag);

          return InkWell(
            onTap: () {
              _toggleTag(tag);
            },
            borderRadius:
                BorderRadius.circular(30),
            child: AnimatedContainer(
              duration:
                  const Duration(
                milliseconds: 180,
              ),
              padding:
                  const EdgeInsets
                      .symmetric(
                horizontal: 13,
                vertical: 9,
              ),
              decoration:
                  BoxDecoration(
                color: selected
                    ? _lightGreen
                    : AppAppearance.color(0xFFFFFFFF),
                borderRadius:
                    BorderRadius.circular(
                  30,
                ),
                border: Border.all(
                  color: selected
                      ? _primaryGreen
                      : AppAppearance.color(0xFFE0E3DF),
                ),
              ),
              child: Row(
                mainAxisSize:
                    MainAxisSize.min,
                children: [
                  if (selected) ...[
                     Icon(
                      Icons.check_rounded,
                      size: 15,
                      color:
                          _primaryGreen,
                    ),
                    const SizedBox(
                      width: 5,
                    ),
                  ],
                  Text(
                    _tr(tag, const {
                      'Accurate Description': 'সঠিক বিবরণ',
                      'Good Material Quality': 'উপকরণের ভালো মান',
                      'Fair Price': 'ন্যায্য মূল্য',
                      'Clean Material': 'পরিষ্কার উপকরণ',
                      'Correct Quantity': 'সঠিক পরিমাণ',
                      'Good Packaging': 'ভালো প্যাকেজিং',
                    }[tag] ?? tag),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight:
                          selected
                              ? FontWeight
                                  .w600
                              : FontWeight
                                  .w500,
                      color: selected
                          ? _primaryGreen
                          : _greyText,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ).toList(),
    );
  }

  
Widget _buildReviewField() {
  return Container(
    decoration: BoxDecoration(
      color: AppAppearance.color(0xFFFFFFFF),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: AppAppearance.color(0xFFE1E4E0),
      ),
    ),
    child: TextField(
      controller: _reviewController,
      maxLines: 6,
      maxLength: 500,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        hintText: _tr('Describe the material quality, quantity, condition, and accuracy of the product description...', 'উপকরণের মান, পরিমাণ, অবস্থা এবং পণ্যের বিবরণের সঠিকতা সম্পর্কে আপনার অভিজ্ঞতা লিখুন...'),
        hintStyle: TextStyle(
          fontSize: 11,
          height: 1.5,
          color: AppAppearance.color(0xFFA1A6A2),
        ),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.fromLTRB(
          16,
          16,
          16,
          10,
        ),
      ),
      buildCounter: (context, {required currentLength, required isFocused, maxLength}) => Text(
          AppLanguage.isBangla ? '${_bnDigits(currentLength.toString())}/${_bnDigits((maxLength ?? 500).toString())}' : '$currentLength/${maxLength ?? 500}',
          style: TextStyle(fontSize: 9.5, color: AppAppearance.color(0xFF929894)),
        ),

    ),
  );
}

  Widget _buildGuidelineCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _lightGreen,
        borderRadius:
            BorderRadius.circular(17),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            Icons
                .lightbulb_outline_rounded,
            size: 21,
            color: _primaryGreen,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  _tr('Review Guidelines', 'রিভিউ দেওয়ার নির্দেশনা'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight:
                        FontWeight.w700,
                    color: _darkGreen,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  _tr('Keep your review respectful and based on your real marketplace experience. Avoid passwords, phone numbers, payment PINs or other sensitive information.', 'মার্কেটপ্লেসে নিজের বাস্তব অভিজ্ঞতার ভিত্তিতে সম্মানজনক রিভিউ দিন। পাসওয়ার্ড, ফোন নম্বর, পেমেন্ট পিন বা গোপন তথ্য দেবেন না।'),
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.5,
                    color: AppAppearance.color(0xFF466553),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFirebaseNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:
            AppAppearance.color(0xFFFFF8E8),
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color:
              AppAppearance.color(0xFFEEDFB9),
        ),
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Icon(
            Icons
                .verified_user_outlined,
            size: 19,
            color:
                AppAppearance.color(0xFF9B7425),
          ),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              _tr('Only verified buyers of completed orders can rate the purchased product. One rating per completed order.', 'শুধুমাত্র সম্পন্ন অর্ডারের যাচাইকৃত ক্রেতারাই রিভিউ দিতে পারবেন। প্রতিটি সম্পন্ন অর্ডারের জন্য একবার রিভিউ দেওয়া যাবে।'),
              style: TextStyle(
                fontSize: 9.8,
                height: 1.5,
                color:
                    AppAppearance.color(0xFF826A36),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding:
          const EdgeInsets.fromLTRB(
        20,
        13,
        20,
        18,
      ),
      decoration:
           BoxDecoration(
        color: _background,
        border: Border(
          top: BorderSide(
            color:
                AppAppearance.color(0xFFE6E8E4),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            onPressed:
                _isSubmitting
                    ? null
                    : _submitReview,
            style:
                ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor:
                  _primaryGreen,
              disabledBackgroundColor:
                  _primaryGreen
                      .withValues(
                alpha: 0.55,
              ),
              foregroundColor:
                  AppAppearance.color(0xFFFFFFFF),
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  16,
                ),
              ),
            ),
            icon: _isSubmitting
                ?  SizedBox(
                    width: 19,
                    height: 19,
                    child:
                        CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppAppearance.color(0xFFFFFFFF),
                    ),
                  )
                : const Icon(
                    Icons.star_rounded,
                    size: 20,
                  ),
            label: Text(
              _isSubmitting
                  ? 'Submitting...'
                  : 'Submit Review',
              style: const TextStyle(
                fontSize: 14,
                fontWeight:
                    FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}