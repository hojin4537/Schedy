import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../viewmodels/search/search_viewmodel.dart';
import '../../models/search/search_results_model.dart';
import '../../widgets/custom_app_bar.dart';

class SearchView extends StatefulWidget {
  const SearchView({super.key});

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  late final SearchViewModel _viewModel;
  bool _isPageLoading = true; // 페이지 로딩 상태

  @override
  void initState() {
    super.initState();

    _viewModel = SearchViewModel();

    // 초기 데이터 로딩 완료 후 로딩 숨기기
    _initializeData();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _initializeData() async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (mounted) {
      setState(() {
        _isPageLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        isSubPage: true,
        centerTitle: '검색',
        showSearchButton: false,
      ),
      body: _isPageLoading
          ? Container(
              color: Colors.white,
              child: const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                ),
              ),
            )
          : ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSearchField(),
                      const SizedBox(height: 20),
                      Expanded(
                        child: _viewModel.future == null
                            ? const _SearchEmptyState()
                            : FutureBuilder<SearchResultsModel>(
                                future: _viewModel.future,
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return const SizedBox.shrink(); // 로딩 상태는 전역에서 처리
                                  }
                                  if (!snapshot.hasData) {
                                    return const _SearchEmptyState();
                                  }
                                  final results = snapshot.data!;

                                  // 항상 _GroupedResults를 반환하여 탭이 표시되도록 함
                                  return _GroupedResults(
                                    query: _viewModel.query,
                                    todos: _viewModel.selectedTabIndex == 0
                                        ? results.todos
                                        : [],
                                    plans: _viewModel.selectedTabIndex == 1
                                        ? results.plans
                                        : [],
                                    todosCount: results.todos.length,
                                    plansCount: results.plans.length,
                                    viewModel: _viewModel,
                                    isEmpty: results.isEmpty,
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F7), // System_Gray6
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/search.svg',
            width: 20,
            height: 20,
            colorFilter: const ColorFilter.mode(
              Color(0xFFAEAEB2), // System_Gray2
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.center,
                    child: TextField(
                      controller: _viewModel.queryController,
                      onChanged: _viewModel.onQueryChanged,
                      textAlignVertical: TextAlignVertical.center,
                      style: const TextStyle(
                        fontFamily: 'Pretendard',
                        color: Colors.black,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: '일정 및 할일 검색',
                        hintStyle: const TextStyle(
                          fontFamily: 'Pretendard',
                          color: Color(0xFFAEAEB2), // System_Gray2
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ),
                if (_viewModel.query.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: _viewModel.clear,
                    child: SvgPicture.asset(
                      'assets/cancel_icon.svg',
                      width: 20,
                      height: 20,
                      colorFilter: const ColorFilter.mode(
                        Color(0xFFAEAEB2),
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupedResults extends StatelessWidget {
  final String query;
  final List<Map<String, dynamic>> todos;
  final List<Map<String, dynamic>> plans;
  final int todosCount;
  final int plansCount;
  final SearchViewModel viewModel;
  final bool isEmpty;
  const _GroupedResults({
    required this.query,
    required this.todos,
    required this.plans,
    required this.todosCount,
    required this.plansCount,
    required this.viewModel,
    this.isEmpty = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 탭 메뉴
        Row(
          children: [
            _buildTabButton('할 일', 0, todosCount),
            const SizedBox(width: 20),
            _buildTabButton('이벤트', 1, plansCount),
          ],
        ),
        const SizedBox(height: 16),
        // 검색 결과
        Expanded(
          child: Builder(
            builder: (context) {
              // 전체 검색 결과가 없을 때
              if (isEmpty) {
                return const _SearchEmptyState(message: '일치하는 검색결과가 없습니다');
              }

              // 현재 탭에 따라 결과가 있는지 확인
              final hasResults =
                  (viewModel.selectedTabIndex == 0 && todos.isNotEmpty) ||
                  (viewModel.selectedTabIndex == 1 && plans.isNotEmpty);

              if (!hasResults) {
                // 현재 탭에 결과가 없을 때 빈 상태 표시
                final message = viewModel.selectedTabIndex == 0
                    ? '일치하는 할 일이 없습니다'
                    : '일치하는 일정이 없습니다';
                return _SearchEmptyState(message: message);
              }

              // 결과가 있을 때 목록 표시
              return ListView(
                children: [
                  if (todos.isNotEmpty) ...[..._buildTodoItemsWithDates(todos)],
                  if (plans.isNotEmpty) ...[
                    if (todos.isNotEmpty) const SizedBox(height: 24),
                    ..._buildPlanItemsWithDates(plans),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  List<Widget> _buildTodoItemsWithDates(List<Map<String, dynamic>> todos) {
    if (todos.isEmpty) return [];

    // 날짜별로 그룹화
    Map<String, List<Map<String, dynamic>>> groupedTodos = {};
    for (var todo in todos) {
      final dateStr = (todo['date'] ?? '').toString();
      final dateKey = dateStr.isNotEmpty ? dateStr : 'no_date';
      groupedTodos.putIfAbsent(dateKey, () => []).add(todo);
    }

    List<Widget> widgets = [];
    groupedTodos.forEach((dateKey, todoList) {
      if (dateKey != 'no_date') {
        // 날짜 헤더 추가
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(left: 0, top: 6, bottom: 6),
            child: Text(
              _formatDateForHeader(dateKey),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
          ),
        );
      }

      // 해당 날짜의 할 일들 추가
      widgets.addAll(todoList.map((t) => _TodoResultItem(data: t)));
    });

    return widgets;
  }

  String _formatDateForHeader(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  List<Widget> _buildPlanItemsWithDates(List<Map<String, dynamic>> plans) {
    if (plans.isEmpty) return [];

    // 날짜별로 그룹화
    Map<String, List<Map<String, dynamic>>> groupedPlans = {};
    for (var plan in plans) {
      final startStr = (plan['start'] ?? '').toString();
      final dateKey = startStr.isNotEmpty ? startStr : 'no_date';
      groupedPlans.putIfAbsent(dateKey, () => []).add(plan);
    }

    List<Widget> widgets = [];
    groupedPlans.forEach((dateKey, planList) {
      if (dateKey != 'no_date') {
        // 날짜 헤더 추가
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(left: 0, top: 6, bottom: 6),
            child: Text(
              _formatDateForHeader(dateKey),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
          ),
        );
      }

      // 해당 날짜의 이벤트들 추가
      widgets.addAll(planList.map((p) => _PlanResultItem(data: p)));
    });

    return widgets;
  }

  Widget _buildTabButton(String label, int index, int count) {
    final isSelected = viewModel.selectedTabIndex == index;
    return GestureDetector(
      onTap: () => viewModel.setSelectedTab(index),
      child: Text(
        '$label ($count)',
        style: TextStyle(
          fontFamily: 'Pretendard',
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: isSelected ? Colors.black : Colors.grey[600],
        ),
      ),
    );
  }
}

class _TodoResultItem extends StatelessWidget {
  final Map<String, dynamic> data;
  const _TodoResultItem({required this.data});

  @override
  Widget build(BuildContext context) {
    final completed = (data['isDone'] == true) || (data['completed'] == true);
    final text = (data['text'] ?? data['title'] ?? '').toString();
    final memo = (data['memo'] ?? data['description'] ?? '').toString().trim();
    final hasTime = data['hasTime'] == true;
    final timeStr = (data['time'] ?? data['startTime'] ?? '').toString();

    return Container(
      height: 80,
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Checkbox - 피그마 스타일: h-20 w-5
          Container(
            width: 20,
            height: 80,
            child: completed
                ? Icon(
                    Icons.check_circle,
                    size: 20,
                    color: const Color(0xFF8E8E93),
                  )
                : Icon(
                    Icons.radio_button_unchecked,
                    size: 20,
                    color: Colors.grey[300],
                  ),
          ),
          const SizedBox(width: 18),
          // Content - 피그마 스타일: h-12 w-[323px]
          Container(
            width: 323,
            height: 48,
            child: Stack(
              children: [
                // Title - 피그마 스타일: text-[16px] Pretendard:Bold top-0
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Text(
                    text,
                    style: TextStyle(
                      fontFamily: 'Pretendard',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: completed ? Colors.grey[500] : Colors.black,
                      decoration: completed
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationColor: completed ? Colors.grey[500] : null,
                      decorationThickness: completed ? 1.2 : null,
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
                      if (hasTime && timeStr.isNotEmpty)
                        Text(
                          timeStr,
                          style: const TextStyle(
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
        ],
      ),
    );
  }
}

class _PlanResultItem extends StatelessWidget {
  final Map<String, dynamic> data;
  const _PlanResultItem({required this.data});

  @override
  Widget build(BuildContext context) {
    final title = (data['title'] ?? '').toString();
    final memo = (data['memo'] ?? '').toString();
    final start = data['start'] != null
        ? DateTime.tryParse(data['start'])
        : null;
    final end = data['end'] != null ? DateTime.tryParse(data['end']) : null;
    final isAllDay = data['allDay'] == true;
    final hasTime = data['hasTime'] == true;

    return Container(
      height: 80,
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 왼쪽 색깔 바
          Container(
            width: 6,
            height: 48,
            margin: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(color: _getEventColor(data)),
          ),
          // 일정 정보
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 제목
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Pretendard',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),
                // 메타 정보
                Builder(
                  builder: (context) {
                    // 메모가 있으면 항상 표시
                    final bool hasMemo = memo.isNotEmpty;

                    // 시간 정보가 있으면 시간 텍스트 생성
                    String? timeText;
                    if (!isAllDay && hasTime && start != null) {
                      final String startStr =
                          '${start.hour < 12 ? '오전' : '오후'} ${start.hour > 12 ? start.hour - 12 : start.hour}:${start.minute.toString().padLeft(2, '0')}';
                      final String endStr = end != null
                          ? ' ~ ${end.hour > 12 ? end.hour - 12 : end.hour}:${end.minute.toString().padLeft(2, '0')}'
                          : '';
                      timeText = startStr + endStr;
                    }

                    // 메모나 시간이 하나라도 있으면 표시
                    if (!hasMemo && timeText == null) {
                      return const SizedBox.shrink();
                    }

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // 메모 (왼쪽)
                        Expanded(
                          child: Text(
                            memo.isNotEmpty ? memo : '메모를 입력하세요...',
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
                        // 시간이 있을 때만 시간 표시
                        if (timeText != null)
                          Text(
                            timeText,
                            style: const TextStyle(
                              fontFamily: 'Pretendard',
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: Colors.black,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 이벤트 색상을 결정하는 헬퍼 메서드
  Color _getEventColor(Map<String, dynamic> event) {
    // categoryColor가 있으면 우선 사용
    if (event['categoryColor'] != null) {
      final color = Color((event['categoryColor'] as int));

      // 기본 카테고리("일반")인 경우 검은색으로 변경
      if (event['categoryName'] == '일반') {
        return Colors.black;
      }

      return color;
    }
    // color가 있으면 사용
    if (event['color'] != null) {
      final color = Color((event['color'] as num).toInt());

      // 기본 카테고리인 경우 검은색으로 변경
      if (event['categoryName'] == '일반') {
        return Colors.black;
      }

      // 카테고리 정보가 없는 기존 일정들은 기본 카테고리로 간주
      if (event['categoryName'] == null && event['categoryColor'] == null) {
        return Colors.black;
      }

      return color;
    }
    // 기본 색상 (기본 카테고리용)
    return Colors.black;
  }
}

class _SearchEmptyState extends StatelessWidget {
  final String? message;
  const _SearchEmptyState({this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 100),
          Image.asset('assets/images/search_image.png', width: 180),

          if (message == null) ...[
            Text(
              '검색어를 입력해',
              style: TextStyle(
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '할일/일정을 빠르게 찾아보세요!',
              style: TextStyle(
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
