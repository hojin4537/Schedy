import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/todo/todo_list_item_model.dart';

/// 할일 목록 관련 비즈니스 로직을 담는 ViewModel
class TodoListViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// 사용자 할일 목록 스트림 가져오기
  Stream<QuerySnapshot> getTodoListStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream.empty();
    }

    return _firestore
        .collection('todos')
        .where('uid', isEqualTo: uid)
        .orderBy('date', descending: false)
        .snapshots();
  }

  /// 할일 완료 상태 토글
  Future<void> toggleTodoDone(String docId, bool currentStatus) async {
    try {
      await _firestore.collection('todos').doc(docId).update({
        'isDone': !currentStatus,
      });
    } catch (e) {
      debugPrint('할일 상태 변경 실패: $e');
      rethrow;
    }
  }

  /// 날짜와 카테고리로 할일 필터링
  List<TodoListItemModel> filterTodos(
    List<QueryDocumentSnapshot> allDocs,
    DateTime? selectedDay,
    String? selectedCategoryId,
  ) {
    if (selectedDay == null) return [];

    return allDocs
        .where((doc) {
          final todo = doc.data() as Map<String, dynamic>;
          final todoDate = todo['date'] as String;
          final todoCategoryId = todo['categoryId'] as String?;

          // 날짜 필터링 - ISO 문자열에서 날짜 부분만 추출
          final selectedDateString = selectedDay.toIso8601String().substring(
            0,
            10,
          );
          final isSameDate = todoDate.startsWith(selectedDateString);

          // 카테고리 필터링
          final isSameCategory = selectedCategoryId == null
              ? todoCategoryId ==
                    null // 일반 카테고리 선택 시: categoryId가 null인 할일만
              : todoCategoryId ==
                    selectedCategoryId; // 다른 카테고리 선택 시: 해당 카테고리 ID와 일치하는 할일만

          return isSameDate && isSameCategory;
        })
        .map(
          (doc) => TodoListItemModel.fromMap(
            doc.data() as Map<String, dynamic>,
            doc.id,
          ),
        )
        .toList();
  }

  /// 할일 데이터를 모델로 변환
  List<TodoListItemModel> convertToModels(List<QueryDocumentSnapshot> docs) {
    return docs.map((doc) {
      return TodoListItemModel.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    }).toList();
  }

  /// TodoListItemModel을 Map으로 변환 (하위 호환성)
  Map<String, dynamic> convertToMap(TodoListItemModel todo) {
    return {
      'text': todo.text,
      'date': todo.date,
      'categoryId': todo.categoryId,
      'memo': todo.memo,
      'deadline': todo.deadline,
      'time': todo.deadline,
      'isDone': todo.isDone,
      'uid': todo.uid,
      'manualOrder': todo.manualOrder,
      'createdAt': todo.createdAt?.toIso8601String(),
      'manualOrderLocked': todo.manualOrderLocked,
    };
  }

  Future<void> updateManualOrder(List<TodoListItemModel> orderedTodos) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    try {
      final batch = _firestore.batch();
      for (int index = 0; index < orderedTodos.length; index++) {
        final todo = orderedTodos[index];
        final docRef = _firestore.collection('todos').doc(todo.id);
        batch.update(docRef, {
          'manualOrder': index.toDouble(),
          'manualOrderLocked': true,
        });
      }
      await batch.commit();
    } catch (e) {
      debugPrint('할일 정렬 순서 업데이트 실패: $e');
      rethrow;
    }
  }
}
