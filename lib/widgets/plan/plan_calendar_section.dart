import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PlanCalendarSection extends StatefulWidget {
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final Function(DateTime) onDaySelected;
  final Function(DateTime) onMonthChanged;

  const PlanCalendarSection({
    Key? key,
    required this.focusedDay,
    required this.selectedDay,
    required this.onDaySelected,
    required this.onMonthChanged,
  }) : super(key: key);

  @override
  State<PlanCalendarSection> createState() => _PlanCalendarSectionState();
}

class _PlanCalendarSectionState extends State<PlanCalendarSection> {
  int _computeEventSpanDays(Map<String, dynamic> event) {
    // 반복 일정(dates 리스트)은 단일 일 이벤트로 취급
    if (event['dates'] != null) {
      return 1;
    }

    final String? startStr = event['start'];
    final String? endStr = event['end'];
    final DateTime? start = startStr != null
        ? DateTime.tryParse(startStr)
        : null;
    final DateTime? end = endStr != null ? DateTime.tryParse(endStr) : null;

    if (start == null || end == null) {
      return 1;
    }

    final DateTime startOnly = DateTime(start.year, start.month, start.day);
    final DateTime endOnly = DateTime(end.year, end.month, end.day);
    return endOnly.difference(startOnly).inDays + 1;
  }

