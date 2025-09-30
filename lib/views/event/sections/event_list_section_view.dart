import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../bottomsheets/event_bottom_sheet_view.dart';

class PlanListSection extends StatelessWidget {
  final DateTime? selectedDay;

  const PlanListSection({Key? key, required this.selectedDay})
    : super(key: key);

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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [SizedBox(height: 24), planList(selectedDay)],
      ),
    );
  }

  Widget planList(DateTime? selectedDay) {
    if (selectedDay == null) {
      return SizedBox.shrink();
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return SizedBox.shrink();
    }
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('plans')
          .where('uid', isEqualTo: uid)
          .orderBy('start')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text('에러: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const SizedBox.shrink(); // 로딩 상태는 전역에서 처리
        }
        final docs = snapshot.data!.docs;

        // 선택된 날짜에 해당하는 일정들만 필터링
        final filteredDocs = docs.where((doc) {
          final plan = doc.data() as Map<String, dynamic>;

          // 반복 일정인 경우 dates 리스트 확인
          if (plan['dates'] != null) {
            final dates = (plan['dates'] as List)
                .map((dateStr) => DateTime.tryParse(dateStr))
                .where((date) => date != null)
                .map((date) => DateTime(date!.year, date.month, date.day))
                .toList();

            final selectedDate = DateTime(
              selectedDay.year,
              selectedDay.month,
              selectedDay.day,
            );

            return dates.any(
              (date) =>
                  date.year == selectedDate.year &&
                  date.month == selectedDate.month &&
                  date.day == selectedDate.day,
            );
          } else {
            // 단일 일정인 경우 기존 로직 사용
            final start = plan['start'] != null
                ? DateTime.tryParse(plan['start'])
                : null;
            final end = plan['end'] != null
                ? DateTime.tryParse(plan['end'])
                : null;

            if (start == null || end == null) return false;

            // 선택된 날짜가 시작일~종료일 범위에 포함되는지 확인
            final selectedDate = DateTime(
              selectedDay.year,
              selectedDay.month,
              selectedDay.day,
            );
            final startDate = DateTime(start.year, start.month, start.day);
            final endDate = DateTime(end.year, end.month, end.day);

            // 시작일 <= 선택된 날짜 <= 종료일 (마지막 날 포함)
            return !selectedDate.isBefore(startDate) &&
                !selectedDate.isAfter(endDate);
          }
        }).toList();

        if (filteredDocs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    '일정이 없습니다.',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '새로운 일정을 추가해보세요!',
                    style: TextStyle(fontSize: 14, color: Colors.black),
                  ),
                ],
              ),
            ),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: filteredDocs.length,
          itemBuilder: (context, index) {
            final plan = filteredDocs[index].data() as Map<String, dynamic>;
            // 문서 ID 추가
            plan['id'] = filteredDocs[index].id;
            final start = plan['start'] != null
                ? DateTime.tryParse(plan['start'])
                : null;
            final end = plan['end'] != null
                ? DateTime.tryParse(plan['end'])
                : null;
            return GestureDetector(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.white,
                  barrierColor: Colors.black.withOpacity(0.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  isScrollControlled: true,
                  builder: (context) =>
                      MyPlanBottomSheet(plan: plan, selectedDate: selectedDay),
                );
              },
              child: Container(
                margin: EdgeInsets.only(bottom: 24),
                child: Row(
                  children: [
                    // 왼쪽 색깔 바
                    Container(
                      width: 6,
                      height: 48,
                      margin: EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(color: _getEventColor(plan)),
                    ),
                    // 일정 정보
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan['title'] ?? '',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: Colors.black,
                              height: 1.0,
                            ),
                          ),
                          SizedBox(height: 10),
                          if (start != null)
                            Builder(
                              builder: (context) {
                                final bool isAllDay = plan['allDay'] == true;
                                final bool hasTime = plan['hasTime'] == true;

                                // 메모가 있으면 항상 표시
                                final bool hasMemo =
                                    (plan['memo'] != null &&
                                    plan['memo'].toString().isNotEmpty);

                                // 시간 정보가 있으면 시간 텍스트 생성
                                String? timeText;
                                if (!isAllDay && hasTime) {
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
                                  children: [
                                    // 메모 (왼쪽)
                                    Expanded(
                                      child: Text(
                                        plan['memo'] ?? '',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.black,
                                          fontWeight: FontWeight.w400,
                                          height: 1.57,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ),
                                    // 시간이 있을 때만 간격과 시간 표시
                                    if (timeText != null) ...[
                                      SizedBox(width: 8), // 메모와 시간 사이 간격
                                      // 시간 (오른쪽)
                                      Text(
                                        timeText,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.black,
                                          fontWeight: FontWeight.w400,
                                          height: 1.57,
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
