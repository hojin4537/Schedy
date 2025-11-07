import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firebase_services.dart';
import '../../models/todo/todo_datetime_info_model.dart';

class TodoDatetimeEditViewModel extends ChangeNotifier {
  // 콜백 함수들을 위한 변수들
  Function(String)? onSuccess;
  Function(String)? onError;

  // 콜백 함수 설정 메서드
  void setCallbacks({Function(String)? onSuccess, Function(String)? onError}) {
    this.onSuccess = onSuccess;
    this.onError = onError;
  }

  Future<void> updateTodoTime({
    required int selectedHour,
    required int selectedMinute,
    required TodoDatetimeInfoModel todo,
    required String docId,
  }) async {
    try {
      final timeString =
          '${selectedHour.toString().padLeft(2, '0')}:${selectedMinute.toString().padLeft(2, '0')}';

      if (todo.isRoutine == true && todo.routineId != null) {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('todos')
            .where('routineId', isEqualTo: todo.routineId)
            .get();

        for (var doc in querySnapshot.docs) {
          await doc.reference.update({'time': timeString});
        }
      } else {
        await FirebaseFirestore.instance.collection('todos').doc(docId).update({
          'time': timeString,
        });
      }

      // 성공 콜백 호출
      onSuccess?.call('시간이 설정되었습니다');
    } catch (e) {
      // 에러 콜백 호출
      onError?.call('시간 설정에 실패했습니다');
    }
  }

  Future<void> deleteTodoTime({
    required TodoDatetimeInfoModel todo,
    required String docId,
  }) async {
    try {
      if (todo.isRoutine == true && todo.routineId != null) {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('todos')
            .where('routineId', isEqualTo: todo.routineId)
            .get();

        for (var doc in querySnapshot.docs) {
          await doc.reference.update({'time': null});
        }
      } else {
        await FirebaseFirestore.instance.collection('todos').doc(docId).update({
          'time': null,
        });
      }

      // 성공 콜백 호출
      onSuccess?.call('시간이 삭제되었습니다');
    } catch (e) {
      // 에러 콜백 호출
      onError?.call('시간 삭제에 실패했습니다');
    }
  }

  Future<void> changeTodoDate({
    required TodoDatetimeInfoModel todo,
    required String docId,
    required DateTime selectedDate,
  }) async {
    try {
      // todo.date는 이미 DateTime 타입이므로 파싱 불필요
      final currentDate = todo.date;
      final isDifferentDate = !DateUtils.isSameDay(currentDate, selectedDate);

      if (isDifferentDate) {
        if (todo.isRoutine == true && todo.routineId != null) {
          print('루틴 할일 처리 시작');
          final querySnapshot = await FirebaseFirestore.instance
              .collection('todos')
              .where('routineId', isEqualTo: todo.routineId)
              .get();

          print('루틴 할일 개수: ${querySnapshot.docs.length}');

          for (var doc in querySnapshot.docs) {
            await doc.reference.delete();
          }

          final uid = FirebaseAuth.instance.currentUser?.uid;
          if (uid != null) {
            print('saveRoutine 호출 시작');
            await saveRoutine(
              title: todo.text,
              startDate: selectedDate.toIso8601String(),
              categoryId: todo.categoryId,
              categoryName: todo.categoryName,
              categoryColor: todo.categoryColor,
              time: todo.time,
              repeatType: todo.repeatType ?? 'daily',
            );
            print('saveRoutine 완료');
          }
        } else {
          print('일반 할일 처리 시작');
          await FirebaseFirestore.instance
              .collection('todos')
              .doc(docId)
              .delete();

          final uid = FirebaseAuth.instance.currentUser?.uid;
          if (uid != null) {
            final newTodoData = {
              'uid': uid,
              'text': todo.text,
              'date': selectedDate.toIso8601String(),
              'isDone': todo.isDone,
              'isRoutine': todo.isRoutine,
              'routineId': todo.routineId,
              'repeatType': todo.repeatType,
              'categoryId': todo.categoryId,
              'categoryName': todo.categoryName,
              'categoryColor': todo.categoryColor,
              'deadline': todo.time,
              'time': todo.time,
              'memo': todo.memo,
              'createdAt': FieldValue.serverTimestamp(),
            };
            print('새 할일 데이터: $newTodoData');

            await FirebaseFirestore.instance
                .collection('todos')
                .add(newTodoData);
            print('새 할일 추가 완료');
          }
        }

        // 성공 콜백 호출
        onSuccess?.call('날짜가 변경되었습니다');
      } else {
        print('날짜가 동일함 - 아무 작업 안함');
        // 날짜가 동일한 경우에도 성공으로 처리
        onSuccess?.call('날짜가 동일합니다');
      }
    } catch (e) {
      print('changeTodoDate 오류: $e');
      // 에러 콜백 호출
      onError?.call('날짜 변경에 실패했습니다: $e');
    }
  }
}
