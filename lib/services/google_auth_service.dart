import 'profile_bootstrap.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthService {
  GoogleAuthService._();

  static final GoogleAuthService instance = GoogleAuthService._();

  bool _initialized = false;

  // google_sign_in 7.x cannot run its interactive authenticate() flow on the
  // web; Firebase Auth's own Google popup is the supported web path.
  GoogleAuthProvider _webProvider() =>
      GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'});

  /// Re-authenticate the *same* Google account before a sensitive action.
  /// Firebase rejects a different account with `user-mismatch`.
  Future<void> reauthenticate(User user) async {
    if (kIsWeb) {
      await user.reauthenticateWithPopup(_webProvider());
      return;
    }
    final credential = await requestCredential(fresh: true);
    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw FirebaseAuthException(code: 'user-mismatch');
    }
    await user.reauthenticateWithCredential(credential);
  }

  Future<OAuthCredential> requestCredential({bool fresh = false}) async {
    if (!_initialized) {
      await GoogleSignIn.instance.initialize();
      _initialized = true;
    }

    // Clear only the Google plugin session for a new interactive credential.
    // Do not sign out Firebase or disconnect/revoke the Google account.
    if (fresh) {
      await GoogleSignIn.instance.signOut();
    }

    final GoogleSignInAccount googleUser =
        await GoogleSignIn.instance.authenticate();

    final GoogleSignInAuthentication googleAuth =
        googleUser.authentication;

    final token = googleAuth.idToken;
    if (token == null || token.isEmpty) {
      throw FirebaseAuthException(code: 'missing-google-id-token');
    }
    return GoogleAuthProvider.credential(idToken: token);
  }

  Future<User?> signIn() async {
    final UserCredential result;
    if (kIsWeb) {
      result = await FirebaseAuth.instance.signInWithPopup(_webProvider());
    } else {
      final credential = await requestCredential();
      result = await FirebaseAuth.instance.signInWithCredential(credential);
    }

    final user = result.user;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'google-sign-in-failed',
        message: 'Could not sign in with Google.',
      );
    }

    await ProfileBootstrap.ensure(uid: user.uid, name: user.displayName ?? '',
      email: user.email ?? '', phone: user.phoneNumber ?? '');

    return user;
  }
}