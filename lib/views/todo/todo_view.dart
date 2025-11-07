import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
import '../event/sections/event_calendar_section_view.dart';
import '../event/sections/event_list_section_view.dart';
import '../event/bottomsheets/event_input_bottom_sheet_view.dart';
import '../event/event_add_view.dart';
import '../../viewmodels/event/event_viewmodel.dart';
import '../../viewmodels/event/event_creation_viewmodel.dart';
import '../../models/todo/todo_list_item_model.dart';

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

enum _TodoPageMode { todo, schedule }

class _TodoViewState extends State<TodoView> {
  final TextEditingController todoController = TextEditingController();
  late TodoViewModel _todoViewModel;
  late final TodoListViewModel _todoListViewModel;
  late EventViewModel _eventViewModel;
  late EventCreationViewModel _eventCreationViewModel;
  bool _isTodoLoading = true;
  bool _isEventLoading = true;
  String? _selectedCategoryId;
  _TodoPageMode _mode = _TodoPageMode.todo;
  List<TodoListItemModel> _currentTodos = [];
  bool _isReorderingTodos = false;

  @override
  void initState() {
    super.initState();
    _todoViewModel = TodoViewModel();
    _todoListViewModel = TodoListViewModel();
    _eventViewModel = EventViewModel()..init();
    _eventCreationViewModel = EventCreationViewModel();
    _todoViewModel.addListener(_handleTodoUpdated);
    _eventViewModel.addListener(_handleEventUpdated);
    _initializeTodoData();
    _initializeEventData();
    _initializeCategory();
  }

  @override
  void dispose() {
    _todoViewModel.removeListener(_handleTodoUpdated);
    _eventViewModel.removeListener(_handleEventUpdated);
    _todoViewModel.dispose();
    _todoListViewModel.dispose();
    _eventViewModel.dispose();
    _eventCreationViewModel.dispose();
    todoController.dispose();
    super.dispose();
  }

  void _handleTodoUpdated() {
    if (!mounted) return;
    setState(() {});
  }

