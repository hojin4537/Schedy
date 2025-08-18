import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'plan_bottom_sheet.dart';

class PlanListSection extends StatelessWidget {
  final DateTime? selectedDay;

  const PlanListSection({Key? key, required this.selectedDay})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 제목과 밑줄
          Center(
            child: Column(
              children: [
                Text(
                  '${selectedDay?.year}. ${selectedDay?.month}. ${selectedDay?.day}',
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'EVENT',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 1.2,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 6),
                Container(width: 48, height: 2, color: Colors.black),
              ],
            ),
          ),
          SizedBox(height: 24),
          planList(selectedDay),
        ],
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
          return Center(child: CircularProgressIndicator());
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
            height: 60,
            width: double.infinity,
            padding: const EdgeInsets.all(16.0),
            child: Center(
              child: Text(
                '일정이 없습니다.',
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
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
                margin: EdgeInsets.only(bottom: 8),
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // 왼쪽 색깔 바
                    Container(
                      width: 4,
                      height: 40,
                      margin: EdgeInsets.only(right: 16),
                      decoration: BoxDecoration(
                        color: plan['color'] != null
                            ? Color((plan['color'] as num).toInt())
                            : Colors.amber,
                      ),
                    ),
                    // 일정 정보
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan['title'] ?? '',
                            style: TextStyle(
                              fontWeight: FontWeight.w400,
                              fontSize: 14,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 4),
                          if (start != null)
                            Builder(
                              builder: (context) {
                                final bool isAllDay = plan['allDay'] == true;
                                final bool hasTime = plan['hasTime'] == true;
                                if (isAllDay || !hasTime) {
                                  return const SizedBox.shrink();
                                }
                                final String startStr =
                                    '${start.hour < 12 ? '오전' : '오후'} ${start.hour > 12 ? start.hour - 12 : start.hour}:${start.minute.toString().padLeft(2, '0')}';
                                final String endStr = end != null
                                    ? ' ~ ${end.hour > 12 ? end.hour - 12 : end.hour}:${end.minute.toString().padLeft(2, '0')}'
                                    : '';
                                return Text(
                                  startStr + endStr,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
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
