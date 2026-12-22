// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/widgets/wastealth_brand.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../../core/localization/ui_translations.dart';
import '../../core/localization/app_language.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'register_screen.dart';
import 'forgot_password_screen.dart';
import '../main_navigation/main_navigation_screen.dart';
import '../../services/google_auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  bool hidePassword = true;
  bool isLoading = false;

  static Color get _background => AppAppearance.color(0xFFF3EBDD);
  static Color get _surface => AppAppearance.color(0xFFF8F2E8);
  static Color get _olive => AppAppearance.color(0xFF596047);
  static Color get _deepOlive => AppAppearance.color(0xFF343A2B);
  static Color get _mutedText => AppAppearance.color(0xFF777468);
  static Color get _border => AppAppearance.color(0xFFDCD1C1);
  static Color get _softOlive => AppAppearance.color(0xFFD9D7C4);

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _deepOlive,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      );
  }

  void _goToRegister() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => const RegisterScreen(),
      ),
    );
  }

  void _goToForgotPassword() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => const ForgotPasswordScreen(),
      ),
    );
  }

  void _goToHome() {
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute<void>(
        builder: (context) => const MainNavigationScreen(),
      ),
      (route) => false,
    );
  }

  Future<void> _login() async {
    if (isLoading) return;

    final String email = emailController.text.trim();
    final String password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Please enter your email and password.');
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      _showMessage('Please enter a valid email address.');
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      isLoading = true;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      TextInput.finishAutofillContext(shouldSave: true);

      if (!mounted) return;
      _goToHome();
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-email':
          _showMessage('Please enter a valid email address.');
          break;
        case 'user-disabled':
          _showMessage('This account has been disabled.');
          break;
        case 'user-not-found':
          _showMessage('No account was found with this email address.');
          break;
        case 'wrong-password':
        case 'invalid-credential':
          _showMessage('Incorrect email or password. Please try again.');
          break;
        case 'too-many-requests':
          _showMessage('Too many login attempts. Please try again later.');
          break;
        case 'network-request-failed':
          _showMessage('Network error. Please check your internet connection.');
          break;
        case 'operation-not-allowed':
          _showMessage('Email/password login is not enabled.');
          break;
        default:
          _showMessage((AppLanguage.isBangla ? 'Login failed. Please try again.' : (e.message ?? 'Login failed. Please try again.')));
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

  Future<void> _loginWithGoogle() async {
    if (isLoading) return;

    FocusScope.of(context).unfocus();

    setState(() {
      isLoading = true;
    });

    try {
      final user = await GoogleAuthService.instance.signIn();

      if (user != null && mounted) {
        _goToHome();
      }
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) {
        _showMessage(
          'Google Sign-In failed: ${e.description ?? e.code.name}',
        );
      }
    } on FirebaseAuthException catch (e) {
      _showMessage((AppLanguage.isBangla ? 'Google authentication failed.' : (e.message ?? 'Google authentication failed.')));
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
      body: SafeArea(
        child: AutofillGroup(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: 26,
              vertical: 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Align(alignment: Alignment.centerRight, child: AppPreferenceActions()),
                const SizedBox(height: 15),
                Center(
                  child: WastealthBrandMark(size: 120),
                ),
                const SizedBox(height: 22),
                 Text(
                  'Welcome Back',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: _deepOlive,
                  ),
                ),
                const SizedBox(height: 8),
                 Text(
                  'Sign in to your campus marketplace.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 30),
                _buildLabel('Email'),
                const SizedBox(height: 9),
                TextField(
                  controller: emailController,
                  focusNode: _emailFocusNode,
                  enabled: !isLoading,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  autofillHints: const [
                    AutofillHints.username,
                    AutofillHints.email,
                  ],
                  onSubmitted: (_) {
                    _passwordFocusNode.requestFocus();
                  },
                  decoration: _inputDecoration(
                    hintText: UiTranslations.translate('Enter your email'),
                    icon: Icons.email_outlined,
                  ),
                ),
                const SizedBox(height: 21),
                _buildLabel('Password'),
                const SizedBox(height: 9),
                TextField(
                  controller: passwordController,
                  focusNode: _passwordFocusNode,
                  enabled: !isLoading,
                  obscureText: hidePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) {
                    if (!isLoading) _login();
                  },
                  decoration: _inputDecoration(
                    hintText: UiTranslations.translate('Enter your password'),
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
                        color: _mutedText,
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isLoading ? null : _goToForgotPassword,
                    child: Text(
                      'Forgot Password?',
                      style: TextStyle(
                        color: _olive,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 55),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      backgroundColor: _olive,
                      foregroundColor: _surface,
                      disabledBackgroundColor:
                          _olive.withValues(alpha: 0.65),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    child: isLoading
                        ?  SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: _surface,
                            ),
                          )
                        : const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 19),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: _softOlive.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: _olive,
                        size: 20,
                      ),
                      SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          'Stay signed in on this device until you choose to log out.',
                          style: TextStyle(
                            color: _deepOlive,
                            fontSize: 11,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                 Row(
                  children: [
                    Expanded(child: Divider(color: _border)),
                    Flexible(
                      flex: 4,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 13),
                        child: Text(
                          'or continue with',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _mutedText,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: _border)),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: isLoading ? null : _loginWithGoogle,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 53),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      backgroundColor: _surface,
                      side: BorderSide(color: _border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.g_mobiledata_rounded, size: 30, color: _deepOlive),
                        const SizedBox(width: 8),
                        Flexible(child: Text(
                          'Continue with Google',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _deepOlive, fontWeight: FontWeight.w700),
                        )),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 27),
                // Keep the same inline appearance when space permits; wrap
                // naturally on narrow screens and at larger text scales.
                Center(child: Wrap(
                  key: const ValueKey('login-account-actions'),
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                     Text(
                      "Don't have an account?",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _mutedText,
                        fontSize: 12,
                      ),
                    ),
                    TextButton(
                      onPressed: isLoading ? null : _goToRegister,
                      child: Text(
                        'Create Account',
                        style: TextStyle(
                          color: _olive,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                )),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: _deepOlive,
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
        color: _mutedText,
        fontSize: 13,
      ),
      prefixIcon: Icon(icon, color: _olive),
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
          color: _olive,
          width: 1.5,
        ),
      ),
    );
  }
}