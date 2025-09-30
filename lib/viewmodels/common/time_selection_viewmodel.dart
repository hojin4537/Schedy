import 'package:flutter/material.dart';
import '../../models/common/time_selection_model.dart';
import '../../models/todo/todo_datetime_info_model.dart';
import '../../viewmodels/todo/todo_datetime_edit_viewmodel.dart';

/// 시간 선택 관련 비즈니스 로직을 담는 공통 ViewModel
class TimeSelectionViewModel extends ChangeNotifier {
  final TodoDatetimeEditViewModel _todoViewModel = TodoDatetimeEditViewModel();

  /// 시간 업데이트
  Future<void> updateTime({
    required TimeSelectionModel timeModel,
    required Object todo,
    required String docId,
    Function(String)? onSuccess,
    Function(String)? onError,
  }) async {
    if (!timeModel.hasValidTime) return;

    final model = todo is TodoDatetimeInfoModel
        ? todo
        : TodoDatetimeInfoModel.fromMap(
            (todo as Map<String, dynamic>),
            idFallback: docId,
          );

    // 콜백 설정
    _todoViewModel.setCallbacks(
      onSuccess: onSuccess,
      onError: onError,
    );

    await _todoViewModel.updateTodoTime(
      selectedHour: timeModel.selectedHour,
      selectedMinute: timeModel.selectedMinute,
      todo: model,
      docId: docId,
    );
  }

  /// 시간 삭제
  Future<void> deleteTime({
    required Object todo,
    required String docId,
    Function(String)? onSuccess,
    Function(String)? onError,
  }) async {
    final model = todo is TodoDatetimeInfoModel
        ? todo
        : TodoDatetimeInfoModel.fromMap(
            (todo as Map<String, dynamic>),
            idFallback: docId,
          );

    // 콜백 설정
    _todoViewModel.setCallbacks(
      onSuccess: onSuccess,
      onError: onError,
    );

    await _todoViewModel.deleteTodoTime(
      todo: model,
      docId: docId,
    );
  }

  /// 시간 선택 완료 콜백
  void onTimeSelected({
    required TimeSelectionModel timeModel,
    required Function(TimeOfDay) onSelected,
  }) {
    if (timeModel.canConfirm) {
      onSelected(TimeOfDay(
        hour: timeModel.selectedHour,
        minute: timeModel.selectedMinute,
      ));
    }
  }
}
