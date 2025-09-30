import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class CalendarPhotoViewModel extends ChangeNotifier {
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  // Getters
  File? get selectedImage => _selectedImage;
  bool get isLoading => _isLoading;
  bool get hasImage => _selectedImage != null;

  // 이미지 선택
  Future<void> pickImage() async {
    try {
      _setLoading(true);
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 600,
        imageQuality: 85,
      );

      if (image != null) {
        _selectedImage = File(image.path);
        notifyListeners();
      }
    } catch (e) {
      print('이미지 선택 실패: $e');
    } finally {
      _setLoading(false);
    }
  }

  // 이미지 제거
  void removeImage() {
    _selectedImage = null;
    notifyListeners();
  }

  // 로딩 상태 설정
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // 초기화
  void reset() {
    _selectedImage = null;
    notifyListeners();
  }
}
