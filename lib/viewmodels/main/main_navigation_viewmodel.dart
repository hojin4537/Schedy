import 'package:flutter/material.dart';

/// 메인 화면의 탭 네비게이션과 전역 상태를 관리하는 ViewModel
class MainNavigationViewModel extends ChangeNotifier {
  int _selected_index = 0;
  PageController _page_controller = PageController();
  bool _show_popup = false;

  // Getters
  int get selected_index => _selected_index;
  PageController get page_controller => _page_controller;
  bool get is_popup_visible => _show_popup;

  @override
  void dispose() {
    _page_controller.dispose();
    super.dispose();
  }

  /// 탭 변경 처리
  void on_tab_changed(int index) {
    if (_show_popup) {
      hide_popup();
    }
    if (_selected_index != index) {
      _selected_index = index;
      _page_controller.jumpToPage(index);
      notifyListeners();
    }
  }

  /// 팝업 표시
  void show_popup() {
    _show_popup = true;
    notifyListeners();
  }

  /// 팝업 숨김
  void hide_popup() {
    _show_popup = false;
    notifyListeners();
  }

  /// 페이지 변경 시 인덱스 업데이트
  void on_page_changed(int index) {
    _selected_index = index;
    notifyListeners();
  }
}
