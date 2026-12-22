// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/release/online_mutation.dart';
import '../../core/release/profile_edit_merge.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen>
    with TickerProviderStateMixin {
  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);
  static Color get _paleOlive => AppAppearance.color(0xFFE8E4D5);
  static Color get _warmGold => AppAppearance.color(0xFFC5A56A);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _danger => AppAppearance.color(0xFF9C514B);

  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>();

  final TextEditingController _nameController =
      TextEditingController();
  final TextEditingController _emailController =
      TextEditingController();
  final TextEditingController _phoneController =
      TextEditingController();
  final TextEditingController _locationController =
      TextEditingController();
  final TextEditingController _bioController =
      TextEditingController();

  late final AnimationController _entranceController;
  late final AnimationController _floatController;
  late final Animation<double> _floatAnimation;

  bool _isLoading = true;
  bool _isSaving = false;
  bool _avatarBusy = false;
  bool _nameLocked = true;
  String _avatarType = 'neutral';
  String? _loadedUid;
  Map<String, String>? _originalFields;

  String _fieldValue(Map<String, dynamic> data, String field) =>
      (data[field] ?? '').toString().trim();

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2900),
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

    _floatController.repeat(reverse: true);
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _bioController.dispose();
    _entranceController.dispose();
    _floatController.dispose();
    super.dispose();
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
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      );
  }

  Future<void> _loadProfile() async {
    try {
      final User? user =
          FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        _showMessage((AppLanguage.isBangla ? 'আপনি লগইন করেননি।' : 'You are not logged in.'));
        return;
      }

      final document = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server));

      if (!mounted) return;

      final verification = await FirebaseFirestore.instance.collection('student_verifications').doc(user.uid).get(const GetOptions(source: Source.server));
      if (!mounted) return;
      OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
      final verified = verification.data();
      final expiry = verified?['validUntil'];
      _nameLocked = verified?['status'] == 'approved' && expiry is Timestamp && expiry.toDate().isAfter(DateTime.now());
      final Map<String, dynamic>? data = document.data();
      if (data == null || document.metadata.hasPendingWrites) throw StateError('Profile unavailable');
      _loadedUid = user.uid;
      _originalFields = {for (final field in ['fullName', 'location', 'bio']) field: _fieldValue(data, field)};

      _nameController.text =
          (data['fullName'] ?? user.displayName ?? '')
              .toString();

      _emailController.text =
          (user.email ?? data['email'] ?? '').toString();

      _phoneController.text =
          (data['phone'] ?? '').toString();

      _locationController.text =
          (data['location'] ?? '').toString();

      _bioController.text =
          (data['bio'] ?? '').toString();

      _avatarType = const ['male', 'female', 'neutral'].contains(data['avatarType']) ? data['avatarType'] as String : 'neutral';
      setState(() => _isLoading = false);
      _entranceController.forward();
    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(
        e.message ?? (AppLanguage.isBangla ? 'আপনার প্রোফাইল লোড করা যাচ্ছে না।' : 'Unable to load your profile.'),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage((AppLanguage.isBangla ? 'আপনার প্রোফাইল লোড করা যাচ্ছে না।' : 'Unable to load your profile.'));
    }
  }

  Future<void> _saveProfile() async {
    if (_isSaving || _isLoading || _avatarBusy) return;

    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage((AppLanguage.isBangla ? 'আপনি লগইন করেননি।' : 'You are not logged in.'));
      return;
    }

    final original = _originalFields;
    if (user.uid != _loadedUid || original == null) {
      _showMessage(AppLanguage.isBangla ? 'প্রোফাইল আবার খুলুন।' : 'Reopen your profile.');
      return;
    }
    setState(() => _isSaving = true);

    try {
      final proposed = <String, String>{
        'fullName': _nameController.text.trim(),
        'location': _locationController.text.trim(),
        'bio': _bioController.text.trim(),
      };
      final db = FirebaseFirestore.instance;
      final privateRef = db.collection('users').doc(user.uid);
      final publicRef = db.collection('public_profiles').doc(user.uid);
      final result = await db.runTransaction((tx) async {
        OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
        final current = await OnlineMutation.read(tx, privateRef);
        final public = await tx.get(publicRef);
        final merged = <String, String>{
          for (final field in ['fullName', 'location', 'bio'])
            field: field == 'fullName' && _nameLocked
                ? _fieldValue(current, field)
                : ProfileEditMerge.resolve(original[field]!, _fieldValue(current, field), proposed[field]!),
        };
        final nameChanged = !_nameLocked && merged['fullName'] != _fieldValue(current, 'fullName');
        OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
        tx.update(privateRef, {
          if (nameChanged) 'fullName': merged['fullName'],
          'location': merged['location'], 'bio': merged['bio'],
          'updatedAt': FieldValue.serverTimestamp(),
        });
        tx.set(publicRef, {
          'uid': user.uid,
          if (nameChanged || !public.exists) 'fullName': merged['fullName'],
          'location': merged['location'], 'bio': merged['bio'],
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return (fields: merged, nameChanged: nameChanged);
      });
      OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
      if (!mounted) return;
      _originalFields = result.fields;
      _nameController.text = result.fields['fullName']!;
      _locationController.text = result.fields['location']!;
      _bioController.text = result.fields['bio']!;
      if (result.nameChanged) {
        try {
          await user.updateDisplayName(result.fields['fullName']);
        } catch (_) {
          if (!mounted) return;
          setState(() => _isSaving = false);
          _showMessage(AppLanguage.isBangla
              ? 'প্রোফাইল সংরক্ষিত। লগইন নাম সিঙ্ক নিশ্চিত হয়নি।'
              : 'Profile saved. Login display-name sync was not confirmed.');
          return;
        }
      }

      OnlineMutation.requireAccount(user.uid, FirebaseAuth.instance.currentUser?.uid);
      if (!mounted) return;

      setState(() => _isSaving = false);
      await _showSuccessDialog();
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() => _isSaving = false);
      _showMessage(
        e.message ?? (AppLanguage.isBangla ? 'আপনার প্রোফাইল আপডেট করা যাচ্ছে না।' : 'Unable to update your profile.'),
      );
    } on StateError catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage(AppLanguage.isBangla
          ? 'প্রোফাইল বা অ্যাকাউন্ট বদলেছে। আবার খুলে পরিবর্তন যাচাই করুন।'
          : 'Profile or account changed. Reopen and review before saving.');
    } catch (_) {
      if (!mounted) return;

      setState(() => _isSaving = false);
      _showMessage(
        (AppLanguage.isBangla ? 'প্রোফাইল আপডেট করা যায়নি। আবার চেষ্টা করুন।' : 'Unable to update your profile. Please try again.'),
      );
    }
  }

  Future<void> _showSuccessDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _background,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: _border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                 CircleAvatar(
                  radius: 36,
                  backgroundColor: _softOlive,
                  child: Icon(
                    Icons.check_rounded,
                    size: 36,
                    color: _olive,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  (AppLanguage.isBangla ? 'প্রোফাইল আপডেট হয়েছে' : 'Profile updated'),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  (AppLanguage.isBangla ? 'আপনার প্রোফাইলের তথ্য সফলভাবে সংরক্ষিত হয়েছে।' : 'Your profile information has been saved successfully.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _mutedText,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _olive,
                      foregroundColor: _surface,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(16),
                      ),
                    ),
                    child: Text((AppLanguage.isBangla ? 'সম্পন্ন' : 'Done')),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData get _avatarIcon => switch (_avatarType) {
    'male' => Icons.face_rounded,
    'female' => Icons.face_3_rounded,
    _ => Icons.person_rounded,
  };

  Future<void> _selectAvatar(String value) async {
    if (_avatarBusy || _isSaving || _isLoading) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showMessage(AppLanguage.isBangla ? 'প্রথমে লগইন করুন।' : 'Please log in first.');
      return;
    }
    if (_loadedUid != user.uid || _originalFields == null) {
      _showMessage(AppLanguage.isBangla ? 'প্রোফাইল আবার খুলুন।' : 'Reopen your profile.');
      return;
    }
    final originalAvatar = _avatarType;
    setState(() => _avatarBusy = true);
    try {
      final db = FirebaseFirestore.instance;
      final privateRef = db.collection('users').doc(user.uid);
      final publicRef = db.collection('public_profiles').doc(user.uid);
      await OnlineMutation.run(user.uid, (tx) async {
        final current = await OnlineMutation.read(tx, privateRef);
        final public = await tx.get(publicRef);
        final freshAvatar = const ['male', 'female', 'neutral'].contains(current['avatarType'])
            ? current['avatarType'] as String : 'neutral';
        if (freshAvatar != originalAvatar && freshAvatar != value) {
          throw StateError('Avatar changed. Reopen your profile.');
        }
        tx.update(privateRef, {'avatarType': value});
        tx.set(publicRef, {
          'uid': user.uid,
          if (!public.exists) 'fullName': _fieldValue(current, 'fullName'),
          'avatarType': value,
        }, SetOptions(merge: true));
      });
      if (!mounted) return;
      setState(() => _avatarType = value);
      _showMessage(AppLanguage.isBangla ? 'অ্যাভাটার সংরক্ষণ করা হয়েছে।' : 'Avatar saved successfully.');
    } on FirebaseException catch (e) {
      if (!mounted) return;
      final denied = e.code == 'permission-denied';
      _showMessage(denied
          ? (AppLanguage.isBangla
              ? 'অ্যাভাটার সংরক্ষণের অনুমতি নেই। আবার লগইন করে চেষ্টা করুন।'
              : 'Not permitted to save this avatar. Sign in again and retry.')
          : (AppLanguage.isBangla
              ? 'অ্যাভাটার সংরক্ষণ করা যায়নি। আবার চেষ্টা করুন।'
              : 'Could not save avatar. Please try again.'));
    } catch (_) {
      if (mounted) _showMessage(AppLanguage.isBangla ? 'অ্যাভাটার সংরক্ষণ করা যায়নি।' : 'Could not save avatar.');
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  void _showPhotoInformation() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(AppLanguage.isBangla ? 'প্রোফাইল অ্যাভাটার' : 'Profile Avatar', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: _deepOlive)),
            const SizedBox(height: 8),
            Text(AppLanguage.isBangla ? 'আপনার পছন্দের অ্যাভাটার নির্বাচন করুন।' : 'Choose your preferred avatar.'),
            const SizedBox(height: 16),
            for (final option in [
              ('male', Icons.face_rounded, 'পুরুষ', 'Male'),
              ('female', Icons.face_3_rounded, 'নারী', 'Female'),
              ('neutral', Icons.person_rounded, 'সাধারণ', 'Neutral'),
            ])
              ListTile(
                leading: Icon(option.$2, color: _olive),
                title: Text(AppLanguage.isBangla ? option.$3 : option.$4),
                trailing: _avatarType == option.$1 ?  Icon(Icons.check_circle, color: _olive) : null,
                onTap: () { Navigator.pop(sheetContext); _selectAvatar(option.$1); },
              ),
          ]),
        ),
      ),
    );
  }

  Widget _staggeredSection({
    required double start,
    required Widget child,
  }) {
    final double end =
        (start + 0.28).clamp(0.0, 1.0);

    final Animation<double> fade = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(
        start,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    final Animation<Offset> slide = Tween<Offset>(
      begin: const Offset(0, 0.07),
      end: Offset.zero,
    ).animate(fade);

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(),
              Expanded(
                child: _isLoading
                    ? _buildLoadingState()
                    : Form(
                        key: _formKey,
                        child: ListView(
                          physics:
                              const BouncingScrollPhysics(),
                          padding:
                              const EdgeInsets.fromLTRB(
                            18,
                            10,
                            18,
                            40,
                          ),
                          children: [
                            _staggeredSection(
                              start: 0.04,
                              child: _buildHero(),
                            ),
                            const SizedBox(height: 23),
                            _staggeredSection(
                              start: 0.14,
                              child: _buildSectionHeader(
                                eyebrow: (AppLanguage.isBangla ? 'অ্যাকাউন্টের তথ্য' : 'ACCOUNT DETAILS'),
                                title: (AppLanguage.isBangla ? 'ব্যক্তিগত তথ্য' : 'Personal information'),
                                description:
                                    (AppLanguage.isBangla ? 'নিরাপত্তার জন্য আপনার অ্যাকাউন্টের ইমেইল ও ফোন নম্বর পরিবর্তন করা যাবে না।' : 'Your account email and phone number are fixed for security.'),
                              ),
                            ),
                            const SizedBox(height: 13),
                            _staggeredSection(
                              start: 0.23,
                              child: _buildPersonalCard(),
                            ),
                            const SizedBox(height: 22),
                            _staggeredSection(
                              start: 0.34,
                              child: _buildSectionHeader(
                                eyebrow:
                                    (AppLanguage.isBangla ? 'মার্কেটপ্লেস প্রোফাইল' : 'MARKETPLACE PROFILE'),
                                title: (AppLanguage.isBangla ? 'আপনার পরিচিতি' : 'Your presence'),
                                description:
                                    (AppLanguage.isBangla ? 'অন্যদের আপনার সম্পর্কে জানতে সাহায্য করতে অবস্থান ও পরিচিতি আপডেট করুন।' : 'Update your location and bio to help others know you.'),
                              ),
                            ),
                            const SizedBox(height: 13),
                            _staggeredSection(
                              start: 0.42,
                              child: _buildMarketplaceCard(),
                            ),
                            const SizedBox(height: 17),
                            _staggeredSection(
                              start: 0.51,
                              child: _buildAccountNotice(),
                            ),
                            const SizedBox(height: 20),
                            _staggeredSection(
                              start: 0.60,
                              child: _buildSaveButton(),
                            ),
                          ],
                        ),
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
      padding: const EdgeInsets.fromLTRB(
        15,
        12,
        15,
        8,
      ),
      child: Row(
        children: [
          _PressableScale(
            onTap: _isSaving
                ? null
                : () => Navigator.pop(context),
            child: Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: _surface,
                shape: BoxShape.circle,
                border: Border.all(color: _border),
              ),
              child: Icon(
                Icons.arrow_back_rounded,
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
                  (AppLanguage.isBangla ? 'আপনার অ্যাকাউন্ট' : 'YOUR ACCOUNT'),
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                    color: _olive,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  (AppLanguage.isBangla ? 'প্রোফাইল সম্পাদনা' : 'Edit profile'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
              ],
            ),
          ),
           Icon(
            Icons.manage_accounts_outlined,
            size: 25,
            color: _olive,
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: CircularProgressIndicator(
        color: _olive,
      ),
    );
  }

  Widget _buildHero() {
    final String name =
        _nameController.text.trim();

    final String email =
        _emailController.text.trim();

    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            _floatAnimation.value * 0.45,
          ),
          child: child,
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          color: _deepOlive,
          borderRadius: BorderRadius.circular(29),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.16,
              ),
              blurRadius: 25,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 79,
                      height: 79,
                      decoration: BoxDecoration(
                        color: _softOlive,
                        borderRadius:
                            BorderRadius.circular(23),
                      ),
                      child: Icon(_avatarIcon, size: 45, color: _olive),
                    ),
                    Positioned(
                      right: -5,
                      bottom: -5,
                      child: _PressableScale(
                        onTap: _avatarBusy ? null : _showPhotoInformation,
                        child: Container(
                          width: 31,
                          height: 31,
                          decoration: BoxDecoration(
                            color: _warmGold,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.edit_outlined,
                            size: 17,
                            color: _deepOlive,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                       Text(
                        'YOUR IDENTITY',
                        style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 1.3,
                          color: _warmGold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        name.isEmpty
                            ? 'Wastealth User'
                            : name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: _surface,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text.raw(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: _surface.withValues(
                            alpha: 0.75,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _surface.withValues(
                  alpha: 0.09,
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: _softOlive,
                    size: 19,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your email and phone are protected account details.',
                      style: TextStyle(
                        color: _surface,
                        fontSize: 11,
                        height: 1.5,
                      ),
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

  Widget _buildSectionHeader({
    required String eyebrow,
    required String title,
    required String description,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: TextStyle(
              color: _olive,
              fontSize: 9,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: TextStyle(
              color: _deepOlive,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            description,
            style: TextStyle(
              color: _mutedText,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalCard() {
    return _formCard(
      children: [
        _buildTextField(
          controller: _nameController,
          label: (AppLanguage.isBangla ? 'প্রদর্শিত নাম (যাচাইকৃত নাম নয়)' : 'Display name (not verified name)'),
          readOnly: _nameLocked,
          hint: 'Enter your full name',
          icon: Icons.person_outline_rounded,
          textCapitalization:
              TextCapitalization.words,
          validator: (value) {
            if (_nameLocked) return null;
            final String name = value?.trim() ?? '';

            if (name.isEmpty) {
              return 'Please enter your full name.';
            }

            if (name.length < 2) {
              return 'Name is too short.';
            }

            return null;
          },
        ),
        _lockedNote(AppLanguage.isBangla ? 'যাচাইকৃত একাডেমিক নাম আলাদা ও অপরিবর্তনীয়। সক্রিয় অনুমোদনে প্রদর্শিত নামও লক থাকে।' : 'Verified academic name is separate and read-only. Display name is also locked during active approval.'),
        _fieldDivider(),
        _buildTextField(
          controller: _emailController,
          label: (AppLanguage.isBangla ? 'ইমেইল ঠিকানা' : 'Email address'),
          hint: (AppLanguage.isBangla ? 'আপনার নিবন্ধিত ইমেইল' : 'Your registered email'),
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          readOnly: true,
        ),
        _lockedNote(
          (AppLanguage.isBangla ? 'আপনার নিবন্ধিত ইমেইল ঠিকানা পরিবর্তন করা যাবে না।' : 'Your registered email address cannot be edited.'),
        ),
        _fieldDivider(),
        _buildTextField(
          controller: _phoneController,
          label: (AppLanguage.isBangla ? 'ফোন নম্বর' : 'Phone number'),
          hint: (AppLanguage.isBangla ? 'আপনার নিবন্ধিত ফোন নম্বর' : 'Your registered phone number'),
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          readOnly: true,
        ),
        _lockedNote(
          (AppLanguage.isBangla ? 'আপনার নিবন্ধিত ফোন নম্বর পরিবর্তন করা যাবে না।' : 'Your registered phone number cannot be edited.'),
        ),
      ],
    );
  }

  Widget _buildMarketplaceCard() {
    return _formCard(
      children: [
        _buildTextField(
          controller: _locationController,
          label: 'Location',
          hint: 'Example: Dhaka, Bangladesh',
          icon: Icons.location_on_outlined,
          textCapitalization:
              TextCapitalization.words,
          validator: (value) {
            if (value == null ||
                value.trim().isEmpty) {
              return 'Please enter your location.';
            }
            return null;
          },
        ),
        _fieldDivider(),
        _buildTextField(
          controller: _bioController,
          label: (AppLanguage.isBangla ? 'সংক্ষিপ্ত পরিচিতি' : 'Bio'),
          hint:
              'Tell buyers and sellers about yourself',
          icon: Icons.notes_rounded,
          textCapitalization:
              TextCapitalization.sentences,
          maxLines: 4,
          maxLength: 160,
          validator: (value) {
            if ((value?.trim().length ?? 0) > 160) {
              return 'Bio cannot exceed 160 characters.';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _formCard({
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: _border),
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
      child: Column(children: children),
    );
  }

  Widget _fieldDivider() {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 49,
      color: _border,
    );
  }

  Widget _lockedNote(String message) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        50,
        0,
        4,
        10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Icon(
            Icons.lock_outline_rounded,
            size: 13,
            color: _mutedText,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 9,
                color: _mutedText,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization =
        TextCapitalization.none,
    int maxLines = 1,
    int? maxLength,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      maxLength: maxLength,
      validator: validator,
      readOnly: readOnly,
      showCursor: !readOnly,
      enableInteractiveSelection: !readOnly,
      enabled: !_isSaving,
      style: TextStyle(
        fontSize: 12.5,
        height: 1.35,
        color: readOnly ? _mutedText : _deepOlive,
      ),
      decoration: InputDecoration(
        labelText: UiTranslations.translate(label),
        hintText: UiTranslations.translate(hint),
        counterText: '',
        alignLabelWithHint: maxLines > 1,
        prefixIcon: Padding(
          padding: EdgeInsets.only(
            bottom: maxLines > 1 ? 65 : 0,
          ),
          child: Icon(
            icon,
            size: 19,
            color: readOnly ? _mutedText : _olive,
          ),
        ),
        suffixIcon: readOnly
            ?  Icon(
                Icons.lock_outline_rounded,
                size: 17,
                color: _mutedText,
              )
            : null,
        labelStyle: TextStyle(
          fontSize: 10.5,
          color: _mutedText,
        ),
        floatingLabelStyle: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: readOnly ? _mutedText : _olive,
        ),
        hintStyle: TextStyle(
          fontSize: 11.5,
          color: _mutedText.withValues(
            alpha: 0.65,
          ),
        ),
        filled: true,
        fillColor: readOnly
            ? _paleOlive.withValues(
                alpha: 0.46,
              )
            : _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: 17,
        ),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        errorStyle: TextStyle(
          fontSize: 9,
          color: _danger,
        ),
      ),
    );
  }

  Widget _buildAccountNotice() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _paleOlive,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: _softOlive,
            child: Icon(
              Icons.shield_outlined,
              color: _olive,
              size: 20,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  (AppLanguage.isBangla ? 'অ্যাকাউন্টের তথ্য' : 'Account information'),
                  style: TextStyle(
                    color: _deepOlive,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  (AppLanguage.isBangla ? 'আপনি নাম, অবস্থান ও পরিচিতি পরিবর্তন করতে পারবেন। নিবন্ধিত ইমেইল ও ফোন নম্বর অপরিবর্তিত থাকবে।' : 'You can update your name, location and bio. Your registered email and phone number remain unchanged.'),
                  style: TextStyle(
                    color: _mutedText,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            _floatAnimation.value * 0.25,
          ),
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: _border),
          boxShadow: [
            BoxShadow(
              color: _deepOlive.withValues(
                alpha: 0.06,
              ),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: _PressableScale(
            onTap: _isSaving ? null : _saveProfile,
            child: Container(
              decoration: BoxDecoration(
                color: _olive,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Center(
                child: _isSaving
                    ?  SizedBox(
                        width: 23,
                        height: 23,
                        child: CircularProgressIndicator(
                          color: _surface,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Row(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            color: _surface,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Text(
                            (AppLanguage.isBangla ? 'পরিবর্তন সংরক্ষণ করুন' : 'Save Changes'),
                            style: TextStyle(
                              color: _surface,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _PressableScale({
    required this.child,
    required this.onTap,
  });

  @override
  State<_PressableScale> createState() =>
      _PressableScaleState();
}

class _PressableScaleState
    extends State<_PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = true);
            },
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
            },
      onTapCancel: () {
        setState(() => _pressed = false);
      },
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}