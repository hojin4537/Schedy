import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../models/category/category_model.dart';

/// 할일 카테고리 관련 비즈니스 로직을 담는 ViewModel
class TodoCategoryViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? selectedCategoryId;

  /// 사용자 카테고리 스트림 가져오기
  Stream<List<CategoryModel>> getUserCategoriesStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('categories')
        .where('uid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
          final categories = <CategoryModel>[];

          // 일반 카테고리를 항상 첫 번째로 추가
          categories.add(CategoryModel.general());

          // Firebase 카테고리들 추가
          for (final doc in snapshot.docs) {
            final data = doc.data();
            // '일반' 카테고리는 제외 (이미 추가됨)
            if (data['name'] != '일반') {
              categories.add(CategoryModel.fromFirestore(data, doc.id));
            }
          }

          return categories;
        });
  }

  String? computeDefaultSelection(List<CategoryModel> categories) {
    if (selectedCategoryId != null) return null;
    if (categories.isEmpty) return null;
    final general = categories.firstWhere(
      (c) => c.isGeneral == true,
      orElse: () => categories.first,
    );
    return general.id;
  }

  void selectCategory(String? categoryId) {
    if (selectedCategoryId == categoryId) return;
    selectedCategoryId = categoryId;
    notifyListeners();
  }

  int indexOfSelected(List<CategoryModel> categories) {
    if (categories.isEmpty) return 0;
    if (selectedCategoryId == null) {
      final gi = categories.indexWhere((c) => c.isGeneral == true);
      return gi >= 0 ? gi : 0;
    }
    final si = categories.indexWhere((c) => c.id == selectedCategoryId);
    return si >= 0 ? si : 0;
  }

  /// 카테고리별 할일 개수 가져오기
  Stream<int> getTodoCountByCategory(
    String? categoryId,
    DateTime? selectedDay,
  ) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream.value(0);
    }

    Query query = _firestore
        .collection('todos')
        .where('uid', isEqualTo: uid)
        .where('isDone', isEqualTo: false);

    return query.snapshots().map((snapshot) {
      // 카테고리 필터링 (클라이언트 사이드)
      final categoryFilteredDocs = snapshot.docs.where((doc) {
        final todoData = doc.data() as Map<String, dynamic>;
        final todoCategoryId = todoData['categoryId'];

        if (categoryId != null) {
          return todoCategoryId == categoryId;
        } else {
          // 일반 카테고리 (categoryId가 null)
          return todoCategoryId == null;
        }
      }).toList();

      if (selectedDay == null) return categoryFilteredDocs.length;

      // 날짜 필터링
      final filteredDocs = categoryFilteredDocs.where((doc) {
        final todoData = doc.data() as Map<String, dynamic>;
        final todoDate = todoData['date'] as String;
        final selectedDateString = selectedDay.toIso8601String().substring(
          0,
          10,
        );
        return todoDate.startsWith(selectedDateString);
      }).toList();

      return filteredDocs.length;
    });
  }

  /// 카테고리 ID로 카테고리 정보 찾기
  Future<CategoryModel?> getCategoryById(String categoryId) async {
    try {
      final doc = await _firestore
          .collection('categories')
          .doc(categoryId)
          .get();

      if (doc.exists) {
        return CategoryModel.fromFirestore(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      debugPrint('카테고리 정보 가져오기 실패: $e');
      return null;
    }
  }

  /// 카테고리 이름으로 카테고리 정보 찾기
  Future<CategoryModel?> getCategoryByName(String name) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    try {
      final querySnapshot = await _firestore
          .collection('categories')
          .where('uid', isEqualTo: uid)
          .where('name', isEqualTo: name)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        return CategoryModel.fromFirestore(doc.data(), doc.id);
      }
      return null;
    } catch (e) {
      debugPrint('카테고리 이름으로 검색 실패: $e');
      return null;
    }
  }

  /// 색상 값을 Color 객체로 변환
  Color getColorFromString(dynamic colorValue) {
    if (colorValue is int) {
      return Color(colorValue);
    } else if (colorValue is String) {
      // 문자열 색상 처리 (예: 'grey' -> Colors.grey)
      switch (colorValue.toLowerCase()) {
        case 'grey':
        case 'gray':
          return Colors.grey;
        case 'red':
          return Colors.red;
        case 'blue':
          return Colors.blue;
        case 'green':
          return Colors.green;
        case 'orange':
          return Colors.orange;
        case 'purple':
          return Colors.purple;
        default:
          return Colors.grey;
      }
    }
    return Colors.grey;
  }

  /// 특정 카테고리와 날짜의 할일 목록을 가져오는 스트림
  Stream<List<Map<String, dynamic>>> getTodosByCategoryStream(
    String? categoryId, {
    DateTime? selectedDay,
  }) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('todos')
        .where('uid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
          final todos = <Map<String, dynamic>>[];

          for (final doc in snapshot.docs) {
            final todoData = doc.data();
            final todoCategoryId = todoData['categoryId'];
            final todoDate = todoData['date'] as String?;

            // 카테고리 필터링
            bool categoryMatches = false;
            if (categoryId == null) {
              // 일반 카테고리 (categoryId가 null)
              categoryMatches = todoCategoryId == null;
            } else {
              // 특정 카테고리
              categoryMatches = todoCategoryId == categoryId;
            }

            if (!categoryMatches) continue;

            // 날짜 필터링
            if (selectedDay != null) {
              if (todoDate == null) continue;

              final selectedDateString = selectedDay
                  .toIso8601String()
                  .substring(0, 10);

              if (!todoDate.startsWith(selectedDateString)) continue;
            }

            // 할일 데이터에 문서 ID 추가
            final todoWithId = Map<String, dynamic>.from(todoData);
            todoWithId['id'] = doc.id;
            todos.add(todoWithId);
          }

          // 날짜순으로 정렬
          todos.sort((a, b) {
            final dateA = a['date'] as String? ?? '';
            final dateB = b['date'] as String? ?? '';
            return dateA.compareTo(dateB);
          });

          return todos;
        });
  }

  /// 카테고리 선택 상태 확인
  bool isCategorySelected(String? categoryId, String? selectedCategoryId) {
    if (categoryId == null) {
      // 일반 카테고리 (null인 경우)
      return selectedCategoryId == null;
    }
    return selectedCategoryId == categoryId;
  }
}
