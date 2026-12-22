// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../services/profile_bootstrap.dart';
import '../../core/notifications/push_notification_service.dart';
import '../../core/constants/app_appearance.dart';
import '../../core/widgets/wastealth_brand.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../../core/localization/app_language.dart';
import '../../core/localization/ui_translations.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../services/google_auth_service.dart';
import '../main_navigation/main_navigation_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool agreeToTerms = false;
  bool isLoading = false;

  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _green => AppAppearance.color(0xFF596047);
  static Color get _dark => AppAppearance.color(0xFF343A2B);
  static Color get _muted => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _register() async {
    if (isLoading) return;

    final String name = nameController.text.trim();
    final String email = emailController.text.trim();
    final String phone = phoneController.text.trim();
    final String password = passwordController.text;
    final String confirmPassword = confirmPasswordController.text;

    if (name.isEmpty ||
        email.isEmpty ||
        phone.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      _showMessage('Please fill in all fields.');
      return;
    }

    if (name.length < 2) {
      _showMessage('Please enter your full name.');
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      _showMessage('Please enter a valid email address.');
      return;
    }

    if (phone.length < 10) {
      _showMessage('Please enter a valid phone number.');
      return;
    }

    if (password.length < 6) {
      _showMessage('Password must be at least 6 characters.');
      return;
    }

    if (password != confirmPassword) {
      _showMessage('Passwords do not match.');
      return;
    }

    if (!agreeToTerms) {
      _showMessage(
        'Please agree to the Terms & Conditions and Privacy Policy.',
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = userCredential.user;

      if (user == null) {
        throw Exception('User account could not be created.');
      }

      await user.updateDisplayName(name);

      await ProfileBootstrap.ensure(uid: user.uid, name: name, email: email, phone: phone);

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: AppAppearance.color(0xFFFFFFFF),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: AppAppearance.color(0xFFDDEBDD),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: _green,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 18),
                 Text(
                  'Account Created!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: _dark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  (AppLanguage.isBangla ? 'অ্যাকাউন্ট তৈরি হয়েছে। লগইন করে প্রোফাইলে শিক্ষার্থী যাচাই সম্পন্ন করুন।' : 'Account created. Sign in and complete Student verification from Profile before buying or selling.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: _muted,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(dialogContext);

                      await PushNotificationService.instance.prepareSignOut();
                      await FirebaseAuth.instance.signOut();

                      if (!mounted) return;

                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: AppAppearance.color(0xFFFFFFFF),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Continue to Login',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          _showMessage(
            'An account already exists with this email address.',
          );
          break;
        case 'invalid-email':
          _showMessage('Please enter a valid email address.');
          break;
        case 'weak-password':
          _showMessage(
            'Your password is too weak. Please use a stronger password.',
          );
          break;
        case 'too-many-requests':
          _showMessage(AppLanguage.isBangla ? 'নিবন্ধনের সীমা অতিক্রম হয়েছে। পরে চেষ্টা করুন।' : 'Registration limit reached. Try again later.');
          break;
        case 'operation-not-allowed':
          _showMessage('Email/password registration is not enabled.');
          break;
        case 'network-request-failed':
          _showMessage(
            'Network error. Please check your internet connection.',
          );
          break;
        default:
          _showMessage(
            (AppLanguage.isBangla ? 'Registration failed. Please try again.' : (e.message ?? 'Registration failed. Please try again.')),
          );
      }
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        _showMessage(
          'Account was created, but the profile could not be saved.',
        );
      } else {
        _showMessage(
          (AppLanguage.isBangla ? 'Could not save your profile. Please try again.' : (e.message ?? 'Could not save your profile. Please try again.')),
        );
      }
    } catch (_) {
      _showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _registerWithGoogle() async {
    if (isLoading) return;

    if (!agreeToTerms) {
      _showMessage(
        'Please agree to the Terms & Conditions and Privacy Policy.',
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final user = await GoogleAuthService.instance.signIn();

      if (user != null && mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute<void>(
            builder: (context) => const MainNavigationScreen(),
          ),
          (route) => false,
        );
      }
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) {
        _showMessage(
          'Google Sign-In failed: ${e.description ?? e.code.name}',
        );
      }
    } on FirebaseAuthException catch (e) {
      _showMessage(e.code == 'too-many-requests'
          ? (AppLanguage.isBangla ? 'নিবন্ধনের সীমা অতিক্রম হয়েছে। পরে চেষ্টা করুন।' : 'Authentication limit reached. Try again later.')
          : (AppLanguage.isBangla ? 'Google authentication failed.' : (e.message ?? 'Google authentication failed.')));
    } on FirebaseException catch (e) {
      _showMessage((AppLanguage.isBangla ? 'Could not save your Google profile.' : (e.message ?? 'Could not save your Google profile.')));
    } catch (_) {
      _showMessage(
        'Google Sign-In failed. Check Firebase setup and try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        actions: const [AppPreferenceActions(), SizedBox(width: 8)],
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: isLoading
              ? null
              : () {
                  Navigator.pop(context);
                },
          icon: Icon(
            Icons.arrow_back_rounded,
            color: _dark,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: WastealthBrandMark(size: 100),
              ),
              const SizedBox(height: 14),
               Text(
                'Create Account',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: _dark,
                ),
              ),
              const SizedBox(height: 8),
               Text(
                'Join the student marketplace for Jagannath University.',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: _muted,
                ),
              ),
              const SizedBox(height: 30),
              _buildLabel('Full Name'),
              const SizedBox(height: 8),
              TextField(
                controller: nameController,
                enabled: !isLoading,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  hintText: UiTranslations.translate('Enter your full name'),
                  icon: Icons.person_outline_rounded,
                ),
              ),
              const SizedBox(height: 20),
              _buildLabel('Email'),
              const SizedBox(height: 8),
              TextField(
                controller: emailController,
                enabled: !isLoading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: _inputDecoration(
                  hintText: UiTranslations.translate('Enter your email'),
                  icon: Icons.email_outlined,
                ),
              ),
              const SizedBox(height: 20),
              _buildLabel('Phone Number'),
              const SizedBox(height: 8),
              TextField(
                controller: phoneController,
                enabled: !isLoading,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  hintText: UiTranslations.translate('Enter your phone number'),
                  icon: Icons.phone_outlined,
                ),
              ),
              const SizedBox(height: 20),
              _buildLabel('Password'),
              const SizedBox(height: 8),
              TextField(
                controller: passwordController,
                enabled: !isLoading,
                obscureText: hidePassword,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  hintText: UiTranslations.translate('Create a password'),
                  icon: Icons.lock_outline_rounded,
                  suffixIcon: IconButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            setState(() {
                              hidePassword = !hidePassword;
                            });
                          },
                    icon: Icon(
                      hidePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: _muted,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _buildLabel('Confirm Password'),
              const SizedBox(height: 8),
              TextField(
                controller: confirmPasswordController,
                enabled: !isLoading,
                obscureText: hideConfirmPassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  if (!isLoading) _register();
                },
                decoration: _inputDecoration(
                  hintText: UiTranslations.translate('Confirm your password'),
                  icon: Icons.lock_outline_rounded,
                  suffixIcon: IconButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            setState(() {
                              hideConfirmPassword = !hideConfirmPassword;
                            });
                          },
                    icon: Icon(
                      hideConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: _muted,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: agreeToTerms,
                      activeColor: _green,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      onChanged: isLoading
                          ? null
                          : (value) {
                              setState(() {
                                agreeToTerms = value ?? false;
                              });
                            },
                    ),
                  ),
                  const SizedBox(width: 10),
                   Expanded(
                    child: Text(
                      'I agree to the Terms & Conditions and Privacy Policy.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: AppAppearance.color(0xFFFFFFFF),
                    disabledBackgroundColor:
                        _green.withValues(alpha: 0.65),
                    disabledForegroundColor: AppAppearance.color(0xFFFFFFFF),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: isLoading
                      ?  SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppAppearance.color(0xFFFFFFFF),
                          ),
                        )
                      : const Text(
                          'Create Account',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 25),
               Row(
                children: [
                  Expanded(child: Divider(color: _border)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'or continue with',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: _border)),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton.icon(
                  onPressed: isLoading ? null : _registerWithGoogle,
                  icon: Icon(
                    Icons.g_mobiledata_rounded,
                    size: 30,
                    color: _dark,
                  ),
                  label: Text(
                    'Continue with Google',
                    style: TextStyle(
                      color: _dark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: _border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                   Text(
                    'Already have an account?',
                    style: TextStyle(color: _muted),
                  ),
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            Navigator.pop(context);
                          },
                    child: Text(
                      'Login',
                      style: TextStyle(
                        color: _green,
                        fontWeight: FontWeight.w700,
                      ),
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

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: _dark,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: UiTranslations.translate(hintText),
      hintStyle: TextStyle(
        color: AppAppearance.color(0xFF9A9F9B),
        fontSize: 14,
      ),
      prefixIcon: Icon(icon, color: _muted),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: _green,
          width: 1.5,
        ),
      ),
    );
  }
}