  DateTime _extractCreatedAt(Map<String, dynamic> event) {
    final dynamic value = event['createdAt'];
    if (value == null) {
      return DateTime.fromMillisecondsSinceEpoch(0);
    }
    // Firestore Timestamp
    try {
      // Avoid importing Timestamp type explicitly; use duck-typing
      if (value.toString().contains('Timestamp')) {
        // value.toDate() may exist on Timestamp
        final dynamic date = value.toDate();
        if (date is DateTime) {
          return date;
        }
      }
    } catch (_) {}

    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Header with navigation
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () {
                    final newFocusedDay = DateTime(
                      widget.focusedDay.year,
                      widget.focusedDay.month - 1,
                    );
                    widget.onMonthChanged(newFocusedDay);
                  },
                  child: Container(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.chevron_left,
                      size: 16,
                      color: Colors.black,
                    ),
                  ),
                ),
                Text(
                  '${widget.focusedDay.year}년 ${widget.focusedDay.month}월',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 1.2,
                    color: Colors.black,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    final newFocusedDay = DateTime(
                      widget.focusedDay.year,
                      widget.focusedDay.month + 1,
                    );
                    widget.onMonthChanged(newFocusedDay);
                  },
                  child: Container(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Day names
          Container(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
            ),
            child: Row(
              children: [
                _buildDayName('일', isWeekend: true),
                _buildDayName('월'),
                _buildDayName('화'),
                _buildDayName('수'),
                _buildDayName('목'),
                _buildDayName('금'),
                _buildDayName('토', isWeekend: true),
              ],
            ),
          ),
          // Calendar grid
          _buildCalendarGrid(),
          // 하단 라인
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey[100]!)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayName(String day, {bool isWeekend = false}) {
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
        padding: EdgeInsets.symmetric(vertical: 8),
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
  }

  Widget _buildCalendarGrid() {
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

    List<Widget> calendarDays = [];

    // Previous month's trailing days
    for (int i = 0; i < firstWeekday; i++) {
      final day =
          DateTime(widget.focusedDay.year, widget.focusedDay.month - 1, 0).day -
          firstWeekday +
          i +
          1;
      calendarDays.add(
        _buildCalendarDay(
          day.toString(),
          isCurrentMonth: false,
          isToday: false,
          isSelected: false,
        ),
      );
    }

    // Current month days
    for (int day = 1; day <= daysInMonth; day++) {
      final isTodayDate =
          today.day == day &&
          today.month == widget.focusedDay.month &&
          today.year == widget.focusedDay.year;
      final isSelectedDate =
          widget.selectedDay?.day == day &&
          widget.selectedDay?.month == widget.focusedDay.month &&
          widget.selectedDay?.year == widget.focusedDay.year;

      calendarDays.add(
        _buildCalendarDay(
          day.toString(),
          isCurrentMonth: true,
          isToday: isTodayDate,
          isSelected: isSelectedDate,
        ),
      );
    }

    // Next month days
    int nextMonthDay = 1;
    while (calendarDays.length < 42) {
      calendarDays.add(
        _buildCalendarDay(
          nextMonthDay.toString(),
          isCurrentMonth: false,
          isToday: false,
          isSelected: false,
        ),
      );
      nextMonthDay++;
    }

    return GridView.count(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisCount: 7,
      childAspectRatio: 0.7,
      children: calendarDays,
    );
  }

  Widget _buildCalendarDay(
    String day, {
    bool isCurrentMonth = true,
    bool isToday = false,
    bool isSelected = false,
  }) {
    Color textColor;
    Color backgroundColor;
    FontWeight fontWeight;

    if (isSelected) {
      backgroundColor = Colors.grey[400]!;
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
      onTap: () {
        if (isCurrentMonth) {
          final selectedDate = DateTime(
            widget.focusedDay.year,
            widget.focusedDay.month,
            int.parse(day),
          );
          widget.onDaySelected(selectedDate);
        }
      },
      child: Container(
        decoration: BoxDecoration(color: backgroundColor),
        child: Column(
          children: [
            // 날짜를 상단에 고정
            Container(
              height: 20,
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
            // Event indicators
            if (isCurrentMonth) _buildEventIndicators(int.parse(day)),
          ],
        ),
      ),
    );
  }

  Widget _buildEventIndicators(int day) {
    final targetDate = DateTime(
      widget.focusedDay.year,
      widget.focusedDay.month,
      day,
    );
    // formatted string not used

    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('plans')
          .where('uid', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final plans = snapshot.data!.docs;
          final dayEvents = <Map<String, dynamic>>[];

          for (var doc in plans) {
            final Map<String, dynamic> plan = doc.data();

            // 반복 일정인 경우 dates 리스트 확인
            if (plan['dates'] != null) {
              final dates = (plan['dates'] as List)
                  .map((dateStr) => DateTime.tryParse(dateStr))
                  .where((date) => date != null)
                  .map((date) => DateTime(date!.year, date.month, date.day))
                  .toList();

              final dayOnly = DateTime(
                targetDate.year,
                targetDate.month,
                targetDate.day,
              );
              if (dates.any(
                (date) =>
                    date.year == dayOnly.year &&
                    date.month == dayOnly.month &&
                    date.day == dayOnly.day,
              )) {
                dayEvents.add(plan);
              }
            } else {
              // 단일 일정인 경우 기존 로직 사용
              final start = plan['start'] != null
                  ? DateTime.tryParse(plan['start'])
                  : null;
              final end = plan['end'] != null
                  ? DateTime.tryParse(plan['end'])
                  : null;

              if (start != null && end != null) {
                final dayOnly = DateTime(
                  targetDate.year,
                  targetDate.month,
                  targetDate.day,
                );
                final startOnly = DateTime(start.year, start.month, start.day);
                final endOnly = DateTime(end.year, end.month, end.day);

                if (!dayOnly.isBefore(startOnly) && !dayOnly.isAfter(endOnly)) {
                  dayEvents.add(plan);
                }
              }
            }
          }

          if (dayEvents.isNotEmpty) {
            // 긴 일정이 상단, 같은 길이면 오래된 일정 우선(새 일정은 하단)
            dayEvents.sort((a, b) {
              final int lenA = _computeEventSpanDays(a);
              final int lenB = _computeEventSpanDays(b);
              if (lenA != lenB) {
                return lenB.compareTo(lenA); // Longer first
              }
              final DateTime createdA = _extractCreatedAt(a);
              final DateTime createdB = _extractCreatedAt(b);
              return createdA.compareTo(createdB); // Older first
            });
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                ...dayEvents
                    .take(3)
                    .map(
                      (event) => Container(
                        margin: EdgeInsets.symmetric(
                          horizontal: 1,
                          vertical: 1,
                        ),
                        width: double.infinity,
                        height: 12,
                        child: Row(
                          children: [
                            // 왼쪽 진한색 세로 바
                            Container(
                              width: 3,
                              height: 12,
                              decoration: BoxDecoration(
                                color: event['color'] != null
                                    ? Color((event['color']).toInt())
                                    : Colors.amber,
                              ),
                            ),
                            // 옅은색 배경
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: event['color'] != null
                                      ? Color(
                                          (event['color']).toInt(),
                                        ).withOpacity(0.3)
                                      : Colors.amber.withOpacity(0.3),
                                ),
                                child: Padding(
                                  padding: EdgeInsets.only(left: 2),
                                  child: Text(
                                    event['title'] ?? '',
                                    style: TextStyle(
                                      fontSize: 8,
                                      color: Colors.black87,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.left,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                if (dayEvents.length > 3)
                  Text(
                    '+${dayEvents.length - 3}',
                    style: TextStyle(
                      fontSize: 8,
                      color:
                          widget.selectedDay?.day == day &&
                              widget.selectedDay?.month ==
                                  widget.focusedDay.month &&
                              widget.selectedDay?.year == widget.focusedDay.year
                          ? Colors.white
                          : Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            );
          }
        }
        return SizedBox.shrink();
      },
    );
  }
}
