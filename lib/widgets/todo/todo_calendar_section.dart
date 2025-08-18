import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          // Header with navigation
          Container(
            padding: EdgeInsets.all(16),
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
      childAspectRatio: 1.2,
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
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                day,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: fontWeight,
                  color: textColor,
                ),
              ),
              // Todo indicator dot
              if (isCurrentMonth) _buildTodoIndicator(int.parse(day)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTodoIndicator(int day) {
    final targetDate = DateTime(
      widget.focusedDay.year,
      widget.focusedDay.month,
      day,
    );
    final dateString = targetDate.toIso8601String().substring(0, 10);

    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('todos')
          .where('uid', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final todos = snapshot.data!.docs;
          final hasTodo = todos.any((doc) {
            final todo = doc.data() as Map<String, dynamic>;
            final raw = todo['date'];
            if (raw == null) return false;
            String todoDateStr;
            if (raw is String) {
              todoDateStr = raw;
            } else if (raw is Timestamp) {
              todoDateStr = raw.toDate().toIso8601String();
            } else {
              todoDateStr = raw.toString();
            }
            final prefix = todoDateStr.length >= 10
                ? todoDateStr.substring(0, 10)
                : todoDateStr;
            return prefix == dateString;
          });

          if (hasTodo) {
            return Container(
              margin: EdgeInsets.only(top: 2),
              width: 3,
              height: 3,
              decoration: BoxDecoration(
                color:
                    widget.selectedDay?.day == day &&
                        widget.selectedDay?.month == widget.focusedDay.month &&
                        widget.selectedDay?.year == widget.focusedDay.year
                    ? Colors.white
                    : Colors.black,
                shape: BoxShape.circle,
              ),
            );
          }
        }
        return SizedBox.shrink();
      },
    );
  }
}
