import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/auth/user_model.dart';

class SignUpViewModel extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Form controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmController = TextEditingController();

  // Form state
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _passwordError;
  String? _confirmPasswordError;
  bool _isLoading = false;

  // Getters
  bool get obscurePassword => _obscurePassword;
  bool get obscureConfirmPassword => _obscureConfirmPassword;
  String? get passwordError => _passwordError;
  String? get confirmPasswordError => _confirmPasswordError;
  bool get isLoading => _isLoading;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  // Password visibility toggles
  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  void toggleConfirmPasswordVisibility() {
    _obscureConfirmPassword = !_obscureConfirmPassword;
    notifyListeners();
  }

  // Validation methods
  String? getPasswordError(String password) {
    if (password.isEmpty) return null;
    if (password.length < 8) return '비밀번호는 8자 이상이어야 합니다';
    if (password.length > 20) return '비밀번호는 20자 이하여야 합니다';
    if (!RegExp(r'[a-zA-Z]').hasMatch(password)) return '영문자를 포함해야 합니다';
    if (!RegExp(r'[0-9]').hasMatch(password)) return '숫자를 포함해야 합니다';
    return null;
  }

  String? getConfirmPasswordError(String password, String confirm) {
    if (confirm.isEmpty) return null;
    if (password != confirm) return '비밀번호가 일치하지 않습니다';
    return null;
  }

  // Validation check
  bool validateForm() {
    _passwordError = getPasswordError(passwordController.text);
    _confirmPasswordError = getConfirmPasswordError(
      passwordController.text,
      confirmController.text,
    );

    notifyListeners();

    return _passwordError == null && _confirmPasswordError == null;
  }

  // Get error message for dialog
  String getErrorMessage() {
    if (_passwordError != null) return _passwordError!;
    if (_confirmPasswordError != null) return _confirmPasswordError!;
    return '입력 정보를 확인해주세요.';
  }

  // Sign up method
  Future<UserCredential?> signUp() async {
    if (!validateForm()) return null;

    try {
      setLoading(true);

      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      if (result.user != null) {
        await result.user!.updateDisplayName(nameController.text.trim());

        // Send email verification
        await result.user!.sendEmailVerification();

        // Create user document in Firestore
        final userModel = UserModel(
          uid: result.user!.uid,
          email: emailController.text.trim(),
          name: nameController.text.trim(),
          emailVerified: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await _firestore
            .collection('users')
            .doc(result.user!.uid)
            .set(userModel.toFirestore());

        return result;
      }
    } catch (e) {
      setError('회원가입 중 오류가 발생했습니다: $e');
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
    // Error handling can be implemented here
    print('SignUp Error: $error');
  }
}
