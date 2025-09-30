import 'package:flutter/material.dart';
import '../search/search_view.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/snackbar_view.dart';
import 'todo_settings_view.dart';
import 'categories/todo_category_view.dart';
import 'todo_calendar_section_view.dart';
import '../../viewmodels/todo/todo_viewmodel.dart';
import '../../viewmodels/todo/todo_list_viewmodel.dart';
import '../../viewmodels/todo/todo_category_viewmodel.dart';
import 'todo_input_bottom_sheet_view.dart';
import 'todo_item_view.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
  late TodoViewModel _viewModel;
  bool _isPageLoading = true; // 페이지 로딩 상태
  String? _selectedCategoryId; // 선택된 카테고리 ID

  @override
  void initState() {
    super.initState();

    _viewModel = TodoViewModel();

    // ViewModel의 상태 변화를 감지하여 UI 업데이트
    _viewModel.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });

    // 초기 데이터 로딩 완료 후 로딩 숨기기
    _initializeData();

    // 초기 카테고리 설정
    _initializeCategory();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  // Removed theme image navigation and pick handlers

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // 스크롤 시 흰색 배경
      appBar: CustomAppBar(
        centerTitle: null,
        onSearchTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SearchView()),
          );
        },
        actions: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TodoSettingsPage(),
                ),
              );
            },
            child: SvgPicture.asset(
              'assets/icons/more_horiz_icon.svg',
              width: 24,
              height: 24,
              colorFilter: const ColorFilter.mode(
                Colors.black,
                BlendMode.srcIn,
              ),
            ),
          ),
        ],
      ),
      body: _isPageLoading
          ? Container(
              color: Colors.white, // 흰색 배경
              child: const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                ),
              ),
            )
          : homeBody(),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget homeBody() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          const SizedBox(height: 24),
          TodoCalendarSection(
            focusedDay: _viewModel.focusedDay,
            selectedDay: _viewModel.selectedDay ?? _viewModel.focusedDay,
            onDaySelected: (date) {
              _viewModel.selectDay(date);
              setState(() {});
            },
            onMonthChanged: (date) {
              _viewModel.changeMonth(date);
              setState(() {});
            },
          ),
          const SizedBox(height: 12),
          // 흰색 박스 - 카테고리와 할일 목록만 (세로 꽉 차게)
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white, // 흰색으로 변경
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                // Categories Section
                TodoCategoryView(
                  selectedDay: _viewModel.selectedDay,
                  onCategorySelected: (categoryId) {
                    setState(() {
                      _selectedCategoryId = categoryId;
                    });
                  },
                ),
                const SizedBox(height: 12),
                // Todo List Section
                _buildTodoList(_viewModel.selectedDay),
                // 하단 여백
                const SizedBox(height: 260),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton(
      onPressed: () => _showTodoInputBottomSheet(),
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      elevation: 4,
      shape: const CircleBorder(),
      child: const Icon(Icons.add, size: 20),
    );
  }

  void _showTodoInputBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: Colors.transparent,
      backgroundColor: Colors.white,
      builder: (context) {
        return TodoInputBottomSheetView(
          selectedDay: _viewModel.selectedDay ?? DateTime.now(),
          selectedCategoryId: _selectedCategoryId,
          onSubmit: (text, categoryId, selectedDay) async {
            try {
              // 선택된 날짜와 카테고리 정보를 포함하여 할일 저장
              await _viewModel.addTodoWithCategory(
                text,
                categoryId,
                selectedDay,
              );
              if (mounted) {
                Navigator.of(context).pop();
                CommonSnackBar.show(context, '할일이 생성되었습니다.');
              }
            } catch (_) {
              if (mounted) {
                CommonSnackBar.show(context, '할일 생성에 실패했습니다.');
              }
            }
          },
        );
      },
    );
  }

  Widget _buildTodoList(DateTime? selectedDay) {
    return StreamBuilder(
      stream: TodoListViewModel().getTodoListStream(),
      builder: (context, snapshot) {
        // 에러 상태
        if (snapshot.hasError) {
          return _buildErrorMessage(snapshot.error.toString());
        }

        // 로딩 상태
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final allDocs = snapshot.data!.docs;
        final viewModel = TodoListViewModel();

        // 할일 필터링
        final filteredTodos = viewModel.filterTodos(
          allDocs,
          selectedDay ?? DateTime.now(),
          _selectedCategoryId,
        );

        // 할일이 없는 경우
        if (filteredTodos.isEmpty) {
          return _buildEmptyState();
        }

        // 할일이 있는 경우
        return _buildTodoItems(filteredTodos, selectedDay);
      },
    );
  }

  Widget _buildErrorMessage(String error) {
    return Container(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              '데이터를 불러올 수 없습니다',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '잠시 후 다시 시도해주세요',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 24),
            Image.asset(
              'assets/images/no_task_available.png',
              width: 140,
              height: 130,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 8),
            Text(
              '할일이 없습니다',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '새로운 할일을 추가해보세요!',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodoItems(List filteredTodos, DateTime? selectedDay) {
    return Column(
      children: [
        // 할일 아이템들
        ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: filteredTodos.length,
          itemBuilder: (context, index) {
            final todo = filteredTodos[index];
            return TodoItemView(
              todo: todo,
              docId: todo.id,
              selectedDate: selectedDay ?? DateTime.now(),
            );
          },
        ),
        // 하단 여백
      ],
    );
  }

  Future<void> _initializeData() async {
    try {
      // ViewModel의 데이터 로딩 상태 확인
      await Future.delayed(const Duration(milliseconds: 200));

      // 테마 이미지 로딩을 기다리지 않고 바로 로딩 완료
      // 테마 이미지는 백그라운드에서 비동기로 로드됨
      if (mounted) {
        setState(() {
          _isPageLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isPageLoading = false;
        });
      }
    }
  }

  Future<void> _initializeCategory() async {
    try {
      // TodoCategoryViewModel을 통해 기본 카테고리 설정
      final categoryViewModel = TodoCategoryViewModel();
      final categoriesStream = categoryViewModel.getUserCategoriesStream();
      final categories = await categoriesStream.first;

      if (categories.isNotEmpty && mounted) {
        // '일반' 카테고리를 기본으로 선택
        final defaultCategory = categories.firstWhere(
          (cat) => cat.isGeneral,
          orElse: () => categories.first,
        );
        setState(() {
          _selectedCategoryId = defaultCategory.id;
        });
      }
    } catch (e) {
      // 에러가 발생해도 앱이 중단되지 않도록 처리
      print('카테고리 초기화 중 오류: $e');
    }
  }
}
