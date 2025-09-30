import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/todo/todo_memo_info_model.dart';

/// 할일 메모 편집 로직을 담당하는 ViewModel
class TodoMemoEditViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 메모 저장
  Future<void> saveMemo({
    required TodoMemoInfoModel todo,
    required String docId,
    required String memoText,
  }) async {
    if (todo.isRoutineTodo) {
      // 루틴 할일인 경우 관련된 모든 루틴 할일의 메모 수정
      final querySnapshot = await _firestore
          .collection('todos')
          .where('routineId', isEqualTo: todo.routineId)
          .get();

      for (var doc in querySnapshot.docs) {
        await doc.reference.update({
          'memo': memoText.trim(),
        });
      }
    } else {
      // 일반 할일인 경우 해당 할일만 수정
      await _firestore.collection('todos').doc(docId).update({
        'memo': memoText.trim(),
      });
    }
  }

  /// 메모 삭제
  Future<void> deleteMemo({
    required TodoMemoInfoModel todo,
    required String docId,
  }) async {
    if (todo.isRoutineTodo) {
      // 루틴 할일인 경우 관련된 모든 루틴 할일의 메모 삭제
      final querySnapshot = await _firestore
          .collection('todos')
          .where('routineId', isEqualTo: todo.routineId)
          .get();

      for (var doc in querySnapshot.docs) {
        await doc.reference.update({
          'memo': FieldValue.delete(),
        });
      }
    } else {
      // 일반 할일인 경우 해당 할일만 메모 삭제
      await _firestore
          .collection('todos')
          .doc(docId)
          .update({'memo': FieldValue.delete()});
    }
  }
}
