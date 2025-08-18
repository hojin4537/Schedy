import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firebase_services.dart';

class DateChangeDialog {
  static void show({
    required BuildContext context,
    required Map<String, dynamic> todo,
    required String docId,
  }) {
    // 현재 바텀시트 닫기
    Navigator.pop(context);

    // 현재 할일의 날짜를 기본값으로 설정
    DateTime selectedDate =
        DateTime.tryParse(todo['date'] ?? '') ?? DateTime.now();
    DateTime focusedDate = selectedDate;

    showModalBottomSheet(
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
                      '날짜 바꾸기',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w300,
                        color: Colors.grey[900],
                      ),
                    ),
                  ),
                ),

                // Calendar
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Column(
                    children: [
                      // Month navigation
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
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  Icons.chevron_left,
                                  size: 16,
                                  color: Colors.black,
                                ),
                              ),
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
                              child: Container(
                                padding: const EdgeInsets.all(4),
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
                      _buildCalendarGrid(focusedDate, selectedDate, (date) {
                        setBottomSheetState(() {
                          selectedDate = date;
                        });
                      }),
                    ],
                  ),
                ),

                // Action buttons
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
                          onTap: () async {
                            await _changeDate(
                              context,
                              selectedDate,
                              todo,
                              docId,
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: const BoxDecoration(
                              color: Colors.black,
                            ),
                            child: const Text(
                              '변경',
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

                // Safe area bottom
                Container(height: 32, color: Colors.white),
              ],
            ),
          );
        },
      ),
    );
  }

  static Widget _buildCalendarGrid(
    DateTime focusedDate,
    DateTime selectedDate,
    Function(DateTime) onDateSelected,
  ) {
    final firstDayOfMonth = DateTime(focusedDate.year, focusedDate.month, 1);
    final lastDayOfMonth = DateTime(focusedDate.year, focusedDate.month + 1, 0);
    final firstWeekday = firstDayOfMonth.weekday;
    final daysInMonth = lastDayOfMonth.day;
    final today = DateTime.now();

    List<Widget> calendarDays = [];

    // Previous month's trailing days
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

    // Current month days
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
          onTap: () => onDateSelected(date),
        ),
      );
    }

    // Next month days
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

  static Widget _buildCalendarDay(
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

  static Future<void> _changeDate(
    BuildContext context,
    DateTime selectedDate,
    Map<String, dynamic> todo,
    String docId,
  ) async {
    try {
      // 선택된 날짜가 현재 날짜와 다른 경우에만 처리
      final currentDate =
          DateTime.tryParse(todo['date'] ?? '') ?? DateTime.now();
      if (selectedDate.year != currentDate.year ||
          selectedDate.month != currentDate.month ||
          selectedDate.day != currentDate.day) {
        // 루틴 할일인 경우 관련된 모든 루틴 할일의 날짜 변경
        if (todo['isRoutine'] == true && todo['routineId'] != null) {
          // 기존 루틴 할일들 삭제
          final querySnapshot = await FirebaseFirestore.instance
              .collection('todos')
              .where('routineId', isEqualTo: todo['routineId'])
              .get();

          for (var doc in querySnapshot.docs) {
            await doc.reference.delete();
          }

          // 새로운 시작일로 루틴 재생성
          final uid = FirebaseAuth.instance.currentUser?.uid;
          if (uid != null) {
            await saveRoutine(
              title: todo['text'],
              startDate: selectedDate.toIso8601String(),
              categoryId: todo['categoryId'],
              categoryName: todo['categoryName'],
              categoryColor: todo['categoryColor'],
              time: todo['time'],
              repeatType: todo['repeatType'],
            );
          }
        } else {
          // 일반 할일인 경우
          // 기존 할일 삭제
          await FirebaseFirestore.instance
              .collection('todos')
              .doc(docId)
              .delete();

          // 새 날짜에 할일 생성
          final uid = FirebaseAuth.instance.currentUser?.uid;
          if (uid != null) {
            await FirebaseFirestore.instance.collection('todos').add({
              'uid': uid,
              'text': todo['text'],
              'date': selectedDate.toIso8601String(),
              'isDone': todo['isDone'] ?? false,
              'isRoutine': todo['isRoutine'] ?? false,
              'routineId': todo['routineId'],
              'repeatType': todo['repeatType'],
              'categoryId': todo['categoryId'],
              'categoryName': todo['categoryName'],
              'categoryColor': todo['categoryColor'],
              'time': todo['time'],
              'memo': todo['memo'],
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        }

        Navigator.pop(context);

        // 성공 스낵바
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              '날짜가 변경되었습니다',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w300,
              ),
            ),
            backgroundColor: Colors.white,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: Colors.grey[200]!),
            ),
            elevation: 0,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        );
      } else {
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            '날짜 변경에 실패했습니다',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w300),
          ),
          backgroundColor: Colors.white,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Colors.grey[200]!),
          ),
          elevation: 0,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
    }
  }
}
