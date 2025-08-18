import 'package:schedy/services/firebase_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../settings/settings.dart';
import '../event/event_view.dart';
import 'todoSettings.dart';
import '../../widgets/todo/todo_categories_section.dart';
import '../../widgets/todo/todo_section.dart';
import '../../widgets/todo/todo_calendar_section.dart';
import 'dart:ui';

class TodoView extends StatefulWidget {
  final int selectedIndex;
  final void Function(int) onTabChanged;
  const TodoView({
    super.key,
    required this.selectedIndex,
    required this.onTabChanged,
  });

  @override
  State<TodoView> createState() => _TodoViewState();
}

class _TodoViewState extends State<TodoView> {
  final TextEditingController todoController = TextEditingController();
  final ScrollController _scrollController = ScrollController(); // 스크롤 컨트롤러 추가
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _selectedCategoryId; // 선택된 카테고리 ID
  Color? _selectedCategoryColor; // 선택된 카테고리 색상

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    // 기본 카테고리 설정 (일반)
    _selectedCategoryId = null;
    _selectedCategoryColor = Color(4288585374);
  }

  @override
  void dispose() {
    _scrollController.dispose(); // 스크롤 컨트롤러 해제
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
              ),
              child: SafeArea(
                child: Container(
                  height: 60,
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Left - Brand Logo
                      Text(
                        'Schedy',
                        style: TextStyle(
                          fontFamily: 'FiraSans',
                          color: Colors.black,
                          fontWeight: FontWeight.w500,
                          fontSize: 18,
                          letterSpacing: 1.5,
                        ),
                      ),
                      // Right - Menu
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const TodoSettingsPage(),
                            ),
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.all(0),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          child: SvgPicture.asset(
                            "assets/icons/more_horiz_icon.svg",
                            width: 20,
                            height: 20,
                            colorFilter: ColorFilter.mode(
                              Colors.black,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: homeBody(),
    );
  }

  Widget homeBody() {
    switch (widget.selectedIndex) {
      case 0:
        return SingleChildScrollView(
          key: PageStorageKey<String>('todo_scroll_view'), // 스크롤 위치 저장 키
          controller: _scrollController, // 스크롤 컨트롤러 연결
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 16.0,
            ),
            child: Column(
              children: [
                // Calendar Section
                TodoCalendarSection(
                  focusedDay: _focusedDay,
                  selectedDay: _selectedDay,
                  onDaySelected: (date) {
                    setState(() {
                      _selectedDay = date;
                    });
                  },
                  onMonthChanged: (date) {
                    setState(() {
                      _focusedDay = date;
                    });
                  },
                ),
                const SizedBox(height: 32),
                // Categories Section
                TodoCategoriesSection(
                  selectedCategoryId: _selectedCategoryId,
                  selectedCategoryColor: _selectedCategoryColor,
                  onCategorySelected: (categoryId, color) {
                    setState(() {
                      _selectedCategoryId = categoryId == '일반'
                          ? null
                          : categoryId;
                      _selectedCategoryColor = color;
                    });
                  },
                  getColorFromString: _getColorFromString,
                ),
                SizedBox(height: 20),
                // Todo Section
                TodoSection(
                  todoController: todoController,
                  selectedDay: _selectedDay,
                  selectedCategoryId: _selectedCategoryId,
                  onAddTodo: _addTodo,
                ),
                SizedBox(height: 300),
              ],
            ),
          ),
        );
      case 1:
        return const SettingsPage();
      case 3:
        return EventView();
      default:
        return Container();
    }
  }

  // int 값을 Color로 변환
  Color _getColorFromString(dynamic colorValue) {
    if (colorValue is int) {
      return Color(colorValue);
    } else {
      return Colors.grey;
    }
  }

  void _addTodo(String text) async {
    if (text.trim().isEmpty) {
      return;
    }

    if (_selectedDay == null) {
      return;
    }

    try {
      await saveTodo(
        _selectedDay!,
        text.trim(),
        categoryId: _selectedCategoryId,
      );

      // 입력 필드 초기화
      todoController.clear();

      // 포커스 해제
      FocusScope.of(context).unfocus();

      // UI 업데이트를 위해 setState 호출
      setState(() {});
    } catch (e) {
      print('할일 추가 실패: $e');
      print('에러 스택: ${StackTrace.current}');
      // 에러 처리 (필요시 스낵바 표시)
    }
  }
}
