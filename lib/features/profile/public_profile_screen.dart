// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../safety/safety_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../core/widgets/summary_pages.dart';
import '../../core/widgets/item_photo.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/localization/app_language.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import 'academic_profile_card.dart';
import 'trust_passport_card.dart';

class PublicProfileScreen extends StatefulWidget {
  final String? userId;
  final String userName;

  // Backward compatibility only.
  // Real Firebase values are used when userId is available.
  final bool isVerified;
  final double rating;
  final int reviewCount;

  const PublicProfileScreen({
    super.key,
    this.userId,
    this.userName = 'Marketplace User',
    this.isVerified = false,
    this.rating = 0,
    this.reviewCount = 0,
  });

  @override
  State<PublicProfileScreen> createState() =>
      _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _surfaceDark => AppAppearance.color(0xFFE7DCCB);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _warmGold => AppAppearance.color(0xFFC5A56A);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9A5A50);

  String get _userId => widget.userId?.trim() ?? '';

  BoxDecoration _cardDecoration({
    Color? color,
    double radius = 22,
  }) {
    color ??= _surface;
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _border),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 22,
          offset: Offset(0, 9),
        ),
      ],
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: _deepOlive,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    if (_userId.isEmpty) {
      return _buildMissingUserScreen();
    }

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('public_profiles')
              .doc(_userId)
              .snapshots(),
          builder: (context, userSnapshot) {
            String name = widget.userName.trim();

            if (userSnapshot.hasData && userSnapshot.data!.exists) {
              final Map<String, dynamic>? data =
                  userSnapshot.data!.data();

              final String firebaseName =
                  data?['fullName']?.toString().trim() ?? '';

              if (firebaseName.isNotEmpty) {
                name = firebaseName;
              }
            }

            if (name.isEmpty) {
              name = 'Marketplace User';
            }

            return SummaryPages(
              scope: 'public-listings:$_userId', accumulate: false,
              labelEn: 'Seller listings', labelBn: 'বিক্রেতার লিস্টিং',
              query: FirebaseFirestore.instance.collection('listings').where('sellerId', isEqualTo: _userId),
              builder: (context, listingDocs, listingControls) {
                return SummaryPages(
                  scope: 'public-reviews:$_userId', accumulate: false,
                  labelEn: 'Seller reviews', labelBn: 'বিক্রেতার রিভিউ',
                  query: FirebaseFirestore.instance.collection('reviews').where('reviewedUserId', isEqualTo: _userId),
                  builder: (context, reviewDocs, reviewControls) {
                    final ownProfile = FirebaseAuth.instance.currentUser?.uid == _userId;
                    return SummaryPages(
                      scope: 'own-seller-orders:$_userId:$ownProfile',
                      labelEn: 'Completed orders', labelBn: 'সম্পন্ন অর্ডার',
                      query: ownProfile ? FirebaseFirestore.instance.collection('orders').where('sellerId', isEqualTo: _userId) : null,
                      builder: (context, orderDocs, orderControls) {
                        final listings = _prepareListings(listingDocs);
                        final reviews = _prepareReviews(reviewDocs);
                        final completed = ownProfile ? _completedOrders(orderDocs) : null;
                        final rating = _averageRating(reviews);
                        final loading = userSnapshot.connectionState == ConnectionState.waiting;
                        final hasError = userSnapshot.hasError;

                        return CustomScrollView(
                          physics: const BouncingScrollPhysics(),
                          slivers: [
                            SliverToBoxAdapter(
                              child: _buildTopBar(),
                            ),
                            SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text(AppLanguage.isBangla ? 'দেখানো লিস্টিং ও রিভিউয়ের হিসাব' : 'Based on shown listings and reviews', style: Theme.of(context).textTheme.labelSmall))),
                            SliverToBoxAdapter(
                              child: _buildProfileHeader(
                                name: name,
                                rating: rating,
                                reviewCount: reviews.length,
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                                child: AcademicProfileCard(userId: _userId),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                                child: TrustPassportCard(userId: _userId),
                              ),
                            ),
                            SliverToBoxAdapter(child: Align(alignment: Alignment.centerRight, child: SafetyActions(kind: 'student', target: _userId, peer: _userId))),
                            SliverToBoxAdapter(child: orderControls),
                            SliverToBoxAdapter(
                              child: _buildStats(
                                listingCount: listings.length,
                                completed: completed,
                                reviewCount: reviews.length,
                              ),
                            ),
                            if (loading)
                               SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.only(top: 18),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: _olive,
                                    ),
                                  ),
                                ),
                              ),
                            if (hasError)
                              SliverToBoxAdapter(
                                child: _buildErrorNotice(),
                              ),
                            SliverToBoxAdapter(
                              child: _buildAboutSection(name),
                            ),
                            SliverToBoxAdapter(
                              child: _buildTrustSection(
                                completed: completed,
                                reviewCount: reviews.length,
                              ),
                            ),
                            SliverToBoxAdapter(child: listingControls),
                            SliverToBoxAdapter(
                              child: _buildListingsSection(listings),
                            ),
                            SliverToBoxAdapter(child: reviewControls),
                            SliverToBoxAdapter(
                              child: _buildReviewsSection(
                                reviews,
                                rating,
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: _buildSafetyNotice(),
                            ),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 35),
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildMissingUserScreen() {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back_rounded,
            color: _deepOlive,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_search_outlined,
                size: 55,
                color: _olive,
              ),
              SizedBox(height: 15),
              Text(
                'Seller profile unavailable',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _deepOlive,
                ),
              ),
              SizedBox(height: 7),
              Text(
                'A valid seller account is required to load this public profile.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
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

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 2),
      child: Row(
        children: [
          _topButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.pop(context),
          ),
          const Spacer(),
          _topButton(
            icon: Icons.more_horiz_rounded,
            onTap: _showMoreOptions,
          ),
        ],
      ),
    );
  }

  Widget _topButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _surface,
      shape: CircleBorder(
        side: BorderSide(color: _border),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: _deepOlive),
        ),
      ),
    );
  }

  Widget _buildProfileHeader({
    required String name,
    required double rating,
    required int reviewCount,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 25, 18, 25),
        decoration: _cardDecoration(
          color: _surfaceDark,
          radius: 28,
        ),
        child: Column(
          children: [
            Container(
              width: 94,
              height: 94,
              decoration: BoxDecoration(
                color: _softOlive,
                shape: BoxShape.circle,
                border: Border.all(
                  color: _surface,
                  width: 4,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x16000000),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(
                Icons.person_rounded,
                size: 43,
                color: _olive,
              ),
            ),
            const SizedBox(height: 14),
            Text.raw(
              name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w700,
                color: _deepOlive,
              ),
            ),
            const SizedBox(height: 6),
             Text(
              AppLanguage.isBangla ? 'মার্কেটপ্লেসের প্রদর্শিত নাম (যাচাইকৃত নাম নয়)' : 'Marketplace display name (not verified name)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _mutedText,
              ),
            ),
            const SizedBox(height: 10),
            if (reviewCount > 0)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Icon(
                    Icons.star_rounded,
                    size: 19,
                    color: _warmGold,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    rating.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _deepOlive,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '($reviewCount ${reviewCount == 1 ? 'review' : 'reviews'})',
                    style: TextStyle(
                      fontSize: 11,
                      color: _mutedText,
                    ),
                  ),
                ],
              )
            else
               Text(
                (AppLanguage.isBangla ? 'এই পাতায় রিভিউ নেই' : 'No reviews on this page'),
                style: TextStyle(
                  fontSize: 11,
                  color: _mutedText,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStats({
    required int listingCount,
    required int? completed,
    required int reviewCount,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 19),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Expanded(
              child: _ProfileStat(
                value: listingCount.toString(),
                label: 'Listings',
              ),
            ),
            const _StatDivider(),
            Expanded(
              child: _ProfileStat(
                value: completed?.toString() ?? '—',
                label: 'Completed',
              ),
            ),
            const _StatDivider(),
            Expanded(
              child: _ProfileStat(
                value: reviewCount.toString(),
                label: 'Reviews',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: _deepOlive,
      ),
    );
  }

  Widget _buildAboutSection(String name) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('About'),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            decoration: _cardDecoration(),
            child: Text(
              '$name is a Wastealth marketplace member. '
              'The activity shown on this profile comes from real marketplace listings, completed orders and reviews.',
              style: TextStyle(
                fontSize: 11,
                height: 1.65,
                color: _mutedText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustSection({
    required int? completed,
    required int reviewCount,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 25, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Marketplace Activity'),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: _cardDecoration(
              color: _paleOlive,
            ),
            child: Column(
              children: [
                _TrustRow(
                  icon: Icons.handshake_outlined,
                  title:
                      completed == null ? (AppLanguage.isBangla ? 'সম্পন্ন অর্ডার ব্যক্তিগত' : 'Completed orders are private') : '$completed Completed ${completed == 1 ? 'Exchange' : 'Exchanges'}',
                  subtitle: 'Completed seller orders',
                ),
                const SizedBox(height: 15),
                _TrustRow(
                  icon: Icons.star_outline_rounded,
                  title:
                      '$reviewCount ${reviewCount == 1 ? 'Review' : 'Reviews'} Received',
                  subtitle:
                      'Feedback from completed marketplace orders',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListingsSection(List<_PublicListing> listings) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 24),
            child: Row(
              children: [
                Expanded(
                  child: _sectionTitle('Active Listings'),
                ),
                Text(
                  '${listings.length}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (listings.isEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 24),
              child: _emptyCard(
                icon: Icons.inventory_2_outlined,
                title: (AppLanguage.isBangla ? 'এই পাতায় সক্রিয় লিস্টিং নেই' : 'No active listings on this page'),
                subtitle:
                    (AppLanguage.isBangla ? 'অন্য পাতা দেখুন বা হালনাগাদ করুন।' : 'Check another page or refresh.'),
              ),
            )
          else
            SizedBox(
              height: 218,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 24),
                itemCount: listings.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  return _buildListingCard(listings[index]);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildListingCard(_PublicListing listing) {
    return Container(
      width: 164,
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: SizedBox(
              width: double.infinity,
              height: 88,
              child: !ItemPhoto.isPublicUrl(listing.imageUrl)
                  ? _listingPlaceholder(listing.category)
                  : Image.network(
                      listing.imageUrl,
                      fit: BoxFit.cover,
                      cacheWidth: kIsWeb ? null : ItemPhoto.decodeWidth(140, MediaQuery.devicePixelRatioOf(context)),
                      errorBuilder: (context, error, stackTrace) {
                        return _listingPlaceholder(
                          listing.category,
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Text.raw(
            listing.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${listing.category} • ${listing.quantity}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              color: _mutedText,
            ),
          ),
          const Spacer(),
          Text(
            listing.price,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _olive,
            ),
          ),
        ],
      ),
    );
  }

  Widget _listingPlaceholder(String category) {
    return Container(
      color: _categoryColor(category),
      child: Icon(
        _categoryIcon(category),
        size: 36,
        color: _olive,
      ),
    );
  }

  Widget _buildReviewsSection(
    List<_PublicReview> reviews,
    double rating,
  ) {
    final visibleReviews = reviews;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _sectionTitle((AppLanguage.isBangla ? 'এই পাতার রিভিউ' : 'Reviews on this page')),
              ),
              if (reviews.isNotEmpty) ...[
                 Icon(
                  Icons.star_rounded,
                  size: 18,
                  color: _warmGold,
                ),
                const SizedBox(width: 4),
                Text(
                  rating.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _deepOlive,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (visibleReviews.isEmpty)
            _emptyCard(
              icon: Icons.rate_review_outlined,
              title: (AppLanguage.isBangla ? 'এই পাতায় রিভিউ নেই' : 'No reviews on this page'),
              subtitle:
                  'Reviews from completed marketplace orders will appear here.',
            )
          else
            ...visibleReviews.map(
              (review) => Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: _buildReviewCard(review),
              ),
            ),

        ],
      ),
    );
  }

  Widget _buildReviewCard(_PublicReview review) {
    final initial = review.name.trim().isEmpty
        ? '?'
        : review.name.trim().substring(0, 1).toUpperCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: _softOlive,
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _olive,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.raw(
                      review.name,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      review.date,
                      style: TextStyle(
                        fontSize: 9,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: List.generate(
                  5,
                  (index) => Icon(
                    index < review.rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 14,
                    color: _warmGold,
                  ),
                ),
              ),
            ],
          ),
          if (review.comment.trim().isNotEmpty) ...[
            const SizedBox(height: 11),
            Text.raw(
              review.comment,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.55,
                color: _mutedText,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _emptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(radius: 20),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: _softOlive,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 28,
              color: _olive,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _deepOlive,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              height: 1.45,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorNotice() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 15, 24, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _sand,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
        ),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: _olive,
            ),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Some profile information could not be loaded. Please try again later.',
                style: TextStyle(
                  fontSize: 10,
                  height: 1.4,
                  color: _mutedText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyNotice() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 25, 24, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: _paleOlive,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.shield_outlined,
              size: 21,
              color: _olive,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Trade Safely',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _deepOlive,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Review listing details and use Wastealth communication tools before arranging an exchange. Never share passwords, PINs or OTP codes.',
                    style: TextStyle(
                      fontSize: 9.8,
                      height: 1.5,
                      color: _mutedText,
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

  void _showMoreOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 15),
                _optionTile(
                  icon: Icons.share_outlined,
                  title: 'Share Profile',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showMessage(
                      'Profile sharing will be added in a future version.',
                    );
                  },
                ),
                _optionTile(
                  icon: Icons.flag_outlined,
                  title: 'Report User',
                  danger: true,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showMessage(
                      'User reporting will be added in a future version.',
                    );
                  },
                ),
                _optionTile(
                  icon: Icons.block_outlined,
                  title: 'Block User',
                  danger: true,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showMessage(
                      'User blocking will be added in a future version.',
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _optionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
          leading: Icon(
            icon,
            color: danger ? _danger : _olive,
          ),
          title: Text(
            title,
            style: TextStyle(
              color: _deepOlive,
              fontWeight: FontWeight.w600,
            ),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: _mutedText,
          ),
          onTap: onTap,
        ),
      ),
    );
  }

  List<_PublicListing> _prepareListings(
    List<SummaryDocument> documents,
  ) {

    final result = documents
        .map(_PublicListing.fromDocument)
        .where(
          (listing) => listing.status.toLowerCase() == 'active',
        )
        .toList();

    result.sort(
      (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    return result;
  }

  List<_PublicReview> _prepareReviews(
    List<SummaryDocument> documents,
  ) {

    final result =
        documents.map(_PublicReview.fromDocument).toList();

    result.sort(
      (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    return result;
  }

  int _completedOrders(
    List<SummaryDocument> documents,
  ) {
    return documents.where((document) {
      final status =
          document.data()['status']?.toString().toLowerCase() ?? '';

      return status == 'completed';
    }).length;
  }

  double _averageRating(List<_PublicReview> reviews) {
    if (reviews.isEmpty) return 0;

    final total = reviews.fold<int>(
      0,
      (totalRating, review) => totalRating + review.rating,
    );

    return total / reviews.length;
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
        return _softOlive;
      case 'paper':
        return _sand;
      case 'metal':
        return _surfaceDark;
      case 'glass':
        return _paleOlive;
      case 'e-waste':
        return _sand;
      case 'textile':
        return _surfaceDark;
      case 'organic':
        return _softOlive;
      case 'industrial':
        return _paleOlive;
      default:
        return _softOlive;
    }
  }
}

class _ProfileStat extends StatelessWidget {
  final String value;
  final String label;

  const _ProfileStat({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppAppearance.color(0xFF343A2B),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            color: AppAppearance.color(0xFF777468),
          ),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Container(
      width: 1,
      height: 34,
      color: AppAppearance.color(0xFFDCD1C1),
    );
  }
}

class _TrustRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _TrustRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppAppearance.color(0xFFF8F2E8),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 20,
            color: AppAppearance.color(0xFF596047),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppAppearance.color(0xFF343A2B),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 9.5,
                  color: AppAppearance.color(0xFF777468),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PublicListing {
  final String id;
  final String title;
  final String category;
  final String quantity;
  final String price;
  final String imageUrl;
  final String status;
  final DateTime createdAt;

  const _PublicListing({
    required this.id,
    required this.title,
    required this.category,
    required this.quantity,
    required this.price,
    required this.imageUrl,
    required this.status,
    required this.createdAt,
  });

  factory _PublicListing.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    final quantity = _toDouble(data['quantity']);
    final unit = data['unit']?.toString() ?? 'unit';
    final price = _toDouble(data['price']);
    final imageUrls = _toStringList(data['imageUrls']);

    DateTime createdAt =
        DateTime.fromMillisecondsSinceEpoch(0);

    final created = data['createdAt'];
    if (created is Timestamp) {
      createdAt = created.toDate();
    }

    return _PublicListing(
      id: document.id,
      title: data['title']?.toString() ?? 'Untitled Material',
      category: data['category']?.toString() ?? 'Other',
      quantity: '${_formatNumber(quantity)} $unit',
      price: '৳${_formatNumber(price)}',
      imageUrl: imageUrls.isEmpty ? '' : imageUrls.first,
      status: data['status']?.toString() ?? 'active',
      createdAt: createdAt,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static List<String> _toStringList(dynamic value) {
    if (value is! List) return [];

    return value
        .map((item) => item?.toString().trim() ?? '')
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }

    return value.toStringAsFixed(2).replaceFirst(
          RegExp(r'\.?0+$'),
          '',
        );
  }
}

class _PublicReview {
  final String name;
  final int rating;
  final String date;
  final String comment;
  final DateTime createdAt;

  const _PublicReview({
    required this.name,
    required this.rating,
    required this.date,
    required this.comment,
    required this.createdAt,
  });

  factory _PublicReview.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();

    DateTime createdAt =
        DateTime.fromMillisecondsSinceEpoch(0);

    final created = data['createdAt'];
    if (created is Timestamp) {
      createdAt = created.toDate();
    }

    int rating = 0;
    final ratingValue = data['rating'];

    if (ratingValue is num) {
      rating = ratingValue.round();
    } else {
      rating = int.tryParse(
            ratingValue?.toString() ?? '',
          ) ??
          0;
    }

    if (rating < 0) rating = 0;
    if (rating > 5) rating = 5;

    final reviewerName =
        data['reviewerName']?.toString().trim() ?? '';

    return _PublicReview(
      name: reviewerName.isEmpty
          ? 'Wastealth User'
          : reviewerName,
      rating: rating,
      date: _formatDate(createdAt),
      comment: data['comment']?.toString() ?? '',
      createdAt: createdAt,
    );
  }

  static String _formatDate(DateTime date) {
    if (date.millisecondsSinceEpoch == 0) {
      return 'Date unavailable';
    }

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}