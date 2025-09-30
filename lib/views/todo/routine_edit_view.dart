import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../widgets/time_selection_dialog_view.dart';
import '../../../widgets/snackbar_view.dart';
import '../../widgets/custom_app_bar.dart';

class RoutineEditPage extends StatefulWidget {
  final String routineId;
  final Map<String, dynamic> routine;

  const RoutineEditPage({
    super.key,
    required this.routineId,
    required this.routine,
  });

  @override
  State<RoutineEditPage> createState() => _RoutineEditPageState();
}

class _RoutineEditPageState extends State<RoutineEditPage> {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  final routineNameController = TextEditingController();

  DateTime? startDate;
  DateTime? endDate;
  String selectedRepeat = '매주'; // 테스트를 위해 매주로 변경
  TimeOfDay? selectedTime;
  String? selectedCategory;

  final List<String> repeatOptions = ['매일', '매주', '격주', '매월', '매년'];
  final List<String> weekdays = ['월', '화', '수', '목', '금', '토', '일'];
  Set<String> selectedWeekdays = {};
  Map<String, TimeOfDay> weekdayTimes = {};

  // Small circular color dot used in category sheet
  Widget _CategoryDot({required Color color}) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  void _initializeData() {
    // 기존 루틴 데이터로 초기화 (자연어 생성 루틴과 기존 루틴 모두 지원)
    routineNameController.text =
        widget.routine['title'] ?? widget.routine['name'] ?? '';

    if (widget.routine['startDate'] != null) {
      startDate = DateTime.tryParse(widget.routine['startDate']);
    }
    if (widget.routine['endDate'] != null) {
      endDate = DateTime.tryParse(widget.routine['endDate']);
    }

    // 반복 타입 (자연어 생성 루틴은 repeatType, 기존은 repeat)
    selectedRepeat =
        widget.routine['repeatType'] ?? widget.routine['repeat'] ?? '매일';

    if (widget.routine['time'] != null) {
      final timeStr = widget.routine['time'] as String;
      final parts = timeStr.split(':');
      if (parts.length == 2) {
        selectedTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
    }

    // 카테고리 (자연어 생성 루틴은 categoryName, 기존은 category)
    // null이면 '일반'으로 설정
    selectedCategory =
        widget.routine['categoryName'] ?? widget.routine['category'] ?? '일반';

    // 요일별 시간 데이터 초기화
    if (widget.routine['weekdays'] != null) {
      final weekdaysList = List<String>.from(widget.routine['weekdays']);
      selectedWeekdays = Set<String>.from(weekdaysList);
    } else {
      // 자연어로 생성된 루틴의 경우 repeatType에서 요일 정보 추출
      final repeatType =
          widget.routine['repeatType'] ?? widget.routine['repeat'] ?? '';
      if (repeatType.contains('매주') && repeatType.contains('요일')) {
        // "매주 목요일" 같은 패턴에서 요일 추출
        final weekdayMap = {
          '월요일': '월',
          '화요일': '화',
          '수요일': '수',
          '목요일': '목',
          '금요일': '금',
          '토요일': '토',
          '일요일': '일',
        };

        for (final entry in weekdayMap.entries) {
          if (repeatType.contains(entry.key)) {
            selectedWeekdays.add(entry.value);
            break;
          }
        }
      }
    }

    if (widget.routine['weekdayTimes'] != null) {
      final weekdayTimesMap =
          widget.routine['weekdayTimes'] as Map<String, dynamic>;
      for (var entry in weekdayTimesMap.entries) {
        final timeStr = entry.value as String;
        final parts = timeStr.split(':');
        if (parts.length == 2) {
          weekdayTimes[entry.key] = TimeOfDay(
            hour: int.parse(parts[0]),
            minute: int.parse(parts[1]),
          );
        }
      }
    } else {
      // 자연어로 생성된 루틴의 경우 time 필드에서 요일별 시간 설정
      final time = widget.routine['time'];
      if (time != null && selectedWeekdays.isNotEmpty) {
        final timeStr = time as String;
        final parts = timeStr.split(':');
        if (parts.length == 2) {
          final timeOfDay = TimeOfDay(
            hour: int.parse(parts[0]),
            minute: int.parse(parts[1]),
          );

          // 선택된 모든 요일에 동일한 시간 설정
          for (final weekday in selectedWeekdays) {
            weekdayTimes[weekday] = timeOfDay;
          }
        }
      }
    }

    // 디버깅: 초기화된 데이터 확인
    print('=== 루틴 수정 페이지 초기화 ===');
    print('루틴 이름: ${routineNameController.text}');
    print('시작일: $startDate');
    print('종료일: $endDate');
    print('반복 타입: $selectedRepeat');
    print('선택된 시간: $selectedTime');
    print('선택된 카테고리: $selectedCategory');
    print('선택된 요일: $selectedWeekdays');
    print('요일별 시간: $weekdayTimes');
    print('========================');
  }

  @override
  void dispose() {
    routineNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        isSubPage: true,
        centerTitle: '루틴 수정',
        showSearchButton: false,
        actions: [
          TextButton(
            onPressed: _updateRoutine,
            child: const Text(
              '완료',
              style: TextStyle(
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 0.0,
                horizontal: 8.0,
              ),
              child: Text(
                '루틴 이름',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFAEAEB2),
                  fontFamily: 'Pretendard',
                  height: 1.571,
                ),
              ),
            ),
            SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  child: TextField(
                    controller: routineNameController,
                    decoration: InputDecoration(
                      hintText: '루틴 이름을 입력하세요',
                      hintStyle: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 14,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 0,
                        vertical: 4,
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      fontFamily: 'Pretendard',
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 0.0,
                horizontal: 8.0,
              ),
              child: Text(
                '설정',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFAEAEB2),
                  fontFamily: 'Pretendard',
                  height: 1.571,
                ),
              ),
            ),
            SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _groupRow(
                      left: '시작 날짜',
                      right: startDate != null
                          ? '${startDate!.year}년 ${startDate!.month}월 ${startDate!.day}일'
                          : '없음',
                      onTap: () => _selectStartDate(context),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      height: 1,
                      color: Colors.white.withOpacity(0.20),
                    ),
                    _groupRow(
                      left: '종료 날짜',
                      right: endDate != null
                          ? '${endDate!.year}년 ${endDate!.month}월 ${endDate!.day}일'
                          : '없음',
                      onTap: () => _selectEndDate(context),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      height: 1,
                      color: Colors.white.withOpacity(0.20),
                    ),
                    _groupRow(
                      left: '반복',
                      right: selectedRepeat,
                      onTap: () => _selectRepeat(context),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      height: 1,
                      color: Colors.white.withOpacity(0.20),
                    ),
                    if (selectedRepeat == '매일') ...[
                      _groupRow(
                        left: '시간',
                        right: selectedTime != null
                            ? '${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}'
                            : '없음',
                        onTap: () {
                          final String presetTime = selectedTime != null
                              ? '${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}'
                              : '';
                          TimeSelectionDialog.show(
                            context: context,
                            todo: {'time': presetTime, 'isRoutine': false},
                            docId: 'routine-time-edit',
                            interactive: true,
                            onSelected: (picked) {
                              setState(() {
                                selectedTime = picked;
                              });
                            },
                          );
                        },
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        height: 1,
                        color: Colors.white.withOpacity(0.20),
                      ),
                    ] else ...[
                      _groupRow(
                        left: '요일',
                        right: selectedWeekdays.isEmpty
                            ? '없음'
                            : _getSortedWeekdays(),
                        onTap: () => _selectWeekdays(context),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        height: 1,
                        color: Colors.white.withOpacity(0.20),
                      ),
                    ],
                    _groupRow(
                      left: '카테고리',
                      right: selectedCategory ?? '없음',
                      onTap: () => _selectCategory(context),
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

  // registration 페이지와 동일한 그룹 행 스타일
  Widget _groupRow({
    required String left,
    required String right,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        child: Row(
          children: [
            Expanded(
              child: Text(
                left,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                  fontFamily: 'Pretendard',
                ),
              ),
            ),
            Text(
              right,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCalendarPicker({
    required BuildContext context,
    required DateTime initialDate,
    required ValueChanged<DateTime> onSelected,
  }) async {
    DateTime selectedDate = initialDate;
    DateTime focusedDate = initialDate;

    await showModalBottomSheet(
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
                        'DATE',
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
                // Title
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '날짜 선택',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w300,
                        color: Colors.grey[900],
                      ),
                    ),
                  ),
                ),
                // Calendar box
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Column(
                    children: [
                      // Month nav
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.grey[100]!),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              onTap: () {
                                setBottomSheetState(() {
                                  focusedDate = DateTime(
                                    focusedDate.year,
                                    focusedDate.month - 1,
                                  );
                                });
                              },
                              child: const Icon(Icons.chevron_left, size: 16),
                            ),
                            Text(
                              '${focusedDate.year}년 ${focusedDate.month}월',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w300,
                                letterSpacing: 1.2,
                                color: Colors.black,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                setBottomSheetState(() {
                                  focusedDate = DateTime(
                                    focusedDate.year,
                                    focusedDate.month + 1,
                                  );
                                });
                              },
                              child: const Icon(Icons.chevron_right, size: 16),
                            ),
                          ],
                        ),
                      ),
                      // Day names
                      Container(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.grey[100]!),
                          ),
                        ),
                        child: Row(
                          children: ['일', '월', '화', '수', '목', '금', '토'].map((
                            day,
                          ) {
                            Color textColor;
                            if (day == '일') {
                              textColor = Colors.red[400]!;
                            } else if (day == '토') {
                              textColor = Colors.blue[400]!;
                            } else {
                              textColor = Colors.grey[500]!;
                            }
                            return Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Text(
                                  day,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.2,
                                    color: textColor,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      // Calendar grid
                      _buildCalendarGrid(
                        focusedDate: focusedDate,
                        selectedDate: selectedDate,
                        onSelect: (date) => setBottomSheetState(() {
                          selectedDate = date;
                        }),
                      ),
                    ],
                  ),
                ),
                // Actions
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[200]!),
                              color: Colors.white,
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
                        child: GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                            onSelected(selectedDate);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: const BoxDecoration(
                              color: Colors.black,
                            ),
                            child: const Text(
                              '선택',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(height: 32, color: Colors.white),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCalendarGrid({
    required DateTime focusedDate,
    required DateTime selectedDate,
    required ValueChanged<DateTime> onSelect,
  }) {
    final firstDayOfMonth = DateTime(focusedDate.year, focusedDate.month, 1);
    final lastDayOfMonth = DateTime(focusedDate.year, focusedDate.month + 1, 0);
    final firstWeekday = firstDayOfMonth.weekday;
    final daysInMonth = lastDayOfMonth.day;
    final today = DateTime.now();

    List<Widget> calendarDays = [];

    for (int i = 0; i < firstWeekday; i++) {
      final day =
          DateTime(focusedDate.year, focusedDate.month - 1, 0).day -
          firstWeekday +
          i +
          1;
      calendarDays.add(
        _buildCalendarDay(day.toString(), isCurrentMonth: false),
      );
    }

    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(focusedDate.year, focusedDate.month, day);
      final isTodayDate =
          today.day == day &&
          today.month == focusedDate.month &&
          today.year == focusedDate.year;
      final isSelectedDate =
          selectedDate.day == day &&
          selectedDate.month == focusedDate.month &&
          selectedDate.year == focusedDate.year;

      calendarDays.add(
        _buildCalendarDay(
          day.toString(),
          isCurrentMonth: true,
          isToday: isTodayDate,
          isSelected: isSelectedDate,
          onTap: () => onSelect(date),
        ),
      );
    }

    int nextMonthDay = 1;
    while (calendarDays.length < 42) {
      calendarDays.add(
        _buildCalendarDay(nextMonthDay.toString(), isCurrentMonth: false),
      );
      nextMonthDay++;
    }

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 7,
      childAspectRatio: 1.2,
      children: calendarDays,
    );
  }

  Widget _buildCalendarDay(
    String day, {
    bool isCurrentMonth = true,
    bool isToday = false,
    bool isSelected = false,
    VoidCallback? onTap,
  }) {
    Color textColor;
    Color backgroundColor;
    FontWeight fontWeight;

    if (isSelected) {
      backgroundColor = Colors.black;
      textColor = Colors.white;
      fontWeight = FontWeight.w400;
    } else if (isToday) {
      backgroundColor = Colors.grey[100]!;
      textColor = Colors.black;
      fontWeight = FontWeight.w500;
    } else if (isCurrentMonth) {
      backgroundColor = Colors.transparent;
      textColor = Colors.black;
      fontWeight = FontWeight.w300;
    } else {
      backgroundColor = Colors.transparent;
      textColor = Colors.grey[300]!;
      fontWeight = FontWeight.w300;
    }

    return GestureDetector(
      onTap: isCurrentMonth ? onTap : null,
      child: Container(
        decoration: BoxDecoration(color: backgroundColor),
        child: Center(
          child: Text(
            day,
            style: TextStyle(
              fontSize: 12,
              fontWeight: fontWeight,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _selectStartDate(BuildContext context) async {
    final initial = startDate ?? DateTime.now();
    await _showCalendarPicker(
      context: context,
      initialDate: initial,
      onSelected: (date) {
        setState(() => startDate = date);
        if (endDate != null && endDate!.isBefore(date)) {
          setState(() => endDate = date);
        }
      },
    );
  }

  Future<void> _selectEndDate(BuildContext context) async {
    final initial = endDate ?? (startDate ?? DateTime.now());
    await _showCalendarPicker(
      context: context,
      initialDate: initial,
      onSelected: (date) {
        setState(() => endDate = date);
      },
    );
  }

  void _selectRepeat(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => StatefulBuilder(
        builder: (context, setBottomSheetState) {
          return Container(
            decoration: const BoxDecoration(color: Colors.white),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'REPEAT',
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 10,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Icon(
                            Icons.close,
                            color: Colors.grey[400],
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '반복 선택',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w300,
                          color: Colors.grey[900],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: repeatOptions.map((option) {
                        final bool isSelected = selectedRepeat == option;
                        return InkWell(
                          onTap: () {
                            setState(() => selectedRepeat = option);
                            Navigator.pop(context);
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 20,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.grey[50]
                                  : Colors.white,
                              border: Border.all(
                                color: isSelected
                                    ? Colors.black
                                    : Colors.grey[300]!,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  option,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(
                                    Icons.check,
                                    color: Colors.black,
                                    size: 20,
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _selectWeekdays(BuildContext context) {
    // 작업 중 변경 사항을 임시로 보관하여 취소 시 원복되도록 처리
    final Set<String> tempSelected = Set<String>.from(selectedWeekdays);
    final Map<String, TimeOfDay> tempTimes = Map<String, TimeOfDay>.from(
      weekdayTimes,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => StatefulBuilder(
        builder: (context, setBottomSheetState) {
          return Container(
            decoration: const BoxDecoration(color: Colors.white),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'WEEKDAY',
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 10,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Icon(
                            Icons.close,
                            color: Colors.grey[400],
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '요일 선택',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w300,
                          color: Colors.grey[900],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: weekdays.map((weekday) {
                        final bool isSelected = tempSelected.contains(weekday);
                        final TimeOfDay? time = tempTimes[weekday];
                        String timeLabel;
                        if (time == null) {
                          timeLabel = '시간 설정';
                        } else {
                          timeLabel =
                              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                        }

                        return InkWell(
                          onTap: () {
                            setBottomSheetState(() {
                              if (isSelected) {
                                tempSelected.remove(weekday);
                                tempTimes.remove(weekday);
                              } else {
                                tempSelected.add(weekday);
                              }
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 20,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.grey[50]
                                  : Colors.white,
                              border: Border.all(
                                color: isSelected
                                    ? Colors.black
                                    : Colors.grey[300]!,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    weekday,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                                if (isSelected) ...[
                                  GestureDetector(
                                    onTap: () {
                                      // Use shared TimeSelectionDialog to pick time
                                      TimeSelectionDialog.show(
                                        context: context,
                                        todo: {
                                          'time': tempTimes[weekday] != null
                                              ? '${tempTimes[weekday]!.hour.toString().padLeft(2, '0')}:${tempTimes[weekday]!.minute.toString().padLeft(2, '0')}'
                                              : '',
                                          'isRoutine': false,
                                        },
                                        docId: 'weekday-edit',
                                        interactive: true,
                                        onSelected: (picked) {
                                          setBottomSheetState(() {
                                            tempTimes[weekday] = picked;
                                          });
                                        },
                                      );
                                      // Re-open weekday sheet after closing time picker
                                      Future.delayed(
                                        const Duration(milliseconds: 100),
                                        () {
                                          setBottomSheetState(() {});
                                        },
                                      );
                                    },
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.access_time,
                                          color: Colors.grey[500],
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          timeLabel,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Icon(
                                    Icons.check,
                                    color: Colors.black,
                                    size: 20,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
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
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedWeekdays = tempSelected;
                                weekdayTimes = tempTimes;
                              });
                              Navigator.pop(context);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: const BoxDecoration(
                                color: Colors.black,
                              ),
                              child: const Text(
                                '확인',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _getSortedWeekdays() {
    List<String> sortedWeekdays = [];
    for (String weekday in weekdays) {
      if (selectedWeekdays.contains(weekday)) {
        sortedWeekdays.add(weekday);
      }
    }
    return sortedWeekdays.join(', ');
  }

  Future<void> _selectCategory(BuildContext context) async {
    if (uid == null) return;

    final categoriesSnapshot = await FirebaseFirestore.instance
        .collection('categories')
        .where('uid', isEqualTo: uid)
        .get();

    List<Map<String, dynamic>> categories = categoriesSnapshot.docs.map((doc) {
      final data = doc.data();
      final dynamic colorValue = data['color'];
      Color resolvedColor;
      if (colorValue is int) {
        resolvedColor = Color(colorValue);
      } else if (colorValue is String) {
        try {
          final v = colorValue.trim();
          if (v.startsWith('#')) {
            final hex = v.substring(1);
            final intVal = int.parse(hex, radix: 16);
            resolvedColor = Color(intVal).withOpacity(1);
          } else {
            resolvedColor = Color(int.parse(v));
          }
        } catch (_) {
          resolvedColor = const Color(0xFF9E9E9E);
        }
      } else {
        resolvedColor = const Color(0xFF9E9E9E);
      }
      return <String, dynamic>{
        'id': doc.id,
        'name': (data['name'] ?? '').toString(),
        'color': resolvedColor,
      };
    }).toList();

    // Always ensure '일반' category exists and appears first
    const Color generalColor = Color(4288585374);
    final bool hasGeneral = categories.any((c) => c['name'] == '일반');
    if (!hasGeneral) {
      categories.insert(0, <String, dynamic>{
        'id': null,
        'name': '일반',
        'color': generalColor,
      });
    } else {
      // Move 일반 to the top
      categories.sort((a, b) {
        if (a['name'] == '일반') return -1;
        if (b['name'] == '일반') return 1;
        return 0;
      });
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(color: Colors.white),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'CATEGORY',
                        style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(
                          Icons.close,
                          color: Colors.grey[400],
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '카테고리 선택',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w300,
                        color: Colors.grey[900],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: categories.map((category) {
                      final bool isSelected =
                          selectedCategory == category['name'];
                      final Color dotColor = category['color'] as Color;
                      return InkWell(
                        onTap: () {
                          setState(() {
                            selectedCategory = category['name'] as String;
                          });
                          Navigator.pop(context);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 20,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.grey[50] : Colors.white,
                            border: Border.all(
                              color: isSelected
                                  ? Colors.black
                                  : Colors.grey[300]!,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              _CategoryDot(color: dotColor),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  category['name'] as String,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              if (isSelected) _CategoryDot(color: dotColor),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _updateRoutine() async {
    if (uid == null) return;

    final routineName = routineNameController.text.trim();
    if (routineName.isEmpty) {
      CommonSnackBar.show(context, '루틴 이름을 입력해주세요');
      return;
    }

    if (startDate == null || endDate == null) {
      CommonSnackBar.show(context, '시작일과 종료일을 설정해주세요');
      return;
    }

    if (selectedRepeat != '매일' && selectedWeekdays.isEmpty) {
      CommonSnackBar.show(context, '요일을 선택해주세요');
      return;
    }

    try {
      // 카테고리가 null이면 '일반'으로 설정
      final categoryToSave = selectedCategory ?? '일반';

      // 루틴 데이터 업데이트 (자연어 생성 루틴과 기존 루틴 모두 지원)
      final routineData = {
        // 루틴 이름 (자연어 생성 루틴은 title, 기존은 name)
        'title': routineName,
        'name': routineName, // 기존 루틴과의 호환성을 위해 둘 다 저장
        'startDate': startDate!.toIso8601String(),
        'endDate': endDate!.toIso8601String(),
        // 반복 타입 (자연어 생성 루틴은 repeatType, 기존은 repeat)
        'repeatType': selectedRepeat,
        'repeat': selectedRepeat, // 기존 루틴과의 호환성을 위해 둘 다 저장
        'time': selectedTime != null
            ? '${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}'
            : null,
        // 카테고리 (자연어 생성 루틴은 categoryName, 기존은 category)
        'categoryName': categoryToSave,
        'category': categoryToSave, // 기존 루틴과의 호환성을 위해 둘 다 저장
        'weekdays': selectedRepeat != '매일' ? selectedWeekdays.toList() : null,
        'weekdayTimes': selectedRepeat != '매일'
            ? weekdayTimes.map(
                (key, value) => MapEntry(
                  key,
                  '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}',
                ),
              )
            : null,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // 디버깅: 업데이트할 데이터 확인
      print('=== 루틴 업데이트 데이터 ===');
      print('루틴 이름: $routineName');
      print('시작일: ${startDate!.toIso8601String()}');
      print('종료일: ${endDate!.toIso8601String()}');
      print('반복 타입: $selectedRepeat');
      print('선택된 시간: ${routineData['time']}');
      print('선택된 카테고리: $categoryToSave');
      print('선택된 요일: ${routineData['weekdays']}');
      print('========================');

      await FirebaseFirestore.instance
          .collection('routines')
          .doc(widget.routineId)
          .update(routineData);

      CommonSnackBar.show(context, '루틴이 수정되었습니다');

      Navigator.pop(context);
    } catch (e) {
      print('루틴 업데이트 중 오류 발생: $e');
      CommonSnackBar.show(context, '루틴 수정 중 오류가 발생했습니다');
    }
  }
}
