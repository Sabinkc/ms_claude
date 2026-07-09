import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../errors/app_exception.dart';

/// Creates Auth users on behalf of the signed-in admin without disturbing the
/// admin's own session.
///
/// Calling `FirebaseAuth.instance.createUserWithEmailAndPassword` on the
/// default app signs the app in as the *new* user, which would kick the admin
/// out mid-session. Firebase's documented workaround is a second, separately
/// named [FirebaseApp] sharing the same project config - operations on its
/// [FirebaseAuth] instance never touch the default app's session.
///
/// This exists specifically because Cloud Functions (the normal way to do
/// admin-creates-user with the Admin SDK) isn't available on this project's
/// billing plan. See project memory "backend-infra-decisions" for why.
class SecondaryAuthService {
  static const String _secondaryAppName = 'AdminUserCreation';

  Future<FirebaseApp> _secondaryApp() async {
    try {
      return Firebase.app(_secondaryAppName);
    } on FirebaseException {
      return Firebase.initializeApp(
        name: _secondaryAppName,
        options: Firebase.app().options,
      );
    }
  }

  /// Creates a new Auth user with [email]/[password] and returns their uid.
  /// The currently signed-in admin's session is left untouched.
  Future<String> createUser({
    required String email,
    required String password,
  }) async {
    final app = await _secondaryApp();
    final secondaryAuth = FirebaseAuth.instanceFor(app: app);
    try {
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null) {
        throw const AppException('Could not create account. Please try again.');
      }
      return uid;
    } on FirebaseAuthException catch (e) {
      throw AppException(_messageFor(e));
    } finally {
      // Drop the secondary session; we only needed it to mint the account.
      await secondaryAuth.signOut();
    }
  }

  String _messageFor(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      default:
        return e.message ?? 'Could not create account. Please try again.';
    }
  }
}
