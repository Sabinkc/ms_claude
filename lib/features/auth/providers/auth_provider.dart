import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/errors/app_exception.dart';
import '../models/app_user.dart';
import '../repository/auth_repository.dart';

enum AuthStatus { loading, authenticated, unauthenticated, error }

/// Root of the app's auth state. [app_router] listens to [status]/[appUser]
/// to decide which role's home screen (or the login screen) to show.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository) {
    _subscription = _repository.authStateChanges.listen(_onAuthStateChanged);
  }

  final AuthRepository _repository;
  late final StreamSubscription<User?> _subscription;

  AuthStatus _status = AuthStatus.loading;
  AppUser? _appUser;
  String? _errorMessage;

  AuthStatus get status => _status;
  AppUser? get appUser => _appUser;
  String? get errorMessage => _errorMessage;

  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    if (firebaseUser == null) {
      _appUser = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    try {
      final user = await _repository.getCurrentAppUser();
      _appUser = user;
      _status = AuthStatus.authenticated;
    } on AppException catch (e) {
      _errorMessage = e.message;
      _status = AuthStatus.error;
    }
    notifyListeners();
  }

  /// Returns true on success. On failure, [errorMessage] is set and listeners
  /// are notified so the login screen can show it.
  Future<bool> login(String email, String password) async {
    _errorMessage = null;
    try {
      await _repository.login(email: email.trim(), password: password);
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() => _repository.logout();

  /// Re-fetches the current user's doc after a self-service profile edit
  /// (name/phone/photo), since [_appUser] is otherwise only refreshed on
  /// auth state changes, not on every Firestore write.
  Future<void> refreshAppUser() async {
    if (_appUser == null) return;
    _appUser = await _repository.getCurrentAppUser();
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
