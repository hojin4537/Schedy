import 'package:flutter/material.dart';
import 'todo_list.dart';

class TodoSection extends StatelessWidget {
  final TextEditingController todoController;
  final DateTime? selectedDay;
  final String? selectedCategoryId;
  final Function(String) onAddTodo;

  const TodoSection({
    Key? key,
    required this.todoController,
    required this.selectedDay,
    required this.selectedCategoryId,
    required this.onAddTodo,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Schedule Header
        Column(
          children: [
            Text(
              'TODO',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w400,
                letterSpacing: 1.2,
                color: Colors.black,
              ),
            ),
            SizedBox(height: 6),
            Container(width: 48, height: 2, color: Colors.black),
          ],
        ),
        SizedBox(height: 25),
        // Add Todo Input - Minimalist Style
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(23),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            border: Border.all(color: Colors.grey[100]!),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      child: TextField(
                        controller: todoController,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w300,
                          color: Colors.black,
                        ),
                        decoration: InputDecoration(
                          hintText: '할 일을 입력하세요',
                          hintStyle: TextStyle(
                            color: Colors.grey[500],
                            fontWeight: FontWeight.w300,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          isDense: true,
                        ),
                        textInputAction: TextInputAction.done,
                        keyboardType: TextInputType.text,
                        enableInteractiveSelection: true,
                        onSubmitted: (text) {
                          if (text.trim().isNotEmpty) {
                            onAddTodo(text);
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6),
              Container(
                width: double.infinity,
                height: 1,
                color: Colors.grey[200]!,
              ),
            ],
          ),
        ),
        SizedBox(height: 32),
        // Todo List or Empty State
        _buildTodoListOrEmptyState(),
      ],
    );
  }

  Widget _buildTodoListOrEmptyState() {
    // 선택된 날짜가 없으면 빈 상태 표시
    if (selectedDay == null) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 24,
              color: Colors.grey[300],
            ),
            SizedBox(height: 12),
            Text(
              '날짜를 선택해주세요',
              style: TextStyle(
                color: Colors.grey[500],
                fontWeight: FontWeight.w300,
              ),
            ),
            SizedBox(height: 6),
            Text(
              '캘린더에서 날짜를 선택하면 할일을 볼 수 있습니다',
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[400],
                fontWeight: FontWeight.w400,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      );
    }

    // 선택된 날짜의 할일 목록 표시
    return Container(
      width: double.infinity,
      child: todoList(selectedDay, selectedCategoryId),
    );
  }
}
