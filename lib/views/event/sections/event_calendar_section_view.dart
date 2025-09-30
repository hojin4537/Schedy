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

  // Weekend color helpers (matching TodoCalendarSection)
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
      final isSelected =
          widget.selectedDay?.day == day &&
          widget.selectedDay?.month == widget.focusedDay.month &&
          widget.selectedDay?.year == widget.focusedDay.year;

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
        currentWeek = [];

        // 최대 5줄로 제한
        if (rows.length >= 5) {
          break;
        }
      }
    }

    // Next month days (5줄 제한 내에서만)
    if (rows.length < 5) {
      int nextMonthDay = 1;
      while (currentWeek.length < 7 && rows.length < 5) {
        currentWeek.add(
          _buildCalendarDay(nextMonthDay.toString(), isCurrentMonth: false),
        );
        nextMonthDay++;
      }
      if (currentWeek.isNotEmpty) {
        rows.add(_buildWeekRow(currentWeek));
      }
    }

    return rows;
  }

  Widget _buildWeekRow(List<Widget> days) {
    return Row(
      children: days
          .map(
            (day) => Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 1),
                child: day,
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildCalendarDay(
    String day, {
    bool isCurrentMonth = true,
    bool isToday = false,
    bool isSelected = false,
  }) {
    Color textColor;
    FontWeight fontWeight;

    if (isSelected) {
      textColor = Colors.white;
      fontWeight = FontWeight.w400;
    } else if (isToday) {
      textColor = Colors.white; // 회색 배경 위 가독성 유지
      fontWeight = FontWeight.w500;
    } else if (isCurrentMonth) {
      // 주말 색상 반영
      final bool isWeekend = _isWeekendLabelForDayCell(day);
      textColor = isWeekend ? weekendColorForDayCell(day) : Colors.black;
      fontWeight = FontWeight.w400;
    } else {
      textColor = Colors.grey[300]!;
      fontWeight = FontWeight.w400;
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
        width: double.infinity,
        height: 74, // 요청 사양: 날짜 셀 높이 70
        color: Colors.transparent,
        child: Stack(
          children: [
            // 날짜 표시 (투두 캘린더와 동일한 스타일)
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
                    day,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: isToday
                          ? Colors.white
                          : (isSelected ? Colors.white : textColor),
                      fontFamily: 'Pretendard',
                    ),
                  ),
                ),
              ),
            ),
            // Event indicators를 상단에 배치 (항상 최상단 레이어)
            if (isCurrentMonth)
              Positioned(
                top: 1,
                left: 0,
                right: 0,
                child: _buildEventIndicators(
                  int.parse(day),
                  forceWhiteText: false,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventIndicators(int day, {bool forceWhiteText = false}) {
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
                        margin: EdgeInsets.symmetric(vertical: 1),
                        width: double.infinity,
                        height: 12,
                        child: Container(
                          decoration: BoxDecoration(
                            color: _getEventColor(event).withOpacity(0.3),
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                left: 4,
                                top: -1,
                                bottom: 0,
                                child: Center(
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
                            ],
                          ),
                        ),
                      ),
                    ),
                // Removed +N overflow indicator per request
              ],
            );
          }
        }
        return SizedBox.shrink();
      },
    );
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
