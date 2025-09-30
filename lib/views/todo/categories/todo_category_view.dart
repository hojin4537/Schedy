import 'package:flutter/material.dart';
import '../../../viewmodels/todo/todo_category_viewmodel.dart';
import '../../../models/category/category_model.dart';

class TodoCategoryView extends StatefulWidget {
  final DateTime? selectedDay;
  final Function(String?)? onCategorySelected;
  const TodoCategoryView({
    super.key,
    this.selectedDay,
    this.onCategorySelected,
  });

  @override
  State<TodoCategoryView> createState() => _TodoCategoryViewState();
}

class _TodoCategoryViewState extends State<TodoCategoryView> {
  late final TodoCategoryViewModel _categoryVm;
  @override
  void initState() {
    super.initState();
    _categoryVm = TodoCategoryViewModel();
    _categoryVm.addListener(() {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category Header - 피그마 스타일
          _buildCategoryHeaderSection(),
          // Categories with Todo Lists - Live updates from ViewModel
          StreamBuilder<List<CategoryModel>>(
            stream: _categoryVm.getUserCategoriesStream(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const SizedBox.shrink();
              }

              if (!snapshot.hasData) {
                return const SizedBox.shrink();
              }

              final categories = snapshot.data!;
              final computedDefault = _categoryVm.computeDefaultSelection(
                categories,
              );
              if (computedDefault != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  _categoryVm.selectCategory(computedDefault);
                  widget.onCategorySelected?.call(computedDefault);
                });
              }
              final selectedCategoryId = _categoryVm.selectedCategoryId;

              return Column(
                children: categories.map((category) {
                  // 선택된 카테고리가 있으면 해당 카테고리만 표시, 없으면 모든 카테고리 표시
                  if (selectedCategoryId != null &&
                      selectedCategoryId != category.id) {
                    return const SizedBox.shrink();
                  }
                  return _buildCategorySection(category);
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryHeaderSection() {
    return Container(
      height: 50,
      width: double.infinity,

      child: Container(
        height: 46,
        child: StreamBuilder<List<CategoryModel>>(
          stream: _categoryVm.getUserCategoriesStream(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const SizedBox.shrink();
            }

            final categories = snapshot.data!;

            final initialIndex = _categoryVm.indexOfSelected(categories);

            // 인디케이터 색상은 검은색으로 고정

            return _CustomTabBar(
              categories: categories,
              selectedIndex: initialIndex,
              onTabSelected: (index) {
                final id = categories[index].id;
                _categoryVm.selectCategory(id);
                widget.onCategorySelected?.call(id);
              },
              selectedDay: widget.selectedDay,
              categoryVm: _categoryVm,
            );
          },
        ),
      ),
    );
  }

  Widget _buildCategorySection(CategoryModel category) {
    return Container(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Todo List for this category
          Container(
            color: Colors.white, // 흰색으로 변경
            child: const SizedBox.shrink(), // 투두 리스트는 todo_view에서 처리
          ),
        ],
      ),
    );
  }
}

class _CustomTabBar extends StatefulWidget {
  final List<CategoryModel> categories;
  final int selectedIndex;
  final Function(int) onTabSelected;
  final DateTime? selectedDay;
  final TodoCategoryViewModel categoryVm;

  const _CustomTabBar({
    required this.categories,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.selectedDay,
    required this.categoryVm,
  });

  @override
  State<_CustomTabBar> createState() => _CustomTabBarState();
}

class _CustomTabBarState extends State<_CustomTabBar>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.selectedIndex;
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(widget.categories.length, (index) {
            final category = widget.categories[index];
            final isSelected = _currentIndex == index;

            return GestureDetector(
              onTap: () {
                if (_currentIndex != index) {
                  setState(() {
                    _currentIndex = index;
                  });
                  _animationController.reset();
                  _animationController.forward();
                  widget.onTabSelected(index);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: StreamBuilder<int>(
                  stream: widget.categoryVm.getTodoCountByCategory(
                    category.id,
                    widget.selectedDay,
                  ),
                  builder: (context, snapshot) {
                    final count = snapshot.data ?? 0;
                    final hasCount = count > 0;
                    final label = hasCount
                        ? '${category.name} (${count})'
                        : category.name;

                    return Container(
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.black : Colors.grey[100],
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey[200]!, width: 1),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      constraints: const BoxConstraints(minHeight: 32),
                      child: Align(
                        alignment: Alignment.center,
                        child: Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'Pretendard',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? Colors.white
                                : (category.name == '일반'
                                      ? Colors.black
                                      : category.color),
                          ),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.visible,
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
