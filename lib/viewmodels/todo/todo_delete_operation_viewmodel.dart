import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/todo/todo_delete_info_model.dart';
import '../../services/firebase_services.dart';
import '../../widgets/popup_view.dart';

class TodoDeleteOperationViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 루틴 할일을 완전 삭제
  Future<void> deleteRoutineCompletely(String routineId) async {
    try {
      // 루틴에 속한 모든 할일 삭제
      final querySnapshot = await _firestore
          .collection('todos')
          .where('routineId', isEqualTo: routineId)
          .get();

      for (var doc in querySnapshot.docs) {
        await doc.reference.delete();
      }

      // 루틴 자체 삭제
      await _firestore.collection('routines').doc(routineId).delete();
    } catch (e) {
      print('루틴 완전 삭제 실패: $e');
      rethrow;
    }
  }

  /// 오늘 날짜의 루틴 할일만 삭제 (루틴은 유지)
  Future<void> deleteTodayOnly(String routineId) async {
    try {
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      // 오늘 날짜의 루틴 할일만 조회
      final querySnapshot = await _firestore
          .collection('todos')
          .where('routineId', isEqualTo: routineId)
          .where('date', isGreaterThanOrEqualTo: todayStart.toIso8601String())
          .where('date', isLessThan: todayEnd.toIso8601String())
          .get();

      // 오늘 날짜의 할일들만 삭제
      for (var doc in querySnapshot.docs) {
        await doc.reference.delete();
      }

      print('오늘 날짜의 루틴 할일 ${querySnapshot.docs.length}개 삭제 완료');
    } catch (e) {
      print('오늘만 삭제 실패: $e');
      rethrow;
    }
  }

  /// 일반 할일 삭제
  Future<void> deleteRegularTodo(String docId) async {
    try {
      await _firestore.collection('todos').doc(docId).delete();
    } catch (e) {
      print('일반 할일 삭제 실패: $e');
      rethrow;
    }
  }

  /// 할일 삭제 처리 (루틴 여부에 따라 분기)
  Future<void> processTodoDeletion({
    required TodoDeleteInfoModel todo,
    required String docId,
    required String action, // 'today_only', 'full_delete', 'regular'
  }) async {
    try {
      switch (action) {
        case 'today_only':
          if (todo.isRoutineTodo) {
            await deleteTodayOnly(todo.routineId!);
          }
          break;
        case 'full_delete':
          if (todo.isRoutineTodo) {
            await deleteRoutineCompletely(todo.routineId!);
          }
          break;
        case 'regular':
          await deleteRegularTodo(docId);
          break;
      }
    } catch (e) {
      print('할일 삭제 처리 실패: $e');
      rethrow;
    }
  }

  /// 루틴 할일 전체 삭제 확인 팝업 표시
  Future<bool?> showRoutineFullDeleteConfirmation(BuildContext context) async {
    return await CommonPopup.showDelete(
      context,
      title: '루틴 전체 삭제',
      message: '이 루틴과 관련된 모든 할일이 삭제됩니다.\n정말 삭제하시겠습니까?',
    );
  }

  /// 루틴 할일 오늘만 삭제 확인 팝업 표시
  Future<bool?> showRoutineTodayDeleteConfirmation(BuildContext context) async {
    return await CommonPopup.show(
      context,
      icon: Icons.today,
      title: '오늘만 삭제',
      message: '오늘 날짜의 할일만 삭제하고 루틴은 유지합니다.\n계속하시겠습니까?',
      cancelText: '취소',
      confirmText: '삭제',
      isDestructive: true,
    );
  }

  /// 일반 할일 삭제 확인 팝업 표시
  Future<bool?> showRegularTodoDeleteConfirmation(BuildContext context) async {
    return await CommonPopup.showDelete(
      context,
      title: '할일 삭제',
      message: '이 할일을 삭제하시겠습니까?',
    );
  }

  /// 성공 메시지 팝업 표시
  Future<void> showSuccessMessage(BuildContext context, String message) async {
    await CommonPopup.showInfo(context, title: '완료', message: message);
  }

  /// 오류 메시지 팝업 표시
  Future<void> showErrorMessage(BuildContext context, String message) async {
    await CommonPopup.showInfo(
      context,
      title: '오류',
      message: message,
      subMessage: '다시 시도해주세요.',
    );
  }
}
