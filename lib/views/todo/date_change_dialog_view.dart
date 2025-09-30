import 'package:flutter/material.dart';
import '../../../viewmodels/todo/todo_datetime_edit_viewmodel.dart';
import '../../../models/todo/todo_datetime_info_model.dart';

class DateChangeDialog {
  static void show({
    required BuildContext context,
    required Object todo,
    required String docId,
  }) {
    // 현재 바텀시트 닫기
    Navigator.pop(context);

    // 현재 할일의 날짜를 기본값으로 설정
    DateTime selectedDate = todo is TodoDatetimeInfoModel
        ? todo.date
        : DateTime.tryParse((todo as Map<String, dynamic>)['date'] ?? '') ??
              DateTime.now();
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
                            final model = todo is TodoDatetimeInfoModel
                                ? todo
                                : TodoDatetimeInfoModel.fromMap(
                                    (todo as Map<String, dynamic>),
                                    idFallback: docId,
                                  );
                            
                            // ViewModel 인스턴스 생성 및 콜백 설정
                            final viewModel = TodoDatetimeEditViewModel();
                            viewModel.setCallbacks(
                              onSuccess: (message) {
                                // 성공 시 SnackBar 표시 및 다이얼로그 닫기
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        message,
                                        style: const TextStyle(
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
                                  Navigator.pop(context);
                                }
                              },
                              onError: (message) {
                                // 에러 시 SnackBar 표시
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        message,
                                        style: const TextStyle(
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
                                }
                              },
                            );
                            
                            await viewModel.changeTodoDate(
                              selectedDate: selectedDate,
                              todo: model,
                              docId: docId,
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
}
