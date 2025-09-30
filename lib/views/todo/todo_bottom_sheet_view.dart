import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'edit_task_bottom_sheet_view.dart';
import 'detail_item_view.dart';
import 'memo_dialog_view.dart';
import '../../widgets/time_selection_dialog_view.dart';
import 'date_change_dialog_view.dart';
import 'delete_confirmation_dialog_view.dart';
import '../../widgets/snackbar_view.dart';
import 'routine_edit_view.dart';

class TodoBottomSheet extends StatelessWidget {
  final Map<String, dynamic> todo;
  final String docId;
  final DateTime selectedDate;

  const TodoBottomSheet({
    super.key,
    required this.todo,
    required this.docId,
    required this.selectedDate,
  });

  void _showEditBottomSheet(BuildContext context) {
    // 루틴인지 일반 할일인지 확인
    final bool isRoutine =
        todo['isRoutine'] == true || todo['routineId'] != null;

    if (isRoutine) {
      // 루틴인 경우 routine_edit_view.dart로 이동
      // 루틴 데이터를 가져와서 RoutineEditPage로 전달
      _navigateToRoutineEdit(context);
    } else {
      // 일반 할일인 경우 기존 edit_task_bottom_sheet_view.dart 사용
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withOpacity(0.3),
        builder: (context) => EditTaskBottomSheet(todo: todo, docId: docId),
      );
    }
  }

  void _navigateToRoutineEdit(BuildContext context) async {
    try {
      // 루틴 ID를 찾기
      String? routineId = todo['routineId'];

      if (routineId == null) {
        // routineId가 없으면 할일에서 루틴을 찾아야 함
        CommonSnackBar.show(context, '루틴 정보를 찾을 수 없습니다');
        return;
      }

      // 루틴 데이터를 Firestore에서 가져오기
      final routineDoc = await FirebaseFirestore.instance
          .collection('routines')
          .doc(routineId)
          .get();

      if (!routineDoc.exists) {
        CommonSnackBar.show(context, '루틴을 찾을 수 없습니다');
        return;
      }

      final routineData = routineDoc.data()!;

      // RoutineEditPage로 이동
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              RoutineEditPage(routineId: routineId, routine: routineData),
        ),
      );
    } catch (e) {
      CommonSnackBar.show(context, '루틴 수정 페이지로 이동할 수 없습니다');
    }
  }

  void _repeatToday(BuildContext context) async {
    try {
      // 이미 오늘이라면 아무 동작도 하지 않음
      final now = DateTime.now();
      final currentDate = DateTime.tryParse(todo['date'] ?? '') ?? now;
      final isAlreadyToday =
          currentDate.year == now.year &&
          currentDate.month == now.month &&
          currentDate.day == now.day;

      if (isAlreadyToday) {
        Navigator.pop(context);
        return;
      }

      // 기존 할일의 날짜를 오늘로 이동
      await FirebaseFirestore.instance.collection('todos').doc(docId).update({
        'date': now.toIso8601String(),
      });

      Navigator.pop(context);

      CommonSnackBar.show(context, '오늘로 이동되었습니다');
    } catch (e) {
      CommonSnackBar.show(context, '오늘로 이동에 실패했습니다');
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 2 / 3;
    final bool isDone = todo['isDone'] == true;

    return Container(
      color: Colors.white,
      child: SafeArea(
        child: SizedBox(
          height: maxHeight,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 2),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'TASK DETAILS',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 11,
                                letterSpacing: 2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            IconButton(
                              splashRadius: 20,
                              onPressed: () => Navigator.pop(context),
                              icon: Icon(
                                Icons.close,
                                color: Colors.grey[400],
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Title (match plan bottom sheet style)
                        Text(
                          todo['text'] ?? '',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            color: isDone ? Colors.grey[400] : Colors.black,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Category and Status tags
                        Row(
                          children: [
                            // Category tag (왼쪽)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                border: Border.all(color: Colors.grey[300]!),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                todo['categoryId'] == null ? '일반' : '카테고리',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[700],
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),

                            const SizedBox(width: 12),

                            // Status toggle button (오른쪽)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isDone ? Colors.black : Colors.white,
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: Text(
                                isDone ? '완료됨' : '진행중',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isDone
                                      ? Colors.white
                                      : Colors.grey[600],
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Action buttons (match plan bottom sheet style)
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _showEditBottomSheet(context),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                      color: Colors.grey[200]!,
                                    ),
                                  ),
                                  child: const Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit,
                                        size: 20,
                                        color: Colors.black87,
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        '수정하기',
                                        style: TextStyle(
                                          color: Colors.black87,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  Navigator.pop(context);
                                  await DeleteConfirmationDialog.showDeleteDialog(
                                    context: context,
                                    todo: todo,
                                    docId: docId,
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                      color: Colors.grey[200]!,
                                    ),
                                  ),
                                  child: const Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: Colors.red,
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        '삭제하기',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Details section
                        DetailItem(
                          leading: Icon(
                            Icons.edit_note,
                            color: Colors.orange[600],
                            size: 22,
                          ),
                          title: '메모',
                          subtitle: '메모 추가하기',
                          onTap: () => MemoDialog.show(
                            context: context,
                            todo: todo,
                            docId: docId,
                          ),
                        ),
                        DetailItem(
                          leading: Icon(
                            Icons.access_time,
                            color: Colors.pink[400],
                            size: 22,
                          ),
                          title: '시간 알림',
                          subtitle: '시간 설정하기',
                          onTap: () => TimeSelectionDialog.show(
                            context: context,
                            todo: todo,
                            docId: docId,
                            interactive: true,
                            onSelected: (picked) async {
                              final String timeString =
                                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                              try {
                                await FirebaseFirestore.instance
                                    .collection('todos')
                                    .doc(docId)
                                    .update({'time': timeString});
                                if (context.mounted) {
                                  CommonSnackBar.show(
                                    context,
                                    '시간 알림이 설정되었습니다',
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  CommonSnackBar.show(context, '시간 설정에 실패했습니다');
                                }
                              }
                            },
                          ),
                        ),
                        DetailItem(
                          leading: Icon(
                            Icons.today,
                            color: Colors.orange[500],
                            size: 22,
                          ),
                          title: '오늘 하기',
                          subtitle: '오늘 할일로 복사',
                          onTap: () => _repeatToday(context),
                        ),
                        DetailItem(
                          leading: Icon(
                            Icons.calendar_month,
                            color: Colors.green[600],
                            size: 22,
                          ),
                          title: '날짜 바꾸기',
                          subtitle: '다른 날짜 선택',
                          onTap: () => DateChangeDialog.show(
                            context: context,
                            todo: todo,
                            docId: docId,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Removed unused _CenteredLabel after UI alignment with plan bottom sheet
