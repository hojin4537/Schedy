import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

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

  // 이벤트 색상을 결정하는 헬퍼 메서드
  Color _getEventColor(Map<String, dynamic> event) {
    // categoryColor가 있으면 우선 사용
    if (event['categoryColor'] != null) {
      final color = Color((event['categoryColor'] as int));

      // 기본 카테고리("일반")인 경우 회색으로 변경
      if (event['categoryName'] == '일반') {
        return Colors.grey[400]!;
      }

      return color;
    }
    // color가 있으면 사용
    if (event['color'] != null) {
      final color = Color((event['color'] as int));

      // 기본 카테고리인 경우 회색으로 변경
      if (event['categoryName'] == '일반') {
        return Colors.grey[400]!;
      }

      // 카테고리 정보가 없는 기존 일정들은 기본 카테고리로 간주
      if (event['categoryName'] == null && event['categoryColor'] == null) {
        return Colors.grey[400]!;
      }

      return color;
    }
    // 기본 색상 (기본 카테고리용)
    return Colors.grey[400]!;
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
    final weeks = _generateCalendarWeeks();
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('plans')
          .where('uid', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .orderBy('start')
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final events = docs
            .map((doc) => doc.data() as Map<String, dynamic>)
            .toList();
        return Column(
          children: weeks.map((week) => _buildWeekRow(week, events)).toList(),
        );
      },
    );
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

  List<List<_CalendarDayCell>> _generateCalendarWeeks() {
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

    final List<List<_CalendarDayCell>> weeks = [];

    // Previous month days
    final int mondayAlignedOffset = (firstWeekday + 6) % 7;
    List<_CalendarDayCell> currentWeek = [];
    final DateTime prevMonthLastDay = DateTime(
      widget.focusedDay.year,
      widget.focusedDay.month,
      0,
    );

    for (int i = 0; i < mondayAlignedOffset; i++) {
      final int day = prevMonthLastDay.day - mondayAlignedOffset + i + 1;
      final date = DateTime(prevMonthLastDay.year, prevMonthLastDay.month, day);
      currentWeek.add(_buildCalendarDayCell(date, isCurrentMonth: false));
    }

    // Current month days
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(
        widget.focusedDay.year,
        widget.focusedDay.month,
        day,
      );
      final bool isToday =
          today.day == day &&
          today.month == widget.focusedDay.month &&
          today.year == widget.focusedDay.year;
      final bool isSelected =
          widget.selectedDay?.day == day &&
          widget.selectedDay?.month == widget.focusedDay.month &&
          widget.selectedDay?.year == widget.focusedDay.year;

      currentWeek.add(
        _buildCalendarDayCell(
          date,
          isCurrentMonth: true,
          isToday: isToday,
          isSelected: isSelected,
        ),
      );

      if (currentWeek.length == 7) {
        weeks.add(currentWeek);
        currentWeek = [];

        if (weeks.length >= 5) {
          break;
        }
      }
    }

    // Next month days (5줄 제한 내에서만)
    if (weeks.length < 5) {
      int nextMonthDay = 1;
      final DateTime nextMonth = DateTime(
        widget.focusedDay.year,
        widget.focusedDay.month + 1,
        1,
      );
      while (currentWeek.length < 7) {
        final date = DateTime(nextMonth.year, nextMonth.month, nextMonthDay++);
        currentWeek.add(_buildCalendarDayCell(date, isCurrentMonth: false));
      }
      if (currentWeek.isNotEmpty) {
        weeks.add(currentWeek);
      }
      currentWeek = [];

      while (weeks.length < 5) {
        final List<_CalendarDayCell> additionalWeek = [];
        for (int i = 0; i < 7; i++) {
          final date = DateTime(
            nextMonth.year,
            nextMonth.month,
            nextMonthDay++,
          );
          additionalWeek.add(
            _buildCalendarDayCell(date, isCurrentMonth: false),
          );
        }
        weeks.add(additionalWeek);
      }
    }

    return weeks;
  }

  _CalendarDayCell _buildCalendarDayCell(
    DateTime date, {
    required bool isCurrentMonth,
    bool isToday = false,
    bool isSelected = false,
  }) {
    Color textColor;
    FontWeight fontWeight;

    if (isSelected) {
      textColor = Colors.white;
      fontWeight = FontWeight.w400;
    } else if (isToday) {
      textColor = Colors.white;
      fontWeight = FontWeight.w500;
    } else if (isCurrentMonth) {
      if (date.weekday == DateTime.sunday) {
        textColor = const Color(0xFFE5484D);
      } else if (date.weekday == DateTime.saturday) {
        textColor = const Color(0xFF3A7DFF);
      } else {
        textColor = Colors.black;
      }
      fontWeight = FontWeight.w400;
    } else {
      textColor = Colors.grey[300]!;
      fontWeight = FontWeight.w400;
    }

    final Widget child = GestureDetector(
      onTap: () {
        if (isCurrentMonth) {
          widget.onDaySelected(date);
        }
      },
      child: Container(
        width: double.infinity,
        height: 74,
        color: Colors.transparent,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              bottom: 2,
              left: 0,
              right: 0,
              child: Container(
                width: 20,
                height: 20,
                decoration: (isSelected || isToday)
                    ? BoxDecoration(
                        color: isSelected
                            ? Colors.black
                            : const Color(0xffc4c4c4),
                        shape: BoxShape.circle,
                      )
                    : const BoxDecoration(color: Colors.transparent),
                child: Center(
                  child: Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: fontWeight,
                      color: textColor,
                      fontFamily: 'Pretendard',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return _CalendarDayCell(
      date: date,
      isCurrentMonth: isCurrentMonth,
      child: child,
    );
  }

  Widget _buildWeekRow(
    List<_CalendarDayCell> days,
    List<Map<String, dynamic>> events,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double rowWidth = constraints.maxWidth;
        final double cellWidth = rowWidth / days.length;
        final segments = _generateWeekSegments(days, events);
        final overlay = _buildWeekOverlay(segments, cellWidth);

        return SizedBox(
          height: 74,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                children: days
                    .map(
                      (day) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1),
                          child: day.child,
                        ),
                      ),
                    )
                    .toList(),
              ),
              overlay,
            ],
          ),
        );
      },
    );
  }

  Widget _buildWeekOverlay(List<_WeekEventSegment> segments, double cellWidth) {
    if (segments.isEmpty) {
      return const SizedBox.shrink();
    }

    const double chipHeight = 12;
    const double rowSpacing = 14;
    const double horizontalPadding = 1;
    const int daysPerWeek = 7;
    final double cellContentWidth = cellWidth - horizontalPadding * 2;

    final children = <Widget>[];
    int maxRow = 0;

    for (final segment in segments) {
      final int span = segment.endIndex - segment.startIndex + 1;
      double left =
          segment.startIndex * cellWidth +
          (segment.extendsLeft ? 0 : horizontalPadding);
      double width =
          cellContentWidth * span + horizontalPadding * 2 * (span - 1);

      if (segment.extendsLeft) {
        left = max(0, segment.startIndex * cellWidth);
        width += horizontalPadding;
      }

      if (segment.extendsRight && segment.endIndex < 6) {
        width += horizontalPadding;
      }

      if (segment.extendsRight && segment.endIndex == 6) {
        width += horizontalPadding;
      }

      final double maxWidth = cellWidth * daysPerWeek;
      width = min(width, maxWidth - left);
      if (width < 0) {
        width = 0;
      }

      final double top = 1 + segment.row * rowSpacing;
      children.add(
        Positioned(
          left: left,
          top: top,
          width: width,
          height: chipHeight,
          child: Container(
            decoration: BoxDecoration(
              color: _getEventColor(segment.event).withOpacity(0.3),
              borderRadius: BorderRadius.horizontal(
                left: Radius.circular(segment.extendsLeft ? 0 : 6),
                right: Radius.circular(segment.extendsRight ? 0 : 6),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.centerLeft,
            child: segment.showLabel
                ? Text(
                    segment.event['title'] ?? '',
                    style: const TextStyle(
                      fontSize: 8,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  )
                : null,
          ),
        ),
      );
      maxRow = max(maxRow, segment.row);
    }

    final double requiredHeight = (maxRow + 1) * rowSpacing + 16;

    return Positioned.fill(
      child: IgnorePointer(
        child: SizedBox(
          height: requiredHeight,
          child: Stack(clipBehavior: Clip.none, children: children),
        ),
      ),
    );
  }

  List<_WeekEventSegment> _generateWeekSegments(
    List<_CalendarDayCell> days,
    List<Map<String, dynamic>> events,
  ) {
    final List<_WeekEventCandidate> candidates = [];

    for (final event in events) {
      final List<int> indices = [];
      for (int i = 0; i < days.length; i++) {
        if (!days[i].isCurrentMonth) {
          continue;
        }
        if (_eventOccursOnDay(event, days[i].date)) {
          indices.add(i);
        }
      }

      if (indices.isEmpty) {
        continue;
      }

      int cursor = 0;
      while (cursor < indices.length) {
        int endCursor = cursor;
        while (endCursor + 1 < indices.length &&
            indices[endCursor + 1] == indices[endCursor] + 1) {
          endCursor++;
        }

        final int startIndex = indices[cursor];
        final int endIndex = indices[endCursor];
        final DateTime startDate = days[startIndex].date;
        final DateTime endDate = days[endIndex].date;
        final DateTime previousDate = startDate.subtract(
          const Duration(days: 1),
        );
        final DateTime nextDate = endDate.add(const Duration(days: 1));

        final bool extendsLeft = _eventOccursOnDay(event, previousDate);
        final bool extendsRight = _eventOccursOnDay(event, nextDate);

        final bool previousVisible = days.any(
          (day) =>
              day.isCurrentMonth &&
              day.date.year == previousDate.year &&
              day.date.month == previousDate.month &&
              day.date.day == previousDate.day,
        );

        final bool isEventStart = _isEventStartDay(event, startDate);
        final bool isNewWeekStart = startDate.weekday == DateTime.monday;
        final bool showLabel =
            isEventStart || !previousVisible || isNewWeekStart;

        candidates.add(
          _WeekEventCandidate(
            event: event,
            startIndex: startIndex,
            endIndex: endIndex,
            startDate: startDate,
            extendsLeft: extendsLeft,
            extendsRight: extendsRight,
            showLabel: showLabel,
            absoluteStart: _eventStartDateTime(event),
          ),
        );

        cursor = endCursor + 1;
      }
    }

    candidates.sort((a, b) {
      if (a.isMultiSegment != b.isMultiSegment) {
        return a.isMultiSegment ? -1 : 1;
      }
      if (a.isMultiSegment && b.isMultiSegment) {
        final int spanDiff = b.span.compareTo(a.span);
        if (spanDiff != 0) {
          return spanDiff;
        }
      }
      final DateTime aStart = a.absoluteStart ?? a.startDate;
      final DateTime bStart = b.absoluteStart ?? b.startDate;
      final int timeCompare = aStart.compareTo(bStart);
      if (timeCompare != 0) {
        return timeCompare;
      }
      return _extractCreatedAt(a.event).compareTo(_extractCreatedAt(b.event));
    });

    final List<List<bool>> occupancy = List.generate(
      3,
      (_) => List<bool>.filled(days.length, false),
    );
    final List<_WeekEventSegment> segments = [];

    for (final candidate in candidates) {
      final int? rowIndex = _findAvailableRow(
        occupancy,
        candidate.startIndex,
        candidate.endIndex,
      );

      if (rowIndex == null) {
        continue;
      }

      _markRangeOccupied(
        occupancy[rowIndex],
        candidate.startIndex,
        candidate.endIndex,
      );

      segments.add(
        _WeekEventSegment(
          event: candidate.event,
          row: rowIndex,
          startIndex: candidate.startIndex,
          endIndex: candidate.endIndex,
          extendsLeft: candidate.extendsLeft,
          extendsRight: candidate.extendsRight,
          showLabel: candidate.showLabel,
        ),
      );
    }

    return segments;
  }

  int? _findAvailableRow(List<List<bool>> occupancy, int start, int end) {
    for (int row = 0; row < occupancy.length; row++) {
      bool available = true;
      for (int col = start; col <= end; col++) {
        if (occupancy[row][col]) {
          available = false;
          break;
        }
      }
      if (available) {
        return row;
      }
    }
    return null;
  }

  void _markRangeOccupied(List<bool> rowOccupancy, int start, int end) {
    for (int col = start; col <= end; col++) {
      rowOccupancy[col] = true;
    }
  }

  DateTime? _extractEventDate(dynamic value) {
    if (value == null) {
      return null;
    }
    try {
      if (value.toString().contains('Timestamp')) {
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
      return DateTime.tryParse(value);
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }

  DateTime? _eventStartDate(Map<String, dynamic> event) {
    final dynamic value = event['start'];
    final DateTime? dateTime = _extractEventDate(value);
    if (dateTime == null) {
      return null;
    }
    return DateTime(dateTime.year, dateTime.month, dateTime.day);
  }

  DateTime? _eventEndDate(Map<String, dynamic> event) {
    final dynamic value = event['end'];
    final DateTime? dateTime = _extractEventDate(value);
    if (dateTime == null) {
      return null;
    }
    return DateTime(dateTime.year, dateTime.month, dateTime.day);
  }

  bool _eventOccursOnDay(Map<String, dynamic> event, DateTime day) {
    final DateTime dayOnly = DateTime(day.year, day.month, day.day);

    if (event['dates'] != null) {
      return (event['dates'] as List)
          .map((dateStr) => DateTime.tryParse(dateStr))
          .where((parsed) => parsed != null)
          .map((parsed) => DateTime(parsed!.year, parsed.month, parsed.day))
          .contains(dayOnly);
    }

    final DateTime? start = _eventStartDate(event);
    final DateTime? end = _eventEndDate(event);
    if (start == null || end == null) {
      return false;
    }
    return !dayOnly.isBefore(start) && !dayOnly.isAfter(end);
  }

  bool _isEventStartDay(Map<String, dynamic> event, DateTime day) {
    if (event['dates'] != null) {
      final parsedDates = (event['dates'] as List)
          .map((dateStr) => DateTime.tryParse(dateStr))
          .where((parsed) => parsed != null)
          .map((parsed) => DateTime(parsed!.year, parsed.month, parsed.day))
          .toList();
      if (parsedDates.isEmpty) {
        return true;
      }
      parsedDates.sort();
      return parsedDates.first == DateTime(day.year, day.month, day.day);
    }

    final DateTime? start = _eventStartDate(event);
    if (start == null) {
      return true;
    }
    return DateTime(day.year, day.month, day.day) == start;
  }

  DateTime? _eventStartDateTime(Map<String, dynamic> event) {
    final dynamic rawStart = event['start'];

    try {
      if (rawStart != null && rawStart.toString().contains('Timestamp')) {
        final dynamic date = rawStart.toDate();
        if (date is DateTime) {
          return date;
        }
      }
    } catch (_) {}

    if (rawStart is String) {
      return DateTime.tryParse(rawStart);
    }
    if (rawStart is DateTime) {
      return rawStart;
    }
    if (rawStart is int) {
      return DateTime.fromMillisecondsSinceEpoch(rawStart);
    }

    if (event['dates'] != null) {
      final parsedDates = (event['dates'] as List)
          .map((dateStr) => DateTime.tryParse(dateStr))
          .where((parsed) => parsed != null)
          .map((parsed) => parsed!)
          .toList();
      if (parsedDates.isNotEmpty) {
        parsedDates.sort();
        return parsedDates.first;
      }
    }

    return null;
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

class _CalendarDayCell {
  final DateTime date;
  final bool isCurrentMonth;
  final Widget child;

  _CalendarDayCell({
    required this.date,
    required this.isCurrentMonth,
    required this.child,
  });
}

class _WeekEventSegment {
  final Map<String, dynamic> event;
  final int row;
  final int startIndex;
  final int endIndex;
  final bool extendsLeft;
  final bool extendsRight;
  final bool showLabel;

  _WeekEventSegment({
    required this.event,
    required this.row,
    required this.startIndex,
    required this.endIndex,
    required this.extendsLeft,
    required this.extendsRight,
    required this.showLabel,
  });
}

class _WeekEventCandidate {
  final Map<String, dynamic> event;
  final int startIndex;
  final int endIndex;
  final DateTime startDate;
  final bool extendsLeft;
  final bool extendsRight;
  final bool showLabel;
  final DateTime? absoluteStart;

  _WeekEventCandidate({
    required this.event,
    required this.startIndex,
    required this.endIndex,
    required this.startDate,
    required this.extendsLeft,
    required this.extendsRight,
    required this.showLabel,
    required this.absoluteStart,
  });

  int get span => endIndex - startIndex + 1;

  bool get isMultiSegment => span > 1 || extendsLeft || extendsRight;
}
