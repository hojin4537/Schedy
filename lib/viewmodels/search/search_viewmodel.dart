import 'package:flutter/material.dart';
import 'dart:async';
import '../../services/search_service.dart' as svc;
import '../../models/search/search_results_model.dart';

class SearchViewModel extends ChangeNotifier {
  final TextEditingController queryController = TextEditingController();
  String _query = '';
  Future<SearchResultsModel>? _future;
  Timer? _debounceTimer;
  int _selectedTabIndex = 0; // 0: 할 일, 1: 이벤트

  String get query => _query;
  Future<SearchResultsModel>? get future => _future;
  int get selectedTabIndex => _selectedTabIndex;

  // 각 탭의 개수 가져오기
  int get todosCount {
    if (_future == null) return 0;
    // Future가 완료되지 않았으면 0 반환
    return 0;
  }

  int get plansCount {
    if (_future == null) return 0;
    // Future가 완료되지 않았으면 0 반환
    return 0;
  }

  void dispose() {
    queryController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void onQueryChanged(String value) {
    _query = value.trim();

    // 이전 타이머 취소
    _debounceTimer?.cancel();

    if (_query.isNotEmpty) {
      // 500ms 후에 검색 실행 (디바운싱)
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        _future = _search(_query);
        notifyListeners();
      });
    } else {
      _future = null;
      notifyListeners();
    }
  }

  Future<SearchResultsModel> _search(String q) async {
    try {
      final svcResults = await svc.searchTodosAndPlans(q);
      return SearchResultsModel(
        todos: svcResults.todos,
        plans: svcResults.plans,
      );
    } catch (e) {
      print('검색 오류: $e');
      return SearchResultsModel(todos: [], plans: []);
    }
  }

  void clear() {
    queryController.clear();
    _query = '';
    _future = null;
    _debounceTimer?.cancel();
    notifyListeners();
  }

  void setSelectedTab(int index) {
    _selectedTabIndex = index;
    notifyListeners();
  }
}
