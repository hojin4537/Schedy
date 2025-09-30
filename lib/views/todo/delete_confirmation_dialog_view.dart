import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../../../models/todo/todo_delete_info_model.dart';
import '../../../viewmodels/todo/todo_delete_operation_viewmodel.dart';
import '../../../widgets/popup_view.dart';

class DeleteConfirmationDialog {
  static Future<void> showDeleteDialog({
    required BuildContext context,
    required Object todo,
    required String docId,
  }) async {
    // todo를 TodoDeleteInfoModel로 변환
    final TodoDeleteInfoModel todoModel = todo is TodoDeleteInfoModel
        ? todo
        : TodoDeleteInfoModel.fromMap(
            (todo as Map<String, dynamic>),
            idFallback: docId,
          );

    final viewModel = TodoDeleteOperationViewModel();

    // 루틴 할일인 경우 삭제 옵션 제공
    if (todoModel.isRoutineTodo) {
      String? action;

      // 세 개의 옵션을 모두 보여주는 커스텀 팝업
      final choice = await showDialog<String>(
        context: context,
        barrierDismissible: true,
        builder: (BuildContext context) {
          return Dialog(
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 24,
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              color: Colors.white,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 아이콘
                  const Icon(
                    CupertinoIcons.delete,
                    color: Colors.black,
                    size: 22,
                  ),
                  const SizedBox(height: 16),

                  // 제목
                  const Text(
                    '루틴 삭제',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 메시지
                  Text(
                    '이 루틴을 어떻게 처리하시겠습니까?',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // 버튼들
                  Column(
                    children: [
                      // 오늘만 삭제 버튼
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () =>
                              Navigator.of(context).pop('today_only'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.black,
                            side: BorderSide(
                              color: Colors.grey[400]!,
                              width: 1,
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.zero,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('오늘만 삭제'),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 전체삭제 버튼
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () =>
                              Navigator.of(context).pop('full_delete'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.zero,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('전체삭제'),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 취소 버튼
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop('cancel'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey[600],
                            side: BorderSide(
                              color: Colors.grey[400]!,
                              width: 1,
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.zero,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('취소'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (choice == null || choice == 'cancel') return; // 취소된 경우

      // 선택된 액션에 따른 확인 팝업
      if (choice == 'today_only') {
        // 오늘만 삭제 확인
        final todayDeleteConfirmed = await CommonPopup.show(
          context,
          icon: Icons.today,
          title: '오늘만 삭제',
          message: '오늘 날짜의 할일만 삭제하고 루틴은 유지합니다.\n계속하시겠습니까?',
          cancelText: '취소',
          confirmText: '삭제',
          isDestructive: true,
        );

        if (todayDeleteConfirmed == true) {
          action = 'today_only';
        }
      } else if (choice == 'full_delete') {
        // 전체 삭제 확인
        final fullDeleteConfirmed = await CommonPopup.showDelete(
          context,
          title: '루틴 전체 삭제',
          message: '이 루틴과 관련된 모든 할일이 삭제됩니다.\n정말 삭제하시겠습니까?',
        );

        if (fullDeleteConfirmed == true) {
          action = 'full_delete';
        }
      }

      if (action == null) return; // 취소된 경우

      try {
        if (action == 'today_only') {
          // 오늘만 삭제
          await viewModel.processTodoDeletion(
            todo: todoModel,
            docId: docId,
            action: 'today_only',
          );

          // 성공 메시지 표시
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  '오늘 날짜의 할일이 삭제되었습니다',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                backgroundColor: Colors.white,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey[200]!),
                ),
                elevation: 0,
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            );
          }
        } else if (action == 'full_delete') {
          // 루틴 전체 삭제
          await viewModel.processTodoDeletion(
            todo: todoModel,
            docId: docId,
            action: 'full_delete',
          );

          // 성공 메시지 표시
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  '루틴과 모든 할일이 삭제되었습니다',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                backgroundColor: Colors.white,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey[200]!),
                ),
                elevation: 0,
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            );
          }
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('작업 처리에 실패했습니다: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      // 일반 할일인 경우 확인 후 삭제
      final result = await CommonPopup.showDelete(
        context,
        title: '할일 삭제',
        message: '이 할일을 삭제하시겠습니까?',
      );

      if (result == true) {
        try {
          // 일반 할일 삭제
          await viewModel.processTodoDeletion(
            todo: todoModel,
            docId: docId,
            action: 'regular',
          );
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('할일 삭제에 실패했습니다: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    }
  }
}
