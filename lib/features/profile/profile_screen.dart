// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../safety/safety_screen.dart';
import '../../core/widgets/summary_pages.dart';
import '../communication/activity_hub.dart';
import '../../core/notifications/push_notification_service.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/localization/app_language.dart';
import '../verification/student_verification.dart';
import 'profile_details_screen.dart';
import 'trust_passport_card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

import '../about/about_screen.dart';
import '../auth/login_screen.dart';
import '../chat/messages_screen.dart';
import '../cart/cart_screen.dart';
import '../favorites/favorites_screen.dart';
import '../legal/privacy_policy_screen.dart';
import '../legal/terms_conditions_screen.dart';
import '../notifications/notifications_screen.dart';
import '../recycle/recycle_tips_screen.dart';
import '../sell/my_listings_screen.dart';
import '../orders/orders_screen.dart';
import '../support/help_support_screen.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';


// Display-only translations for this screen. Firestore values remain unchanged.
String _profileLabel(BuildContext context, String english) {
  if (Localizations.localeOf(context).languageCode != 'bn') return english;
  const labels = <String, String>{
    'MARKETPLACE': 'মার্কেটপ্লেস',
    'Your activity': 'আপনার কার্যক্রম',
    'My Listings': 'আমার পণ্যের তালিকা',
    'Manage the materials you have listed': 'আপনার বিক্রয়ের জন্য দেওয়া উপকরণগুলো পরিচালনা করুন',
    'Favorites': 'পছন্দের তালিকা',
    'Materials you have saved for later': 'পরে দেখার জন্য সংরক্ষিত উপকরণ',
    'Messages': 'মেসেজ',
    'Conversations with buyers and sellers': 'ক্রেতা ও বিক্রেতাদের সঙ্গে কথোপকথন',
    'Notifications': 'নোটিফিকেশন',
    'Order and marketplace updates': 'অর্ডার ও মার্কেটপ্লেসের নতুন তথ্য',
    'ACCOUNT': 'অ্যাকাউন্ট',
    'Personal settings': 'ব্যক্তিগত সেটিংস',
    'Edit Profile': 'প্রোফাইল সম্পাদনা করুন',
    'Update your personal information': 'আপনার ব্যক্তিগত তথ্য হালনাগাদ করুন',
    'Settings': 'সেটিংস',
    'Security and app preferences': 'নিরাপত্তা ও অ্যাপের পছন্দসমূহ',
    'LEARN & SUPPORT': 'তথ্য ও সহায়তা',
    'Wastealth resources': 'Wastealth-এর তথ্য ও সহায়তা',
    'Recycle Tips': 'পুনর্ব্যবহারের পরামর্শ',
    'Prepare materials for better reuse': 'আরও ভালো পুনর্ব্যবহারের জন্য উপকরণ প্রস্তুত করুন',
    'Help & Support': 'সাহায্য ও সহায়তা',
    'Get help using Wastealth': 'Wastealth ব্যবহারে সহায়তা নিন',
    'About Wastealth': 'Wastealth সম্পর্কে',
    'Our circular marketplace mission': 'আমাদের পুনর্ব্যবহারভিত্তিক মার্কেটপ্লেসের লক্ষ্য',
    'Terms & Conditions': 'শর্তাবলি',
    'Marketplace terms of use': 'মার্কেটপ্লেস ব্যবহারের শর্তাবলি',
    'Privacy Policy': 'গোপনীয়তা নীতি',
    'How your information is handled': 'আপনার তথ্য কীভাবে ব্যবস্থাপনা করা হয়',
    'YOUR SPACE': 'আপনার জায়গা',
    'Profile': 'প্রোফাইল',
    'My Cart': 'আমার কার্ট',
    'Review materials and place orders': 'পণ্য দেখুন ও অর্ডার করুন',
    'Your marketplace identity and activity.': 'মার্কেটপ্লেসে আপনার পরিচয় ও কার্যক্রম।',
    'You are not logged in': 'আপনি লগইন করেননি',
    'Log in to access your Wastealth profile and marketplace activity.': 'আপনার Wastealth প্রোফাইল ও কার্যক্রম দেখতে লগইন করুন।',
    'Go to Login': 'লগইন করুন',
    'Turning unused materials into useful resources.': 'অব্যবহৃত উপকরণকে মূল্যবান সম্পদে রূপান্তর করুন।',
    'Listings': 'পণ্যের তালিকা',
    'Sold': 'বিক্রি হয়েছে',
    'Bought': 'কেনা হয়েছে',
    'Unable to load marketplace statistics.': 'মার্কেটপ্লেসের পরিসংখ্যান লোড করা যাচ্ছে না।',
    'Community rating': 'ব্যবহারকারীদের দেওয়া রেটিং',
    'No reviews received yet': 'এখনো কোনো রিভিউ পাওয়া যায়নি',
    'out of 5': '৫-এর মধ্যে',
    'Rating information is currently unavailable.': 'রেটিংয়ের তথ্য এখন পাওয়া যাচ্ছে না।',
    'Log Out': 'লগ আউট',
    'Log out': 'লগ আউট',
    'Log out?': 'লগ আউট করবেন?',
    'Are you sure you want to log out of your Wastealth account?': 'আপনি কি নিশ্চিত যে Wastealth অ্যাকাউন্ট থেকে লগ আউট করতে চান?',
    'Cancel': 'বাতিল',
    'Where Waste Finds Value.': 'যেখানে বর্জ্য পায় নতুন মূল্য।',
    'Version 1.0.0': 'সংস্করণ ১.০.০',
    'Profile Details': 'প্রোফাইলের তথ্য',
    'Personal & academic information': 'ব্যক্তিগত ও একাডেমিক তথ্য',
    'Wastealth User': 'Wastealth ব্যবহারকারী',
    'Unable to log out. Please try again.': 'লগ আউট করা যায়নি। আবার চেষ্টা করুন।',
  };
  return labels[english] ?? english;
}

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onBack;
  const ProfileScreen({super.key, this.onBack});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _sand => AppAppearance.color(0xFFE5D4BC);
  static Color get _warmGold => AppAppearance.color(0xFFC5A56A);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9A5A50);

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

    _entranceController.forward();
    _floatController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _floatController.dispose();
    super.dispose();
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

  void _openMyListings() {
    Navigator.push(
      context,
      _smoothRoute(
        const MyListingsScreen(),
      ),
    );
  }

  void _openSoldListings() {
    Navigator.push(
      context,
      _smoothRoute(const MyListingsScreen(initialFilter: 'Sold')),
    );
  }

  void _openBoughtOrders() {
    Navigator.push(context, _smoothRoute(const OrdersScreen()));
  }

  void _openCart() {
    Navigator.push(
      context,
      _smoothRoute(const CartScreen()),
    );
  }

  void _openFavorites() {
    Navigator.push(
      context,
      _smoothRoute(
        const FavoritesScreen(),
      ),
    );
  }

  void _openMessages() {
    Navigator.push(
      context,
      _smoothRoute(
        const MessagesScreen(),
      ),
    );
  }

  void _openNotifications() {
    Navigator.push(
      context,
      _smoothRoute(
        const NotificationsScreen(),
      ),
    );
  }

  void _openEditProfile() {
    Navigator.push(
      context,
      _smoothRoute(
        const EditProfileScreen(),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      _smoothRoute(
        const SettingsScreen(),
      ),
    );
  }

  void _openHelpSupport() {
    Navigator.push(
      context,
      _smoothRoute(
        const HelpSupportScreen(),
      ),
    );
  }

  void _openRecycleTips() {
    Navigator.push(
      context,
      _smoothRoute(
        const RecycleTipsScreen(),
      ),
    );
  }

  void _openAbout() {
    Navigator.push(
      context,
      _smoothRoute(
        const AboutScreen(),
      ),
    );
  }

  void _openTermsConditions() {
    Navigator.push(
      context,
      _smoothRoute(
        const TermsConditionsScreen(),
      ),
    );
  }

  void _openPrivacyPolicy() {
    Navigator.push(
      context,
      _smoothRoute(
        const PrivacyPolicyScreen(),
      ),
    );
  }

  Future<void> _logout() async {
    try {
      await PushNotificationService.instance.prepareSignOut();
      await FirebaseAuth.instance.signOut();

      if (!mounted) {
        return;
      }

      Navigator.pushAndRemoveUntil(
        context,
        _smoothRoute(
          const LoginScreen(),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) {
        return;
      }

      _showMessage(
        e.message ?? _profileLabel(context, 'Unable to log out. Please try again.'),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      _showMessage(
        _profileLabel(context, 'Unable to log out. Please try again.'),
      );
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _deepOlive,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
  }

  void _showLogoutDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(
              color: _border,
            ),
          ),
          title: Text(
                _profileLabel(context, 'Log out?'),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: _deepOlive,
            ),
          ),
          content: Text(
                _profileLabel(context, 'Are you sure you want to log out of your Wastealth account?'),
            style: TextStyle(
              height: 1.5,
              color: _mutedText,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(
            18,
            0,
            18,
            18,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(
                _profileLabel(context, 'Cancel'),
                style: TextStyle(
                  color: _mutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _logout();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _danger,
                foregroundColor: _surface,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: Text(
                _profileLabel(context, 'Log out'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return _buildLoggedOutState();
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .snapshots(),
      builder: (context, snapshot) {
        String fullName =
            currentUser.displayName?.trim() ?? '';

        final data = snapshot.data?.data();
        final savedName = data?['fullName']?.toString().trim() ?? '';
        if (savedName.isNotEmpty) fullName = savedName;
        if (fullName.isEmpty) {
          fullName = _profileLabel(context, 'Wastealth User');
        }

        return Scaffold(
          backgroundColor: _background,
          body: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                22,
                19,
                22,
                135,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _reveal(
                    _buildHeader(),
                    begin: 0.00,
                    end: 0.28,
                  ),
                  const SizedBox(height: 21),

                  _reveal(
                    snapshot.connectionState ==
                            ConnectionState.waiting
                        ? _buildLoadingProfileCard()
                        : _buildProfileCard(
                            fullName: fullName,
                            avatarType: data?['avatarType']?.toString(),
                          ),
                    begin: 0.08,
                    end: 0.40,
                    y: 22,
                  ),

                  const SizedBox(height: 16),

                  _reveal(_buildStats(currentUser.uid), begin: 0.18, end: 0.50),
                  const SizedBox(height: 12),
                  _buildMenuContainer(children: [
                    _buildMenuItem(
                      icon: Icons.contact_page_outlined,
                      title: _profileLabel(context, 'Profile Details'),
                      subtitle: _profileLabel(context, 'Personal & academic information'),
                      onTap: () => Navigator.push(context, _smoothRoute(
                        ProfileDetailsScreen(userId: currentUser.uid),
                      )),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  TrustPassportCard(userId: currentUser.uid),
                  const SizedBox(height: 12),
                  Card(child: ListTile(
                    leading: const Icon(Icons.verified_user_outlined),
                    title: Text(AppLanguage.isBangla ? 'শিক্ষার্থী যাচাই' : 'Student verification'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StudentVerificationScreen())),
                  )),

                  const SizedBox(height: 14),

                  _reveal(
                    _buildRatingSection(currentUser.uid),
                    begin: 0.26,
                    end: 0.58,
                  ),

                  const SizedBox(height: 29),

                  _reveal(
                    _buildSectionHeader(
                      eyebrow: _profileLabel(context, 'MARKETPLACE'),
                      title: _profileLabel(context, 'Your activity'),
                    ),
                    begin: 0.34,
                    end: 0.62,
                  ),

                  const SizedBox(height: 12),

                  _reveal(
                    _buildMenuContainer(
                      children: [
                        _buildMenuItem(
                          icon: Icons.inventory_2_outlined,
                          title: _profileLabel(context, 'My Listings'),
                          subtitle:
                              _profileLabel(context, 'Manage the materials you have listed'),
                          onTap: _openMyListings,
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon: Icons.shopping_cart_outlined,
                          title: _profileLabel(context, 'My Cart'),
                          subtitle: _profileLabel(context, 'Review materials and place orders'),
                          onTap: _openCart,
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon: Icons.history_rounded,
                          title: AppLanguage.isBangla ? 'ক্যাম্পাস কার্যক্রম' : 'My campus activity',
                          subtitle: AppLanguage.isBangla ? 'ধার, বিনিময় ও অন্যান্য কার্যক্রম' : 'Loans, swaps and other campus requests',
                          onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const CommunicationHub(view: CommunicationView.activity))),
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon: Icons.favorite_border_rounded,
                          title: _profileLabel(context, 'Favorites'),
                          subtitle:
                              _profileLabel(context, 'Materials you have saved for later'),
                          onTap: _openFavorites,
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon:
                              Icons.chat_bubble_outline_rounded,
                          title: _profileLabel(context, 'Messages'),
                          subtitle:
                              _profileLabel(context, 'Conversations with buyers and sellers'),
                          onTap: _openMessages,
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon:
                              Icons.notifications_none_rounded,
                          title: _profileLabel(context, 'Notifications'),
                          subtitle:
                              _profileLabel(context, 'Order and marketplace updates'),
                          onTap: _openNotifications,
                        ),
                      ],
                    ),
                    begin: 0.40,
                    end: 0.70,
                  ),

                  const SizedBox(height: 29),

                  _reveal(
                    _buildSectionHeader(
                      eyebrow: _profileLabel(context, 'ACCOUNT'),
                      title: _profileLabel(context, 'Personal settings'),
                    ),
                    begin: 0.48,
                    end: 0.74,
                  ),

                  const SizedBox(height: 12),

                  _reveal(
                    _buildMenuContainer(
                      children: [
                        _buildMenuItem(
                          icon: Icons.person_outline_rounded,
                          title: _profileLabel(context, 'Edit Profile'),
                          subtitle:
                              _profileLabel(context, 'Update your personal information'),
                          onTap: _openEditProfile,
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon: Icons.settings_outlined,
                          title: _profileLabel(context, 'Settings'),
                          subtitle:
                              _profileLabel(context, 'Security and app preferences'),
                          onTap: _openSettings,
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon: Icons.shield_outlined,
                          title: Localizations.localeOf(context).languageCode == 'bn' ? 'নিরাপত্তা কেন্দ্র' : 'Safety Center',
                          subtitle: Localizations.localeOf(context).languageCode == 'bn' ? 'রিপোর্ট, অভিযোগ ও ব্লক তালিকা' : 'Reports, disputes and blocked students',
                          onTap: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const SafetyCenter())),
                        ),
                      ],
                    ),
                    begin: 0.53,
                    end: 0.79,
                  ),

                  const SizedBox(height: 29),

                  _reveal(
                    _buildSectionHeader(
                      eyebrow: _profileLabel(context, 'LEARN & SUPPORT'),
                      title: _profileLabel(context, 'Wastealth resources'),
                    ),
                    begin: 0.59,
                    end: 0.83,
                  ),

                  const SizedBox(height: 12),

                  _reveal(
                    _buildMenuContainer(
                      children: [
                        _buildMenuItem(
                          icon: Icons.recycling_rounded,
                          title: _profileLabel(context, 'Recycle Tips'),
                          subtitle:
                              _profileLabel(context, 'Prepare materials for better reuse'),
                          onTap: _openRecycleTips,
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon: Icons.help_outline_rounded,
                          title: _profileLabel(context, 'Help & Support'),
                          subtitle:
                              _profileLabel(context, 'Get help using Wastealth'),
                          onTap: _openHelpSupport,
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon: Icons.info_outline_rounded,
                          title: _profileLabel(context, 'About Wastealth'),
                          subtitle:
                              _profileLabel(context, 'Our circular marketplace mission'),
                          onTap: _openAbout,
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon: Icons.description_outlined,
                          title: _profileLabel(context, 'Terms & Conditions'),
                          subtitle:
                              _profileLabel(context, 'Marketplace terms of use'),
                          onTap: _openTermsConditions,
                        ),
                        _divider(),
                        _buildMenuItem(
                          icon: Icons.shield_outlined,
                          title: _profileLabel(context, 'Privacy Policy'),
                          subtitle:
                              _profileLabel(context, 'How your information is handled'),
                          onTap: _openPrivacyPolicy,
                        ),
                      ],
                    ),
                    begin: 0.64,
                    end: 0.88,
                  ),

                  const SizedBox(height: 27),

                  _reveal(
                    _buildLogoutButton(),
                    begin: 0.72,
                    end: 0.94,
                  ),

                  const SizedBox(height: 27),

                  _reveal(
                    _buildBrandFooter(),
                    begin: 0.78,
                    end: 1.00,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
          if (widget.onBack != null || Navigator.of(context).canPop())
            BackButton(color: _deepOlive, onPressed: widget.onBack),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _profileLabel(context, 'YOUR SPACE'),
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.7,
                  fontWeight: FontWeight.w700,
                  color: _olive,
                ),
              ),
              SizedBox(height: 6),
              Text(
                _profileLabel(context, 'Profile'),
                style: TextStyle(
                  fontSize: 30,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  color: _deepOlive,
                ),
              ),
              SizedBox(height: 7),
              Text(
                _profileLabel(context, 'Your marketplace identity and activity.'),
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
          Container(
            width: 57,
            height: 57,
            decoration: BoxDecoration(
              color: _softOlive,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppAppearance.color(0xFFCFCCB9),
              ),
              boxShadow: [
                BoxShadow(
                  color: _deepOlive.withValues(alpha: 0.09),
                  blurRadius: 18,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Icon(
              Icons.person_outline_rounded,
              size: 28,
              color: _olive,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoggedOutState() {
    return Scaffold(
      backgroundColor: _background,
      appBar: widget.onBack != null || Navigator.of(context).canPop()
          ? AppBar(backgroundColor: _background,
              leading: BackButton(color: _deepOlive, onPressed: widget.onBack))
          : null,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _floating(
                  Container(
                    width: 98,
                    height: 98,
                    decoration: BoxDecoration(
                      color: _softOlive,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color:
                              _deepOlive.withValues(alpha: 0.08),
                          blurRadius: 22,
                          offset: const Offset(0, 9),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.person_off_outlined,
                      size: 43,
                      color: _olive,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                _profileLabel(context, 'You are not logged in'),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                _profileLabel(context, 'Log in to access your Wastealth profile and marketplace activity.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 23),
                SizedBox(
                  width: 185,
                  height: 51,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        _smoothRoute(
                          const LoginScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: _olive,
                      foregroundColor: _surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    child: Text(
                _profileLabel(context, 'Go to Login'),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingProfileCard() {
    return Container(
      width: double.infinity,
      height: 156,
      decoration: BoxDecoration(
        color: AppAppearance.heroSurface(dark: Theme.of(context).brightness == Brightness.dark),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Center(
        child: CircularProgressIndicator(
          color: AppAppearance.heroInk(dark: Theme.of(context).brightness == Brightness.dark),
        ),
      ),
    );
  }

  Widget _buildProfileCard({
    required String fullName,
    required String? avatarType,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final panel = dark ? const Color(0xFF302A23) : AppAppearance.moyaCard;
    final ink = dark ? const Color(0xFFF8F2E7) : AppAppearance.moyaInk;
    final muted = dark ? const Color(0xFFBDB3A2) : const Color(0xFF596047);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppAppearance.heroShadow(dark: dark),
            blurRadius: 25,
            offset: const Offset(0, 11),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -45,
            top: -58,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                color: _surface.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 7,
            bottom: -35,
            child: Icon(
              Icons.eco_outlined,
              size: 126,
              color: _surface.withValues(alpha: 0.055),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(19),
            child: Column(
              children: [
                Row(
                  children: [
                    _floating(
                      Container(
                        width: 74,
                        height: 74,
                        decoration: BoxDecoration(
                          color: _softOlive,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color:
                                _surface.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Icon(
                          switch (avatarType) {
                            'male' => Icons.face_rounded,
                            'female' => Icons.face_3_rounded,
                            _ => Icons.person_rounded,
                          },
                          size: 40,
                          color: _olive,
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text.raw(
                            fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: _surface.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(15),
                      child: InkWell(
                        onTap: _openEditProfile,
                        borderRadius: BorderRadius.circular(15),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: _surface.withValues(alpha: 0.075),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.recycling_rounded,
                        size: 17,
                        color: _warmGold,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                _profileLabel(context, 'Turning unused materials into useful resources.'),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(String userId) {
    return SummaryPages(
      scope: 'private-listings:$userId',
      labelEn: 'Listings', labelBn: 'লিস্টিং',
      query: FirebaseFirestore.instance.collection('listings').where('sellerId', isEqualTo: userId),
      builder: (context, listingDocs, listingControls) {
        return SummaryPages(
          scope: 'private-purchases:$userId',
          labelEn: 'Purchases', labelBn: 'কেনাকাটা',
          query: FirebaseFirestore.instance.collection('orders').where('buyerId', isEqualTo: userId),
          builder: (context, buyingDocs, buyingControls) {
                final int listings = listingDocs.where((doc) =>
                    (doc.data()['status'] ?? 'active').toString().toLowerCase() != 'inactive').length;

                // Distinct listings with any units sold (including partial sales).
                final int sold = listingDocs.where((doc) {
                  final data = doc.data();
                  final status = (data['status'] ?? 'active').toString().toLowerCase();
                  if (status == 'inactive') return false;
                  final initial = data['initialQuantity'] is num
                      ? (data['initialQuantity'] as num).toDouble()
                      : data['quantity'] is num
                          ? (data['quantity'] as num).toDouble()
                          : 0.0;
                  final available = data['availableQuantity'] is num
                      ? (data['availableQuantity'] as num).toDouble()
                      : data['quantity'] is num
                          ? (data['quantity'] as num).toDouble()
                          : 0.0;
                  return initial > available || status == 'sold' || status == 'sold_out';
                }).length;

                final int bought =
                    buyingDocs.where(
                          (document) {
                            final String status =
                                (document.data()['status'] ?? '')
                                    .toString()
                                    .trim()
                                    .toLowerCase();

                            return status == 'completed';
                          },
                        ).length;

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 18,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(
                      color: _border,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            _deepOlive.withValues(alpha: 0.055),
                        blurRadius: 18,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [Row(
                    children: [
                      Expanded(
                        child: _ProfileStat(
                          icon: Icons.inventory_2_outlined,
                          value: listings.toString(),
                          label: _profileLabel(context, 'Listings'),
                          onTap: _openMyListings,
                        ),
                      ),
                      const _VerticalDivider(),
                      Expanded(
                        child: _ProfileStat(
                          icon: Icons.north_east_rounded,
                          value: sold.toString(),
                          label: _profileLabel(context, 'Sold'),
                          onTap: _openSoldListings,
                        ),
                      ),
                      const _VerticalDivider(),
                      Expanded(
                        child: _ProfileStat(
                          icon: Icons.south_west_rounded,
                          value: bought.toString(),
                          label: _profileLabel(context, 'Bought'),
                          onTap: _openBoughtOrders,
                        ),
                      ),
                    ],
                  ),
                  Wrap(alignment: WrapAlignment.center, children: [listingControls, buyingControls]),
                  ]),
                );
          },
        );
      },
    );
  }

  Widget _buildRatingSection(String userId) {
    return SummaryPages(
      scope: 'private-reviews:$userId',
      labelEn: 'Reviews', labelBn: 'রিভিউ',
      query: FirebaseFirestore.instance.collection('reviews').where('reviewedUserId', isEqualTo: userId),
      builder: (context, reviews, controls) {
        double averageRating = 0;

        if (reviews.isNotEmpty) {
          double ratingTotal = 0;
          int validRatings = 0;

          for (final review in reviews) {
            final dynamic rawRating =
                review.data()['rating'];

            if (rawRating is num) {
              ratingTotal += rawRating.toDouble();
              validRatings++;
            } else {
              final double? parsed = double.tryParse(
                rawRating?.toString() ?? '',
              );

              if (parsed != null) {
                ratingTotal += parsed;
                validRatings++;
              }
            }
          }

          if (validRatings > 0) {
            averageRating =
                ratingTotal / validRatings;
          }
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _sand,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: AppAppearance.color(0xFFD8C3A6),
            ),
            boxShadow: [
              BoxShadow(
                color: _deepOlive.withValues(alpha: 0.04),
                blurRadius: 15,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [Row(
            children: [
              _floating(
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Icon(
                    Icons.star_rounded,
                    color: _warmGold,
                    size: 28,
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
                _profileLabel(context, 'Community rating'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      reviews.isEmpty
                          ? 'No reviews received yet'
                          : Localizations.localeOf(context).languageCode == 'bn'
                              ? '${reviews.length}টি রিভিউ পাওয়া গেছে'
                              : '${reviews.length} ${reviews.length == 1 ? 'review' : 'reviews'} received',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    reviews.isEmpty
                        ? '—'
                        : averageRating.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: _deepOlive,
                    ),
                  ),
                  if (reviews.isNotEmpty)
                    Text(
                _profileLabel(context, 'out of 5'),
                      style: TextStyle(
                        fontSize: 8.5,
                        color: _mutedText,
                      ),
                    ),
                ],
              ),
            ],
          ),
          controls,
          ]),
        );
      },
    );
  }

  Widget _buildSectionHeader({
    required String eyebrow,
    required String title,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: TextStyle(
            fontSize: 9,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w700,
            color: _olive,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _deepOlive,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuContainer({
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _border,
        ),
        boxShadow: [
          BoxShadow(
            color: _deepOlive.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: _softOlive.withValues(alpha: 0.45),
        highlightColor:
            _softOlive.withValues(alpha: 0.20),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: _paleOlive,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: _olive,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _deepOlive,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.3,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 29,
                height: 29,
                decoration: BoxDecoration(
                  color: _paleOlive,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: _olive,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() {
    return Padding(
      padding: EdgeInsets.only(
        left: 72,
        right: 14,
      ),
      child: Divider(
        height: 1,
        thickness: 1,
        color: _border,
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: OutlinedButton.icon(
        onPressed: _showLogoutDialog,
        icon: const Icon(
          Icons.logout_rounded,
          size: 19,
        ),
        label: Text(
                _profileLabel(context, 'Log Out'),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: _danger,
          backgroundColor:
              AppAppearance.color(0xFFF1E3DC),
          side: BorderSide(
            color: AppAppearance.color(0xFFD8B5AA),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandFooter() {
    return Center(
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.eco_rounded,
                size: 17,
                color: _olive,
              ),
              SizedBox(width: 5),
              Text(
                'Wastealth',
                style: TextStyle(
                  fontFamily: 'Erhofa',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _olive,
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Text(
                _profileLabel(context, 'Where Waste Finds Value.'),
            style: TextStyle(
              fontSize: 10.5,
              color: _mutedText,
            ),
          ),
          SizedBox(height: 5),
          Text(
                _profileLabel(context, 'Version 1.0.0'),
            style: TextStyle(
              fontSize: 9,
              color: AppAppearance.color(0xFF9A968A),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final VoidCallback onTap;

  const _ProfileStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _ProfileColors.paleOlive,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 17,
            color: _ProfileColors.olive,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: _ProfileColors.deepOlive,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            color: _ProfileColors.mutedText,
          ),
        ),
      ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Container(
      width: 1,
      height: 48,
      color: _ProfileColors.border,
    );
  }
}

abstract final class _ProfileColors {
  static Color get olive => AppAppearance.color(0xFF596047);
  static Color get deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get mutedText => AppAppearance.color(0xFF777468);
  static Color get border => AppAppearance.color(0xFFDCD1C1);
}