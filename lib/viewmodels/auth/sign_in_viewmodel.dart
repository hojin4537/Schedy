import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignInViewModel extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Form controllers
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  // Form state
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  bool get obscurePassword => _obscurePassword;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // Password visibility toggle
  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  // Sign in method
  Future<UserCredential?> signIn() async {
    try {
      setLoading(true);
      clearError();

      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      if (result.user != null) {
        // 이메일 인증 여부 확인 및 처리 (기존 View 로직과 동일 동작 유지)
        User? user = _auth.currentUser;
        await user?.reload();

        if (user != null && user.emailVerified == false) {
          try {
            await user.sendEmailVerification();
          } catch (_) {}

          await _auth.signOut();
          setError('이메일 인증이 완료되지 않았습니다.\n메일의 링크를 누른 뒤 다시 로그인해주세요.\n(인증 메일을 다시 보냈어요)');
          return null;
        }

        // 검증된 사용자라면 Firestore에 인증 상태 동기화 + 마지막 로그인 갱신
        if (user != null && user.emailVerified == true) {
          await _firestore.collection('users').doc(user.uid).set({
            'emailVerified': true,
            'verifiedAt': FieldValue.serverTimestamp(),
            'lastLoginAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        return result;
      }
    } catch (e) {
      String errorMessage = '로그인 중 오류가 발생했습니다.';

      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'user-not-found':
            errorMessage = '존재하지 않는 이메일입니다.';
            break;
          case 'wrong-password':
            errorMessage = '비밀번호가 일치하지 않습니다.';
            break;
          case 'invalid-email':
            errorMessage = '이메일 형식이 올바르지 않습니다.';
            break;
          case 'user-disabled':
            errorMessage = '비활성화된 계정입니다.';
            break;
          case 'too-many-requests':
            errorMessage = '너무 많은 로그인 시도가 있었습니다. 잠시 후 다시 시도해주세요.';
            break;
          default:
            errorMessage = '로그인 중 오류가 발생했습니다: ${e.message}';
        }
      }

      setError(errorMessage);
    } finally {
      setLoading(false);
    }
    return null;
  }

  Future<UserCredential?> signInWithCredentials({
    required String email,
    required String password,
  }) async {
    try {
      setLoading(true);
      clearError();

      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (result.user != null) {
        User? user = _auth.currentUser;
        await user?.reload();

        if (user != null && user.emailVerified == false) {
          try {
            await user.sendEmailVerification();
          } catch (_) {}

          await _auth.signOut();
          setError('이메일 인증이 완료되지 않았습니다.\n메일의 링크를 누른 뒤 다시 로그인해주세요.\n(인증 메일을 다시 보냈어요)');
          return null;
        }

        if (user != null && user.emailVerified == true) {
          await _firestore.collection('users').doc(user.uid).set({
            'emailVerified': true,
            'verifiedAt': FieldValue.serverTimestamp(),
            'lastLoginAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        return result;
      }
    } catch (e) {
      String errorMessage = '로그인에 실패했습니다.';
      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'user-not-found':
            errorMessage = '존재하지 않는 이메일입니다.';
            break;
          case 'wrong-password':
            errorMessage = '비밀번호가 일치하지 않습니다.';
            break;
          case 'invalid-email':
            errorMessage = '이메일 형식이 올바르지 않습니다.';
            break;
          case 'user-disabled':
            errorMessage = '비활성화된 계정입니다.';
            break;
          case 'too-many-requests':
            errorMessage = '너무 많은 로그인 시도가 있었습니다. 잠시 후 다시 시도해주세요.';
            break;
          default:
            errorMessage = '로그인 중 오류가 발생했습니다: ${e.message}';
        }
      }
      setError(errorMessage);
    } finally {
      setLoading(false);
    }
    return null;
  }

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
