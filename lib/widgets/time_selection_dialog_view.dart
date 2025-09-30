import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'delete_popup_view.dart';
import '../models/common/time_selection_model.dart';
import '../viewmodels/common/time_selection_viewmodel.dart';

class TimeSelectionDialog {
  static void show({
    required BuildContext context,
    required Object todo,
    required String docId,
    bool interactive = false,
    void Function(TimeOfDay selected)? onSelected,
  }) {
    // 기존 사용처(투두)에서는 열기 전에 기존 시트를 닫아야 해서 pop 수행
    // 루틴 등 새 사용처(interactive)에서는 닫지 않음
    if (!interactive) {
      Navigator.pop(context);
    }

    // ViewModel과 Model 생성
    final viewModel = TimeSelectionViewModel();
    final timeModel = TimeSelectionModel.fromTodo(
      todo,
      interactive: interactive,
    );

    int selectedHour = timeModel.selectedHour;
    int selectedMinute = timeModel.selectedMinute;

    // 시간 바텀시트 표시
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => StatefulBuilder(
        builder: (context, setBottomSheetState) {
          return Container(
            decoration: const BoxDecoration(color: Colors.white),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'TIME',
                        style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.close,
                            color: Colors.grey[400],
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Title with delete icon
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        '시간 설정',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w300,
                          color: Colors.grey[900],
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          if (interactive) {
                            Navigator.pop(context);
                            return;
                          }
                          final bool? confirmed = await DeletePopup.show(
                            context,
                            title: '시간 삭제',
                            message: '시간 알림을 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.',
                            confirmText: '삭제',
                            cancelText: '취소',
                          );
                          if (confirmed != true) return;

                          await viewModel.deleteTime(
                            todo: todo,
                            docId: docId,
                            onSuccess: (message) {
                              // 성공 시 SnackBar 표시
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      message,
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.w300,
                                      ),
                                    ),
                                    backgroundColor: Colors.white,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      side: BorderSide(
                                        color: Colors.grey[200]!,
                                      ),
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
                            },
                            onError: (message) {
                              // 에러 시 SnackBar 표시
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      message,
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.w300,
                                      ),
                                    ),
                                    backgroundColor: Colors.white,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      side: BorderSide(
                                        color: Colors.grey[200]!,
                                      ),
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
                            },
                          );
                          Navigator.pop(context);
                        },
                        child: Icon(
                          CupertinoIcons.trash,
                          size: 20,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hour selection
                      Text(
                        '시',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[500],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 6,
                                crossAxisSpacing: 6,
                                mainAxisSpacing: 6,
                                childAspectRatio: 1.2,
                              ),
                          itemCount: 24,
                          itemBuilder: (context, index) {
                            final hour = index;
                            final isSelected = hour == selectedHour;
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () async {
                                  setBottomSheetState(() {
                                    selectedHour = hour;
                                  });
                                  if (!interactive) {
                                    // 기존 동작: 즉시 저장
                                    await viewModel.updateTime(
                                      timeModel: TimeSelectionModel(
                                        selectedHour: selectedHour,
                                        selectedMinute: selectedMinute,
                                      ),
                                      todo: todo,
                                      docId: docId,
                                      onSuccess: (message) {
                                        // 성공 시 SnackBar 표시
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                message,
                                                style: const TextStyle(
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.w300,
                                                ),
                                              ),
                                              backgroundColor: Colors.white,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                side: BorderSide(
                                                  color: Colors.grey[200]!,
                                                ),
                                              ),
                                              elevation: 0,
                                              margin: const EdgeInsets.all(16),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 12,
                                                  ),
                                            ),
                                          );
                                        }
                                      },
                                      onError: (message) {
                                        // 에러 시 SnackBar 표시
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                message,
                                                style: const TextStyle(
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.w300,
                                                ),
                                              ),
                                              backgroundColor: Colors.white,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                side: BorderSide(
                                                  color: Colors.grey[200]!,
                                                ),
                                              ),
                                              elevation: 0,
                                              margin: const EdgeInsets.all(16),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 12,
                                                  ),
                                            ),
                                          );
                                        }
                                      },
                                    );
                                  }
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.black
                                        : Colors.white,
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.transparent
                                          : Colors.grey[200]!,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      hour.toString().padLeft(2, '0'),
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.grey[600],
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Minute selection
                      Text(
                        '분',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[500],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 120,
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 6,
                                crossAxisSpacing: 6,
                                mainAxisSpacing: 6,
                                childAspectRatio: 1.2,
                              ),
                          itemCount: 12,
                          itemBuilder: (context, index) {
                            final minute = index * 5;
                            final isSelected = minute == selectedMinute;
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () async {
                                  setBottomSheetState(() {
                                    selectedMinute = minute;
                                  });
                                  if (!interactive) {
                                    // 기존 동작: 즉시 저장
                                    await viewModel.updateTime(
                                      timeModel: TimeSelectionModel(
                                        selectedHour: selectedHour,
                                        selectedMinute: selectedMinute,
                                      ),
                                      todo: todo,
                                      docId: docId,
                                      onSuccess: (message) {
                                        // 성공 시 SnackBar 표시
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                message,
                                                style: const TextStyle(
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.w300,
                                                ),
                                              ),
                                              backgroundColor: Colors.white,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                side: BorderSide(
                                                  color: Colors.grey[200]!,
                                                ),
                                              ),
                                              elevation: 0,
                                              margin: const EdgeInsets.all(16),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 12,
                                                  ),
                                            ),
                                          );
                                        }
                                      },
                                      onError: (message) {
                                        // 에러 시 SnackBar 표시
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                message,
                                                style: const TextStyle(
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.w300,
                                                ),
                                              ),
                                              backgroundColor: Colors.white,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                side: BorderSide(
                                                  color: Colors.grey[200]!,
                                                ),
                                              ),
                                              elevation: 0,
                                              margin: const EdgeInsets.all(16),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 12,
                                                  ),
                                            ),
                                          );
                                        }
                                      },
                                    );
                                  }
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.black
                                        : Colors.white,
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.transparent
                                          : Colors.grey[200]!,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      minute.toString().padLeft(2, '0'),
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.grey[600],
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),

                if (!interactive)
                  // Safe area bottom
                  Container(height: 32, color: Colors.white)
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: Text(
                                '취소',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Builder(
                            builder: (context) {
                              final bool canConfirm =
                                  selectedHour != -1 && selectedMinute != -1;
                              return GestureDetector(
                                onTap: canConfirm
                                    ? () {
                                        viewModel.onTimeSelected(
                                          timeModel: TimeSelectionModel(
                                            selectedHour: selectedHour,
                                            selectedMinute: selectedMinute,
                                          ),
                                          onSelected: onSelected!,
                                        );
                                        Navigator.pop(context);
                                      }
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: canConfirm
                                        ? Colors.black
                                        : Colors.grey[200],
                                  ),
                                  child: Text(
                                    '확인',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: canConfirm
                                          ? Colors.white
                                          : Colors.grey[500],
                                      fontSize: 14,
                                      fontWeight: FontWeight.w300,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
