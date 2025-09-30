import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/auth/user_model.dart';

class EmailVerificationViewModel extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // State
  bool _isLoading = false;
  User? _tempUser;
  String? _errorMessage;
  bool _isEmailSent = false;

  // Getters
  bool get isLoading => _isLoading;
  User? get tempUser => _tempUser;
  String? get errorMessage => _errorMessage;
  bool get isEmailSent => _isEmailSent;

  @override
  void dispose() {
    super.dispose();
  }

  // Send verification email
  Future<void> sendVerificationEmail({
    required String email,
    required String password,
    required String name,
    bool linkGuest = false,
  }) async {
    try {
      setLoading(true);
      clearError();

      // Check current user state
      User? currentUser = _auth.currentUser;

      if (linkGuest && (currentUser?.isAnonymous ?? false)) {
        try {
          final credential = EmailAuthProvider.credential(
            email: email,
            password: password,
          );
          await currentUser!.linkWithCredential(credential);
          currentUser = _auth.currentUser;
        } on FirebaseAuthException catch (e) {
          if (e.code == 'credential-already-in-use') {
            setError('이미 사용 중인 이메일입니다. 기존 계정으로 로그인 후 데이터 연결을 진행해주세요.');
            return;
          }
          rethrow;
        }
      } else {
        // If no user or different account, try to sign in or create account
        if (currentUser == null || currentUser.email != email) {
          try {
            await _auth.signInWithEmailAndPassword(
              email: email,
              password: password,
            );
            currentUser = _auth.currentUser;
          } catch (e) {
            await _auth.createUserWithEmailAndPassword(
              email: email,
              password: password,
            );
            currentUser = _auth.currentUser;
          }
        }
      }

      if (currentUser != null) {
        _tempUser = currentUser;

        // Update display name
        await currentUser.updateDisplayName(name);

        // Send verification email
        await currentUser.sendEmailVerification();

        // Create or update user document in Firestore
        final userModel = UserModel(
          uid: currentUser.uid,
          email: email,
          name: name,
          emailVerified: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await _firestore
            .collection('users')
            .doc(currentUser.uid)
            .set(userModel.toFirestore(), SetOptions(merge: true));

        _isEmailSent = true;
        notifyListeners();
      }
    } catch (e) {
      setError('이메일 인증 중 오류가 발생했습니다: $e');
    } finally {
      setLoading(false);
    }
  }

  // Check email verification status
  Future<bool> checkEmailVerification() async {
    try {
      if (_tempUser != null) {
        await _tempUser!.reload();
        _tempUser = _auth.currentUser;

        if (_tempUser?.emailVerified == true) {
          // Update Firestore with verified status
          await _firestore.collection('users').doc(_tempUser!.uid).update({
            'emailVerified': true,
            'verifiedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

          return true;
        }
      }
      return false;
    } catch (e) {
      setError('이메일 인증 상태 확인 중 오류가 발생했습니다: $e');
      return false;
    }
  }

  // Resend verification email
  Future<void> resendVerificationEmail() async {
    try {
      if (_tempUser != null) {
        await _tempUser!.sendEmailVerification();
        _isEmailSent = true;
        notifyListeners();
      }
    } catch (e) {
      setError('이메일 재발송 중 오류가 발생했습니다: $e');
    }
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
