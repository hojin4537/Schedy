import 'package:flutter/material.dart';
import '../../viewmodels/todo/todo_calendar_section_viewmodel.dart';

// Figma variables
const Color _kTodayFillGray = Color(0xFFDBDDE1); // System_Gray
const double _kDayCellHeight = 52; // 날짜 셀 높이
const double _kDayCellRadius = 4; // 선택/오늘 배경 라운드

class TodoCalendarSection extends StatefulWidget {
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final Function(DateTime) onDaySelected;
  final Function(DateTime) onMonthChanged;

  const TodoCalendarSection({
    Key? key,
    required this.focusedDay,
    required this.selectedDay,
    required this.onDaySelected,
    required this.onMonthChanged,
  }) : super(key: key);

  @override
  State<TodoCalendarSection> createState() => _TodoCalendarSectionState();
}

class _TodoCalendarSectionState extends State<TodoCalendarSection> {
  late final TodoCalendarSectionViewModel _calendarVM;

  @override
  void initState() {
    super.initState();
    _calendarVM = TodoCalendarSectionViewModel();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        // 스와이프로 월 전환: 오른쪽→이전달, 왼쪽→다음달
        if (details.primaryVelocity != null) {
          if (details.primaryVelocity! > 0) {
            // 오른쪽 스와이프 → 이전달
            final currentYear = widget.focusedDay.year;
            final currentMonth = widget.focusedDay.month;

            int prevYear = currentYear;
            int prevMonth = currentMonth - 1;

            if (prevMonth < 1) {
              prevMonth = 12;
              prevYear = currentYear - 1;
            }

            final prevMonthDate = DateTime(prevYear, prevMonth, 1);
            widget.onMonthChanged(prevMonthDate);
          } else if (details.primaryVelocity! < 0) {
            // 왼쪽 스와이프 → 다음달
            final currentYear = widget.focusedDay.year;
            final currentMonth = widget.focusedDay.month;

            int nextYear = currentYear;
            int nextMonth = currentMonth + 1;

            if (nextMonth > 12) {
              nextMonth = 1;
              nextYear = currentYear + 1;
            }

            final nextMonthDate = DateTime(nextYear, nextMonth, 1);
            widget.onMonthChanged(nextMonthDate);
          }
        }
      },
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            // Day names
            Container(
              height: 24,
              child: Row(
                children: const [
                  _WeekdayLabel('월'),
                  _WeekdayLabel('화'),
                  _WeekdayLabel('수'),
                  _WeekdayLabel('목'),
                  _WeekdayLabel('금'),
                  _WeekdayLabel('토', isSat: true),
                  _WeekdayLabel('일', isSun: true),
                ],
              ),
            ),
            // Calendar grid
            _buildCalendarGrid(),
            // Calendar header
            _buildCalendarHeader(),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid() {
    return Container(child: Column(children: _buildCalendarRows()));
  }

