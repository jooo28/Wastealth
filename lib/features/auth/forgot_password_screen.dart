// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../../core/constants/app_appearance.dart';
import '../../core/widgets/app_preference_actions.dart';
import '../../core/localization/ui_translations.dart';
import '../../core/localization/app_language.dart';
import 'package:flutter/material.dart' hide Text, Icon;
import '../../core/localization/localized_text.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController emailController = TextEditingController();

  bool isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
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

  Future<void> _sendResetLink() async {
    final String email = emailController.text.trim();

    if (email.isEmpty) {
      _showMessage('Please enter your email address.');
      return;
    }

    if (!email.contains('@') || !email.contains('.')) {
      _showMessage('Please enter a valid email address.');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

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
            contentPadding: const EdgeInsets.fromLTRB(
              24,
              30,
              24,
              24,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppAppearance.color(0xFFDDEBDD),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.mark_email_read_outlined,
                    size: 36,
                    color: AppAppearance.color(0xFF2F6B4F),
                  ),
                ),
                const SizedBox(height: 20),
                 Text(
                  'Check Your Email',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppAppearance.color(0xFF18352A),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'We sent password reset instructions to $email. Please check your inbox and spam folder.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppAppearance.color(0xFF6B726D),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppAppearance.color(0xFF2F6B4F),
                      foregroundColor: AppAppearance.color(0xFFFFFFFF),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Back to Login',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      switch (e.code) {
        case 'invalid-email':
          _showMessage('Please enter a valid email address.');
          break;

        case 'user-disabled':
          _showMessage('This account has been disabled.');
          break;

        case 'too-many-requests':
          _showMessage(
            'Too many requests. Please wait a while and try again.',
          );
          break;

        case 'network-request-failed':
          _showMessage(
            'Network error. Please check your internet connection.',
          );
          break;

        default:
          _showMessage(
            (AppLanguage.isBangla ? 'Could not send reset email. Please try again.' : (e.message ?? 'Could not send reset email. Please try again.')),
          );
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      _showMessage(
        'Something went wrong. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Scaffold(
      backgroundColor: AppAppearance.color(0xFFF7F5EE),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 28,
            vertical: 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Align(alignment: Alignment.centerRight, child: AppPreferenceActions()),
              IconButton(
                onPressed: isLoading
                    ? null
                    : () {
                        Navigator.pop(context);
                      },
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppAppearance.color(0xFF18352A),
                ),
              ),

              const SizedBox(height: 35),

              Center(
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    color: AppAppearance.color(0xFFDDEBDD),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_reset_rounded,
                    size: 62,
                    color: AppAppearance.color(0xFF2F6B4F),
                  ),
                ),
              ),

              const SizedBox(height: 40),

               Text(
                'Forgot Password?',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: AppAppearance.color(0xFF18352A),
                ),
              ),

              const SizedBox(height: 10),

               Text(
                "Don't worry! Enter the email address linked to your account and we'll help you reset your password.",
                style: TextStyle(
                  fontSize: 15,
                  height: 1.6,
                  color: AppAppearance.color(0xFF6B726D),
                ),
              ),

              const SizedBox(height: 35),

               Text(
                'Email Address',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppAppearance.color(0xFF18352A),
                ),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: emailController,
                enabled: !isLoading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                onSubmitted: (_) {
                  if (!isLoading) {
                    _sendResetLink();
                  }
                },
                decoration: InputDecoration(
                  hintText: UiTranslations.translate('Enter your email'),
                  hintStyle: TextStyle(
                    color: AppAppearance.color(0xFF9A9F9B),
                    fontSize: 14,
                  ),
                  prefixIcon: Icon(
                    Icons.email_outlined,
                    color: AppAppearance.color(0xFF6B726D),
                  ),
                  filled: true,
                  fillColor: AppAppearance.color(0xFFFFFFFF),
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
                    borderSide: BorderSide(
                      color: AppAppearance.color(0xFFE7E8E4),
                    ),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: AppAppearance.color(0xFFE7E8E4),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: AppAppearance.color(0xFF2F6B4F),
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _sendResetLink,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppAppearance.color(0xFF2F6B4F),
                    foregroundColor: AppAppearance.color(0xFFFFFFFF),
                    disabledBackgroundColor:
                        AppAppearance.color(0xFF2F6B4F).withValues(alpha: 0.65),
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
                          'Send Reset Link',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 25),

              Center(
                child: TextButton.icon(
                  onPressed: isLoading
                      ? null
                      : () {
                          Navigator.pop(context);
                        },
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    size: 19,
                    color: AppAppearance.color(0xFF2F6B4F),
                  ),
                  label: Text(
                    'Back to Login',
                    style: TextStyle(
                      color: AppAppearance.color(0xFF2F6B4F),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}