import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/auth/auth_state_model.dart';

class AuthViewModel extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  AuthStateModel _authState = AuthStateModel();
  AuthStateModel get authState => _authState;

  User? get currentUser => _auth.currentUser;

  @override
  void dispose() {
    super.dispose();
  }

  void setLoading(bool isLoading) {
    _authState = _authState.copyWith(
      status: isLoading ? AuthStatus.loading : AuthStatus.initial,
      isLoading: isLoading,
    );
    notifyListeners();
  }

  void setError(String errorMessage) {
    _authState = _authState.copyWith(
      status: AuthStatus.error,
      errorMessage: errorMessage,
      isLoading: false,
    );
    notifyListeners();
  }

  void clearError() {
    _authState = _authState.copyWith(
      status: AuthStatus.initial,
      errorMessage: null,
    );
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      setLoading(true);
      await _auth.signOut();
      _authState = AuthStateModel(status: AuthStatus.unauthenticated);
      notifyListeners();
    } catch (e) {
      setError('로그아웃 중 오류가 발생했습니다: $e');
    }
  }

  void checkAuthState() {
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        if (user.emailVerified) {
          _authState = AuthStateModel(
            status: AuthStatus.authenticated,
            email: user.email,
            name: user.displayName,
          );
        } else {
          _authState = AuthStateModel(
            status: AuthStatus.emailVerificationRequired,
            email: user.email,
            name: user.displayName,
          );
        }
      } else {
        _authState = AuthStateModel(status: AuthStatus.unauthenticated);
      }
      notifyListeners();
    });
  }
}