  Widget _buildCalendarHeader() {
    final monthNames = [
      '1월',
      '2월',
      '3월',
      '4월',
      '5월',
      '6월',
      '7월',
      '8월',
      '9월',
      '10월',
      '11월',
      '12월',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Row(
        children: [
          // 왼쪽 정렬 날짜
          Text(
            '${widget.focusedDay.year}년 ${monthNames[widget.focusedDay.month - 1]}',
            style: const TextStyle(
              fontFamily: 'Pretendard',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          // 오른쪽 끝으로 화살표들 몰아서 배치
          const Spacer(),
          // 왼쪽 화살표
          GestureDetector(
            onTap: () {
              final currentYear = widget.focusedDay.year;
              final currentMonth = widget.focusedDay.month;

              int prevYear = currentYear;
              int prevMonth = currentMonth - 1;

              if (prevMonth < 1) {
                prevMonth = 12;
                prevYear = currentYear - 1;
              }

              final prevMonthDate = DateTime(prevYear, prevMonth, 1);
              widget.onMonthChanged(prevMonthDate);
            },
            child: Icon(Icons.chevron_left, size: 24, color: Colors.grey[600]),
          ),
          // 오른쪽 화살표
          GestureDetector(
            onTap: () {
              final currentYear = widget.focusedDay.year;
              final currentMonth = widget.focusedDay.month;

              int nextYear = currentYear;
              int nextMonth = currentMonth + 1;

              if (nextMonth > 12) {
                nextMonth = 1;
                nextYear = currentYear + 1;
              }

              final nextMonthDate = DateTime(nextYear, nextMonth, 1);
              widget.onMonthChanged(nextMonthDate);
            },
            child: Icon(Icons.chevron_right, size: 24, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCalendarRows() {
    final firstDayOfMonth = DateTime(
      widget.focusedDay.year,
      widget.focusedDay.month,
      1,
    );
    final lastDayOfMonth = DateTime(
      widget.focusedDay.year,
      widget.focusedDay.month + 1,
      0,
    );
    final firstWeekday = firstDayOfMonth.weekday;
    final daysInMonth = lastDayOfMonth.day;
    final today = DateTime.now();

    List<Widget> rows = [];

    // Previous month days
    final int mondayAlignedOffset = (firstWeekday + 6) % 7;
    List<Widget> currentWeek = [];

    for (int i = 0; i < mondayAlignedOffset; i++) {
      final day =
          DateTime(widget.focusedDay.year, widget.focusedDay.month, 0).day -
          mondayAlignedOffset +
          i +
          1;
      currentWeek.add(_buildCalendarDay(day.toString(), isCurrentMonth: false));
    }

    // Current month days
    for (int day = 1; day <= daysInMonth; day++) {
      final isToday =
          today.day == day &&
          today.month == widget.focusedDay.month &&
          today.year == widget.focusedDay.year;

      // 선택된 날짜 확인 (다른 달도 포함)
      bool isSelected = false;
      if (widget.selectedDay != null) {
        final isCurrentMonth = true; // 현재 달의 날짜들
        if (isCurrentMonth) {
          isSelected =
              widget.selectedDay!.day == day &&
              widget.selectedDay!.month == widget.focusedDay.month &&
              widget.selectedDay!.year == widget.focusedDay.year;
        } else {
          // 다른 달의 날짜인 경우
          final otherMonthDate = _getDateForOtherMonth(
            day.toString(),
            isCurrentMonth,
          );
          isSelected =
              widget.selectedDay!.day == otherMonthDate.day &&
              widget.selectedDay!.month == otherMonthDate.month &&
              widget.selectedDay!.year == otherMonthDate.year;
        }
      }

      currentWeek.add(
        _buildCalendarDay(
          day.toString(),
          isCurrentMonth: true,
          isToday: isToday,
          isSelected: isSelected,
        ),
      );

      if (currentWeek.length == 7) {
        rows.add(_buildWeekRow(currentWeek));
        rows.add(const SizedBox(height: 2)); // 셀 간 세로 간격
        currentWeek = [];

        // 최대 5줄로 제한 (SizedBox 제외하고 실제 week row만 카운트)
        if ((rows.length + 1) ~/ 2 >= 5) {
          break;
        }
      }
    }

    // Next month days (5줄 제한 내에서만)
    if ((rows.length + 1) ~/ 2 < 5) {
      int nextMonthDay = 1;
      while (currentWeek.length < 7 && (rows.length + 1) ~/ 2 < 5) {
        currentWeek.add(
          _buildCalendarDay(nextMonthDay.toString(), isCurrentMonth: false),
        );
        nextMonthDay++;
      }
      if (currentWeek.isNotEmpty) {
        rows.add(_buildWeekRow(currentWeek));
        rows.add(const SizedBox(height: 0)); // 마지막 줄에는 간격 없음
      }
    }

    return rows;
  }

  Widget _buildWeekRow(List<Widget> days) {
    return Row(children: days.map((day) => Expanded(child: day)).toList());
  }

  Widget _buildCalendarDay(
    String day, {
    bool isCurrentMonth = true,
    bool isToday = false,
    bool isSelected = false,
  }) {
    final bool isWeekend = _isWeekendLabelForDayCell(day);
    Color textColor = isCurrentMonth
        ? (isWeekend ? (weekendColorForDayCell(day)) : Colors.black)
        : Colors.grey[400]!;
    FontWeight fontWeight = isCurrentMonth ? FontWeight.w400 : FontWeight.w400;

    if (isSelected) {
      textColor = Colors.white;
      fontWeight = FontWeight.w600;
    } else if (isToday) {
      fontWeight = FontWeight.w600;
      textColor = Colors.white; // Dark gray fill → white text
    }

    return GestureDetector(
      onTap: () {
        final selectedDate = isCurrentMonth
            ? DateTime(
                widget.focusedDay.year,
                widget.focusedDay.month,
                int.parse(day),
              )
            : _getDateForOtherMonth(day, isCurrentMonth);
        widget.onDaySelected(selectedDate);
      },
      child: Builder(
        builder: (context) {
          final selectedDate = isCurrentMonth
              ? DateTime(
                  widget.focusedDay.year,
                  widget.focusedDay.month,
                  int.parse(day),
                )
              : _getDateForOtherMonth(day, isCurrentMonth);

          Widget buildCell(bool showCompletedLine, int remainingTodos) {
            return Container(
              height: _kDayCellHeight,
              alignment: Alignment.bottomCenter,
              color: Colors.transparent,
              child: _DayCell(
                day: day,
                isCurrentMonth: isCurrentMonth,
                isToday: isToday,
                isSelected: isSelected,
                textColor: textColor,
                fontWeight: fontWeight,
                showCompletedLine: showCompletedLine,
                remainingTodos: remainingTodos,
              ),
            );
          }

          // 모든 달의 날짜에 대해 할일 정보를 가져옴

          return StreamBuilder<Map<String, dynamic>>(
            stream: _calendarVM.getCategoryColorsAndCompletionStream(
              selectedDate,
            ),
            builder: (context, snapshot) {
              final allDone = snapshot.data?['_allCompleted'] == true;
              final remainingTodos = snapshot.data?['_remainingCount'] ?? 0;
              return buildCell(allDone, remainingTodos);
            },
          );
        },
      ),
    );
  }

  // 주말 색상 판단 보조: 토/일을 숫자만으로는 알 수 없으므로 행 생성 시점에서 알기 어렵다.
  // 간단하게 현재 focused month 기준 요일을 계산한다.
  bool _isWeekendLabelForDayCell(String day) {
    final date = DateTime(
      widget.focusedDay.year,
      widget.focusedDay.month,
      int.tryParse(day) ?? 1,
    );
    final weekday = date.weekday; // 1=Mon ... 7=Sun
    return weekday == DateTime.saturday || weekday == DateTime.sunday;
  }

  Color weekendColorForDayCell(String day) {
    final date = DateTime(
      widget.focusedDay.year,
      widget.focusedDay.month,
      int.tryParse(day) ?? 1,
    );
    if (date.weekday == DateTime.sunday) return const Color(0xFFE5484D);
    if (date.weekday == DateTime.saturday) return const Color(0xFF3A7DFF);
    return Colors.black;
  }

  DateTime _getDateForOtherMonth(String day, bool isCurrentMonth) {
    final dayInt = int.parse(day);

    if (isCurrentMonth) {
      // 현재 달의 날짜
      return DateTime(widget.focusedDay.year, widget.focusedDay.month, dayInt);
    } else {
      // 다른 달의 날짜 계산
      // 이전 달 날짜인지 확인 (보통 1보다 큰 숫자들은 다음 달)
      if (dayInt > 15) {
        // 이전 달
        int prevYear = widget.focusedDay.year;
        int prevMonth = widget.focusedDay.month - 1;
        if (prevMonth < 1) {
          prevMonth = 12;
          prevYear = widget.focusedDay.year - 1;
        }
        return DateTime(prevYear, prevMonth, dayInt);
      } else {
        // 다음 달
        int nextYear = widget.focusedDay.year;
        int nextMonth = widget.focusedDay.month + 1;
        if (nextMonth > 12) {
          nextMonth = 1;
          nextYear = widget.focusedDay.year + 1;
        }
        return DateTime(nextYear, nextMonth, dayInt);
      }
    }
  }
}

class _WeekdayLabel extends StatelessWidget {
  final String label;
  final bool isSun;
  final bool isSat;
  const _WeekdayLabel(this.label, {this.isSun = false, this.isSat = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: isSun
                ? const Color(0xFFE5484D)
                : (isSat ? const Color(0xFF3A7DFF) : Colors.black),
            fontFamily: 'Pretendard',
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final String day;
  final bool isCurrentMonth;
  final bool isToday;
  final bool isSelected;
  final Color textColor;
  final FontWeight fontWeight;
  final bool showCompletedLine;
  final int remainingTodos;

  const _DayCell({
    Key? key,
    required this.day,
    required this.isCurrentMonth,
    required this.isToday,
    required this.isSelected,
    required this.textColor,
    required this.fontWeight,
    required this.showCompletedLine,
    this.remainingTodos = 0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool showSolid = isSelected || isToday;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: double.infinity,
            height: _kDayCellHeight,
            alignment: Alignment.bottomCenter,
            decoration: const BoxDecoration(color: Colors.transparent),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                width: 20,
                height: 20,
                decoration: showSolid
                    ? BoxDecoration(
                        color: isSelected ? Colors.black : _kTodayFillGray,
                        shape: BoxShape.circle,
                      )
                    : const BoxDecoration(color: Colors.transparent),
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: (isToday || isSelected)
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: isToday
                          ? Colors.white
                          : (isSelected ? Colors.white : textColor),
                      fontFamily: 'Pretendard',
                    ),
                  ),
                ),
              ),
            ),
          ),
          // 중앙에 남은 할일 개수 표시 (모두 완료가 아닌 경우에만)
          if (!showCompletedLine)
            Positioned(
              top: 2,
              child: Container(
                width: 23,
                height: 23,
                decoration: BoxDecoration(
                  color: Color(0xFFD2D8DB),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: remainingTodos > 0
                      ? Text(
                          remainingTodos.toString(),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            fontFamily: 'Pretendard',
                          ),
                        )
                      : null,
                ),
              ),
            ),
          if (showCompletedLine)
            Positioned(
              top: 2,
              child: Container(
                width: 23,
                height: 23,
                decoration: BoxDecoration(
                  color: Colors.black,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(Icons.check, size: 16, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
