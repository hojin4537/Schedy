import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:schedy/services/guest_service.dart';

class GuestAuthViewModel extends ChangeNotifier {
  final GuestService _guestService = GuestService();

  bool _isLoading = false;
  String? _errorMessage;
  User? _user;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  User? get user => _user;

  Future<bool> signInAsGuest() async {
    try {
      _setLoading(true);
      _clearError();

      final user = await _guestService.signInAnonymously();
      _user = user;
      if (user == null) {
        _setError('게스트 모드 시작에 실패했습니다.');
        return false;
      }
      return true;
    } catch (e) {
      _setError('게스트 모드 시작에 실패했습니다.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