  void _handleEventUpdated() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoading = _mode == _TodoPageMode.todo
        ? _isTodoLoading
        : _isEventLoading;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        centerTitle: null,
        onSearchTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SearchView()),
          );
        },
        actions: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _mode == _TodoPageMode.todo
                ? _buildTodoAction()
                : _buildScheduleAction(),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          _buildModeToggle(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: isLoading
                  ? _buildLoadingView()
                  : _mode == _TodoPageMode.todo
                  ? _buildTodoContent()
                  : _buildScheduleContent(),
            ),
          ),
        ],
      ),
      floatingActionButton: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _mode == _TodoPageMode.todo
            ? _buildTodoFloatingActionButton()
            : _buildScheduleFloatingActionButton(),
      ),
    );
  }

  Widget _buildModeToggle() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: _TodoPageMode.values.map((mode) {
          final bool isActive = _mode == mode;
          final String label = mode == _TodoPageMode.todo ? '할일' : '일정';
          return Expanded(
            child: GestureDetector(
              onTap: () => _updateMode(mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isActive ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isActive ? Colors.black : Colors.grey[500],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTodoContent() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          const SizedBox(height: 24),
          TodoCalendarSection(
            focusedDay: _todoViewModel.focusedDay,
            selectedDay:
                _todoViewModel.selectedDay ?? _todoViewModel.focusedDay,
            onDaySelected: (date) {
              _todoViewModel.selectDay(date);
              setState(() {});
            },
            onMonthChanged: (date) {
              _todoViewModel.changeMonth(date);
              setState(() {});
            },
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                TodoCategoryView(
                  selectedDay: _todoViewModel.selectedDay,
                  onCategorySelected: (categoryId) {
                    setState(() {
                      _selectedCategoryId = categoryId;
                    });
                  },
                ),
                const SizedBox(height: 12),
                _buildTodoList(_todoViewModel.selectedDay),
                const SizedBox(height: 260),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleContent() {
    return AnimatedBuilder(
      animation: _eventViewModel,
      builder: (context, _) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 24, 0, 100),
            child: Column(
              children: [
                PlanCalendarSection(
                  focusedDay: _eventViewModel.focusedDay,
                  selectedDay: _eventViewModel.selectedDay,
                  onDaySelected: (date) {
                    _eventViewModel.onDaySelected(date);
                  },
                  onMonthChanged: (date) {
                    _eventViewModel.onMonthChanged(date);
                  },
                ),
                PlanListSection(selectedDay: _eventViewModel.selectedDay),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTodoFloatingActionButton() {
    return FloatingActionButton(
      key: const ValueKey('todo_fab'),
      onPressed: _showTodoInputBottomSheet,
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      elevation: 4,
      shape: const CircleBorder(),
      child: const Icon(Icons.add, size: 20),
    );
  }

  Widget _buildScheduleFloatingActionButton() {
    return FloatingActionButton(
      key: const ValueKey('schedule_fab'),
      onPressed: _showEventInputBottomSheet,
      backgroundColor: Colors.white,
      foregroundColor: Colors.black,
      elevation: 4,
      shape: const CircleBorder(),
      child: const Icon(Icons.add, size: 20),
    );
  }

  Widget _buildTodoAction() {
    return GestureDetector(
      key: const ValueKey('todo_action'),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const TodoSettingsPage()),
        );
      },
      child: SvgPicture.asset(
        'assets/icons/more_horiz_icon.svg',
        width: 24,
        height: 24,
        colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn),
      ),
    );
  }

  Widget _buildScheduleAction() {
    return GestureDetector(
      key: const ValueKey('schedule_action'),
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EventAddView(
              focusedDay:
                  _eventViewModel.selectedDay ?? _eventViewModel.focusedDay,
            ),
          ),
        );
        if (result != null &&
            result is Map<String, dynamic> &&
            result['start'] != null &&
            result['title'] != null) {
          try {
            await _eventViewModel.saveFromResult(result);
            _showScheduleSuccess();
          } catch (error) {
            _showScheduleError(error);
          }
        }
      },
      child: SvgPicture.asset(
        'assets/plus_icon.svg',
        width: 24,
        height: 24,
        colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn),
      ),
    );
  }

  Widget _buildLoadingView() {
    return Container(
      color: Colors.white,
      child: const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
        ),
      ),
    );
  }

  Widget _buildTodoList(DateTime? selectedDay) {
    final baseDate = selectedDay ?? DateTime.now();
    return StreamBuilder<QuerySnapshot>(
      stream: _todoListViewModel.getTodoListStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorMessage(snapshot.error.toString());
        }
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final allDocs = snapshot.data!.docs;
        final filteredTodos = _todoListViewModel.filterTodos(
          allDocs,
          selectedDay ?? baseDate,
          _selectedCategoryId,
        );
        final sortedTodos = _sortTodos(filteredTodos, baseDate);

        if (!_isReorderingTodos) {
          if (_shouldReplaceCurrentTodos(sortedTodos)) {
            _currentTodos = List<TodoListItemModel>.from(sortedTodos);
          } else if (sortedTodos.isEmpty && _currentTodos.isNotEmpty) {
            _currentTodos = [];
          }
        }

        final displayTodos = _currentTodos.isEmpty && !_isReorderingTodos
            ? sortedTodos
            : _currentTodos;

        if (displayTodos.isEmpty) {
          return _buildEmptyState();
        }

        return _buildTodoItems(displayTodos, selectedDay);
      },
    );
  }

  Widget _buildErrorMessage(String error) {
    return SizedBox(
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
    return Center(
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
          const Text(
            '할일이 없습니다',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '새로운 할일을 추가해보세요!',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodoItems(List<TodoListItemModel> todos, DateTime? selectedDay) {
    final DateTime baseDate = selectedDay ?? DateTime.now();
    return Column(
      children: [
        ReorderableListView.builder(
          key: const ValueKey('todo_reorderable_list'),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          buildDefaultDragHandles: false,
          itemCount: todos.length,
          onReorder: (oldIndex, newIndex) {
            _handleTodoReorder(oldIndex, newIndex);
          },
          itemBuilder: (context, index) {
            final todo = todos[index];
            final tile = TodoItemView(
              todo: todo,
              docId: todo.id,
              selectedDate: baseDate,
              onLongPress: todo.isDone
                  ? () {
                      HapticFeedback.lightImpact();
                      _showCompletedReorderBlocked();
                    }
                  : null,
            );

            if (todo.isDone) {
              return KeyedSubtree(key: ValueKey(todo.id), child: tile);
            }

            return KeyedSubtree(
              key: ValueKey(todo.id),
              child: ReorderableDelayedDragStartListener(
                index: index,
                child: tile,
              ),
            );
          },
        ),
        const SizedBox(height: 260),
      ],
    );
  }

  Future<void> _handleTodoReorder(int oldIndex, int newIndex) async {
    if (_currentTodos.isEmpty) return;

    int adjustedNewIndex = newIndex.clamp(0, _currentTodos.length);
    if (oldIndex < adjustedNewIndex) {
      adjustedNewIndex -= 1;
    }
    adjustedNewIndex = adjustedNewIndex.clamp(0, _currentTodos.length - 1);

    final movingItem = _currentTodos[oldIndex];
    final int doneStart = _firstDoneIndex(_currentTodos);
    final int doneBoundary = doneStart == -1 ? _currentTodos.length : doneStart;

    if (movingItem.isDone && adjustedNewIndex < doneBoundary) {
      HapticFeedback.mediumImpact();
      _showCompletedReorderBlocked();
      setState(() {});
      return;
    }

    if (!movingItem.isDone &&
        doneBoundary != _currentTodos.length &&
        adjustedNewIndex >= doneBoundary) {
      adjustedNewIndex = doneBoundary - 1;
      if (adjustedNewIndex < 0) {
        adjustedNewIndex = 0;
      }
    }

    final updated = List<TodoListItemModel>.from(_currentTodos);
    final item = updated.removeAt(oldIndex);
    updated.insert(adjustedNewIndex, item);

    final lockedUpdated = [
      for (int i = 0; i < updated.length; i++)
        updated[i].copyWith(manualOrder: i.toDouble(), manualOrderLocked: true),
    ];

    setState(() {
      _isReorderingTodos = true;
      _currentTodos = lockedUpdated;
    });

    try {
      await _todoListViewModel.updateManualOrder(lockedUpdated);
      HapticFeedback.selectionClick();
    } catch (e) {
      _showReorderError();
    } finally {
      if (mounted) {
        setState(() {
          _isReorderingTodos = false;
        });
      } else {
        _isReorderingTodos = false;
      }
    }
  }

  List<TodoListItemModel> _sortTodos(
    List<TodoListItemModel> todos,
    DateTime baseDate,
  ) {
    final undone = <TodoListItemModel>[];
    final done = <TodoListItemModel>[];
    for (final todo in todos) {
      if (todo.isDone) {
        done.add(todo);
      } else {
        undone.add(todo);
      }
    }

    undone.sort((a, b) => _compareTodos(a, b, baseDate));
    done.sort((a, b) => _compareTodos(a, b, baseDate));

    return [...undone, ...done];
  }

  int _compareTodos(
    TodoListItemModel a,
    TodoListItemModel b,
    DateTime baseDate,
  ) {
    final bool lockedA = (a.manualOrder != null) && a.manualOrderLocked;
    final bool lockedB = (b.manualOrder != null) && b.manualOrderLocked;
    if (lockedA && lockedB) {
      final diff = a.manualOrder!.compareTo(b.manualOrder!);
      if (diff != 0) return diff;
    } else if (lockedA && !lockedB) {
      return -1;
    } else if (!lockedA && lockedB) {
      return 1;
    }

    final aDeadline = _hasDeadline(a);
    final bDeadline = _hasDeadline(b);
    if (!a.isDone && !b.isDone) {
      if (aDeadline != bDeadline) {
        return aDeadline ? -1 : 1;
      }
      if (aDeadline && bDeadline) {
        final aTime = _deadlineDateTime(a, baseDate);
        final bTime = _deadlineDateTime(b, baseDate);
        if (aTime != null && bTime != null) {
          final timeDiff = aTime.compareTo(bTime);
          if (timeDiff != 0) return timeDiff;
        }
      }
    }

    final aCreated = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final bCreated = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final createdDiff = aCreated.compareTo(bCreated);
    if (createdDiff != 0) {
      return createdDiff;
    }

    return a.id.compareTo(b.id);
  }

  DateTime? _deadlineDateTime(TodoListItemModel todo, DateTime baseDate) {
    final deadline = todo.deadline?.trim();
    if (deadline == null || deadline.isEmpty) {
      return null;
    }

    try {
      final parts = deadline.split(':');
      if (parts.length >= 2) {
        final hour = int.tryParse(parts[0]) ?? 0;
        final minute = int.tryParse(parts[1]) ?? 0;
        return DateTime(
          baseDate.year,
          baseDate.month,
          baseDate.day,
          hour,
          minute,
        );
      }

      // 간단한 시간 파싱 (HH:MM 형식)
      if (RegExp(r'^\d{2}:\d{2}$').hasMatch(deadline)) {
        final parts = deadline.split(':');
        final hour = int.tryParse(parts[0]) ?? -1;
        final minute = int.tryParse(parts[1]) ?? -1;
        if (hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59) {
          return DateTime(
            baseDate.year,
            baseDate.month,
            baseDate.day,
            hour,
            minute,
          );
        }
      }
    } catch (_) {}

    return DateTime(baseDate.year, baseDate.month, baseDate.day);
  }

  bool _hasDeadline(TodoListItemModel todo) {
    final deadline = todo.deadline;
    return deadline != null && deadline.trim().isNotEmpty;
  }

  int _firstDoneIndex(List<TodoListItemModel> todos) {
    return todos.indexWhere((todo) => todo.isDone);
  }

  bool _shouldReplaceCurrentTodos(List<TodoListItemModel> newList) {
    if (_currentTodos.isEmpty) {
      return newList.isNotEmpty;
    }
    if (newList.isEmpty) {
      return _currentTodos.isNotEmpty;
    }
    if (_currentTodos.length != newList.length) {
      return true;
    }
    for (int i = 0; i < newList.length; i++) {
      final existing = _currentTodos[i];
      final incoming = newList[i];
      if (existing.id != incoming.id ||
          existing.isDone != incoming.isDone ||
          existing.manualOrder != incoming.manualOrder ||
          existing.deadline != incoming.deadline ||
          existing.text != incoming.text ||
          existing.memo != incoming.memo ||
          existing.manualOrderLocked != incoming.manualOrderLocked) {
        return true;
      }
    }
    return false;
  }

  void _showCompletedReorderBlocked() {
    if (!mounted) return;
    CommonSnackBar.show(context, '완료된 할일은 위로 이동할 수 없어요.');
  }

  void _showReorderError() {
    if (!mounted) return;
    CommonSnackBar.show(context, '순서를 저장하지 못했습니다. 다시 시도해 주세요.');
  }

  void _showTodoInputBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: Colors.transparent,
      backgroundColor: Colors.white,
      builder: (context) {
        return TodoInputBottomSheetView(
          selectedDay: _todoViewModel.selectedDay ?? DateTime.now(),
          selectedCategoryId: _selectedCategoryId,
          onSubmit: (text, categoryId, selectedDay, deadline) async {
            try {
              await _todoViewModel.addTodoWithCategory(
                text,
                categoryId,
                selectedDay,
                deadline: deadline,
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

  void _showEventInputBottomSheet() {
    final DateTime selectedDay =
        _eventViewModel.selectedDay ?? _eventViewModel.focusedDay;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: Colors.transparent,
      backgroundColor: Colors.white,
      builder: (context) {
        return EventInputBottomSheetView(
          selectedDay: selectedDay,
          onSubmit: (text, day, categoryId, parsedResult) async {
            try {
              if (parsedResult != null) {
                final result = await _eventCreationViewModel
                    .convertToEventResult(parsedResult, day, text, categoryId);
                await _eventViewModel.saveFromResult(result);
              } else {
                final result = await _eventCreationViewModel
                    .createDefaultEventResult(text, day, categoryId);
                await _eventViewModel.saveFromResult(result);
              }
              if (mounted) {
                Navigator.of(context).pop();
                _showScheduleSuccess();
              }
            } catch (error) {
              if (mounted) {
                _showScheduleError(error);
              }
            }
          },
        );
      },
    );
  }

  void _showScheduleSuccess() {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('일정이 생성되었습니다.')));
  }

  void _showScheduleError(Object error) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('일정 생성에 실패했습니다: $error')));
  }

  void _updateMode(_TodoPageMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
    });
  }

  Future<void> _initializeTodoData() async {
    try {
      await Future.delayed(const Duration(milliseconds: 200));
    } finally {
      if (mounted) {
        setState(() {
          _isTodoLoading = false;
        });
      }
    }
  }

  Future<void> _initializeEventData() async {
    try {
      await Future.delayed(const Duration(milliseconds: 300));
    } finally {
      if (mounted) {
        setState(() {
          _isEventLoading = false;
        });
      }
    }
  }

  Future<void> _initializeCategory() async {
    try {
      final categoryViewModel = TodoCategoryViewModel();
      final categoriesStream = categoryViewModel.getUserCategoriesStream();
      final categories = await categoriesStream.first;
      if (categories.isNotEmpty && mounted) {
        final defaultCategory = categories.firstWhere(
          (cat) => cat.isGeneral,
          orElse: () => categories.first,
        );
        setState(() {
          _selectedCategoryId = defaultCategory.id;
        });
      }
    } catch (e) {
      debugPrint('카테고리 초기화 중 오류: $e');
    }
  }
}
