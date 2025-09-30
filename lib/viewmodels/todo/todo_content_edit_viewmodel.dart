import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/todo/todo_edit_info_model.dart';
import '../../models/category/category_model.dart';
import '../../viewmodels/todo/todo_category_viewmodel.dart';
import '../../services/firebase_services.dart';

/// 할일 내용 및 카테고리 편집 로직을 담당하는 ViewModel
class TodoContentEditViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<CategoryModel>> getUserCategoriesData() async {
    final todoCategoryViewModel = TodoCategoryViewModel();
    final categoriesStream = todoCategoryViewModel.getUserCategoriesStream();
    return await categoriesStream.first;
  }

  /// 선택된 카테고리 ID와 전체 카테고리에서 name/color를 계산
  Map<String, dynamic> resolveCategoryInfo(
    String? selectedCategoryId,
    List<CategoryModel> categories,
  ) {
    if (selectedCategoryId == null) {
      // 일반 카테고리
      return CategoryModel.generalInfo();
    } else {
      try {
        final selectedCategory = categories.firstWhere(
          (cat) => cat.id == selectedCategoryId,
        );
        return selectedCategory.toMap();
      } catch (_) {
        // 카테고리를 찾을 수 없는 경우 일반 카테고리로 설정
        return CategoryModel.generalInfo();
      }
    }
  }

  /// 편집 내용을 Firestore에 반영
  Future<void> saveEdits({
    required TodoEditInfoModel todo,
    required String docId,
    required String newText,
    required String? selectedCategoryId,
    required List<CategoryModel> categories,
  }) async {
    final resolved = resolveCategoryInfo(selectedCategoryId, categories);

    final updates = {
      'text': newText,
      'categoryId': resolved['categoryId'],
      'categoryName': resolved['categoryName'],
      'categoryColor': resolved['categoryColor'],
    };

    if (todo.isRoutineTodo) {
      // 루틴에 속한 모든 할일 수정
      final querySnapshot = await _firestore
          .collection('todos')
          .where('routineId', isEqualTo: todo.routineId)
          .get();

      for (var doc in querySnapshot.docs) {
        await doc.reference.update(updates);
      }

      // 루틴 메타데이터도 수정 (제목)
      await _firestore.collection('routines').doc(todo.routineId).update({
        'title': newText,
      });
    } else {
      // 일반 할일 수정
      await _firestore.collection('todos').doc(docId).update(updates);
    }
  }
}
