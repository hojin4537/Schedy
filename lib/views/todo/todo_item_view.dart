import 'dart:async';
import 'package:flutter/material.dart';
import '../../viewmodels/todo/todo_list_viewmodel.dart';
import '../../models/todo/todo_list_item_model.dart';
import 'todo_bottom_sheet_view.dart';

class TodoItemView extends StatelessWidget {
  final TodoListItemModel todo;
  final String docId;
  final DateTime selectedDate;
  final VoidCallback? onLongPress;

  const TodoItemView({
    super.key,
    required this.todo,
    required this.docId,
    required this.selectedDate,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = todo.isDone;
    final String memo = todo.memo?.trim() ?? '';
    final bool hasDeadline = todo.hasDeadline;

    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.white,
          barrierColor: Colors.black.withOpacity(0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          isScrollControlled: true,
          builder: (context) => TodoBottomSheet(
            todo: TodoListViewModel().convertToMap(todo),
            docId: docId,
            selectedDate: selectedDate,
          ),
        );
      },
      onLongPress: onLongPress,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 24),
        height: 60,
        decoration: BoxDecoration(color: Colors.white), // 흰색으로 변경
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Checkbox - 피그마 스타일: h-20 w-5 (tap 영역은 38로 확대, UI는 동일)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                unawaited(TodoListViewModel().toggleTodoDone(docId, isDone));
              },
              child: SizedBox(
                width: 44, // 22(아이콘) + 16(기존 간격)
                height: 44,
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 80,
                      child: isDone
                          ? Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: Colors.grey[700],
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white,
                              ),
                            )
                          : Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                shape: BoxShape.circle,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            // Content - 피그마 스타일: h-12 w-[323px]
            Expanded(
              child: SizedBox(
                height: 48,
                child: Stack(
                  children: [
                    // Title - 피그마 스타일: text-[16px] Pretendard:Bold top-0
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Text(
                        todo.text,
                        style: TextStyle(
                          fontFamily: 'Pretendard',
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: isDone ? Colors.grey[500] : Colors.black,
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationColor: isDone ? Colors.grey[500] : null,
                          decorationThickness: isDone ? 1.2 : null,
                        ),
                      ),
                    ),
                    // Meta info - 피그마 스타일: top-[26px]
                    Positioned(
                      top: 26,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Memo - 피그마 스타일: text-[14px] Pretendard:Regular
                          Expanded(
                            child: Text(
                              memo.isNotEmpty ? memo : '메모를 입력하세요...',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Pretendard',
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: memo.isNotEmpty
                                    ? Colors.black
                                    : Colors.grey[500],
                              ),
                            ),
                          ),
                          // Time - 피그마 스타일: text-[14px] Pretendard:Regular
                          if (hasDeadline)
                            Text(
                              todo.deadline ?? '',
                              style: TextStyle(
                                fontFamily: 'Pretendard',
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: Colors.black,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
