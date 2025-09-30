import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../event_add_view.dart';
import '../../../services/firebase_services.dart';

// 하단 모달 팝업 위젯
class MyPlanBottomSheet extends StatelessWidget {
  final Map<String, dynamic> plan;
  final DateTime selectedDate;
  const MyPlanBottomSheet({
    super.key,
    required this.plan,
    required this.selectedDate,
  });

  Future<void> _updatePlan(String planId, Map<String, dynamic> newData) async {
    // 기존 일정 삭제
    await FirebaseFirestore.instance.collection('plans').doc(planId).delete();

    // 새 일정 저장
    await savePlan(
      title: newData['title'],
      memo: newData['memo'],
      start: newData['start'],
      end: newData['end'],
      color: newData['color'] ?? Colors.amber.value,
      repeat: newData['repeat'],
      categoryId: newData['categoryId'],
      categoryName: newData['categoryName'],
      categoryColor: newData['categoryColor'],
      allDay: newData['allDay'] == true,
      hasTime: newData['hasTime'] == true,
    );
  }

  Future<void> _showDeleteDialog(
    BuildContext context,
    Map<String, dynamic> plan,
  ) async {
    // 반복 일정인지 확인
    final bool isRepeatPlan =
        plan['dates'] != null && (plan['dates'] as List).length > 1;

    if (!isRepeatPlan) {
      await _deleteAllPlan(plan);
      return;
    }

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          child: Container(
            padding: const EdgeInsets.all(24),
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.delete_outline, color: Colors.black, size: 28),
                const SizedBox(height: 16),
                const Text(
                  '일정 삭제',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '이 일정을 어떻게 삭제하시겠습니까?',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, 'today'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      elevation: 0,
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('오늘만 삭제'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, 'all'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      elevation: 0,
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('전체 삭제'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, 'cancel'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey[300]!),
                      foregroundColor: Colors.black,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('취소'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (result == 'today') {
      await _deleteSelectedDateOnly(plan);
    } else if (result == 'all') {
      await _deleteAllPlan(plan);
    }
  }

  Future<void> _deleteSelectedDateOnly(Map<String, dynamic> plan) async {
    print('=== 선택된 날짜만 삭제 시작 ===');
    print('원본 dates: ${plan['dates']}');

    final dates = (plan['dates'] as List)
        .map((dateStr) => DateTime.tryParse(dateStr))
        .where((date) => date != null)
        .map((date) => date!)
        .toList();

    print('파싱된 dates: $dates');

    // 선택된 날짜 제거
    final selectedDateOnly = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    print('선택된 날짜: $selectedDateOnly');

    final remainingDates = dates.where((date) {
      final shouldKeep =
          !(date.year == selectedDateOnly.year &&
              date.month == selectedDateOnly.month &&
              date.day == selectedDateOnly.day);
      print('날짜 $date: ${shouldKeep ? "유지" : "삭제"}');
      return shouldKeep;
    }).toList();

    print('남은 dates: $remainingDates');

    if (remainingDates.isEmpty) {
      // 남은 날짜가 없으면 전체 삭제
      print('남은 날짜 없음 - 전체 삭제');
      await _deleteAllPlan(plan);
    } else {
      // 남은 날짜들로 업데이트
      print('남은 날짜들로 업데이트');
      await _updatePlanDates(plan['id'], remainingDates);
    }
  }

  Future<void> _deleteAllPlan(Map<String, dynamic> plan) async {
    await FirebaseFirestore.instance
        .collection('plans')
        .doc(plan['id'])
        .delete();
  }

  Future<void> _updatePlanDates(String planId, List<DateTime> newDates) async {
    await FirebaseFirestore.instance.collection('plans').doc(planId).update({
      'dates': newDates.map((date) => date.toIso8601String()).toList(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 2 / 3;

    return Container(
      color: Colors.white,
      child: SafeArea(
        child: SizedBox(
          height: maxHeight,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 2),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'PLAN DETAILS',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 11,
                                letterSpacing: 2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            IconButton(
                              splashRadius: 20,
                              onPressed: () => Navigator.pop(context),
                              icon: Icon(
                                Icons.close,
                                color: Colors.grey[400],
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Title
                        Text(
                          plan['title'] ?? '',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            color: Colors.black,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Category tag (name + color if available)
                        if (plan['categoryColor'] != null ||
                            plan['color'] != null)
                          Builder(
                            builder: (context) {
                              final hasName = (plan['categoryName'] ?? '')
                                  .toString()
                                  .isNotEmpty;
                              final baseColor = plan['categoryColor'] != null
                                  ? Color(
                                      (plan['categoryColor'] as num).toInt(),
                                    )
                                  : Color((plan['color'] as num).toInt());

                              if (hasName) {
                                // 카테고리 이름이 "일반"이면 검은색으로 표시
                                final displayColor = (plan['categoryName'] == '일반') 
                                    ? Colors.black 
                                    : baseColor;
                                
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(color: displayColor),
                                  child: Text(
                                    (plan['categoryName']).toString(),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                );
                              }

                              // Try resolving name (and color) from categoryId, otherwise by color match
                              final String? categoryId =
                                  plan['categoryId'] as String?;
                              final String? uid =
                                  FirebaseAuth.instance.currentUser?.uid;
                              Future<Map<String, dynamic>?>
                              fetchCategory() async {
                                if (uid == null) return null;
                                final firestore = FirebaseFirestore.instance;
                                try {
                                  if (categoryId != null) {
                                    final snap = await firestore
                                        .collection('categories')
                                        .doc(categoryId)
                                        .get();
                                    if (snap.exists) {
                                      final data = snap.data();
                                      if (data != null) {
                                        return {
                                          'name': data['name'],
                                          'color': data['color'],
                                        };
                                      }
                                    }
                                  }
                                  // fallback: try match by color
                                  final intColor =
                                      (plan['categoryColor'] ?? plan['color'])
                                          as num;
                                  final query = await firestore
                                      .collection('categories')
                                      .where('uid', isEqualTo: uid)
                                      .get();
                                  for (final d in query.docs) {
                                    final dd = d.data();
                                    if (dd['color'] == intColor) {
                                      return {
                                        'name': dd['name'],
                                        'color': dd['color'],
                                      };
                                    }
                                  }
                                } catch (_) {}
                                return null;
                              }

                              return FutureBuilder<Map<String, dynamic>?>(
                                future: fetchCategory(),
                                builder: (context, snapshot) {
                                  final resolvedName = snapshot.data != null
                                      ? (snapshot.data!['name'] ?? '일반')
                                            .toString()
                                      : '일반';
                                  final resolvedColor =
                                      snapshot.data != null &&
                                          snapshot.data!['color'] != null
                                      ? Color(
                                          (snapshot.data!['color'] as num)
                                              .toInt(),
                                        )
                                      : (resolvedName == '일반' ? Colors.black : baseColor);
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(color: resolvedColor),
                                    child: Text(
                                      resolvedName,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),

                        const SizedBox(height: 20),

                        // Action buttons
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  // 팝업 닫기
                                  Navigator.pop(context);

                                  // 수정 창으로 이동
                                  final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => EventAddView(
                                        focusedDay: DateTime.now(),
                                        editMode: true,
                                        editData: plan,
                                      ),
                                    ),
                                  );

                                  // 수정된 데이터가 있으면 업데이트
                                  if (result != null) {
                                    // 기존 일정 삭제 후 새로 저장
                                    await _updatePlan(plan['id'], result);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                      color: Colors.grey[200]!,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit,
                                        size: 20,
                                        color: Colors.black87,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '수정하기',
                                        style: TextStyle(
                                          color: Colors.black87,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  // 팝업 닫기
                                  Navigator.pop(context);

                                  // 삭제 확인 다이얼로그 표시
                                  await _showDeleteDialog(context, plan);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                      color: Colors.grey[200]!,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: Colors.red,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '삭제하기',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Detail items
                        _DetailItem(
                          leading: Icon(
                            Icons.description_outlined,
                            color: Colors.orange[600],
                            size: 22,
                          ),
                          title: '메모',
                          subtitle: '메모 보기',
                          onTap: () {
                            PlanMemoDialog.show(context: context, plan: plan);
                          },
                        ),

                        const SizedBox(height: 16),

                        // 메모 내용은 별도의 메모 바텀시트에서만 표시
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DetailItem({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(width: 2),
            leading,
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle.toUpperCase(),
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PlanMemoDialog {
  static void show({
    required BuildContext context,
    required Map<String, dynamic> plan,
  }) {
    final TextEditingController memoController = TextEditingController(
      text: plan['memo'] ?? '',
    );

    // 현재 바텀시트 닫기
    Navigator.pop(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => Container(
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
                    'MEMO',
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
                  '메모 보기',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w300,
                    color: Colors.grey[900],
                  ),
                ),
              ),
            ),

            // Content
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                0,
                24,
                MediaQuery.of(context).viewInsets.bottom + 32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Memo label
                  Text(
                    '메모 내용',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[500],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      border: Border.all(color: Colors.grey[100]!),
                    ),
                    child: TextField(
                      controller: memoController,
                      maxLines: 6,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w300,
                        color: Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: '메모를 입력하세요',
                        hintStyle: TextStyle(
                          color: Colors.grey[400],
                          fontWeight: FontWeight.w300,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(16),
                      ),
                      autofocus: true,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Action buttons
                  Row(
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
                            try {
                              await FirebaseFirestore.instance
                                  .collection('plans')
                                  .doc(plan['id'])
                                  .update({'memo': memoController.text.trim()});
                              Navigator.pop(context);

                              // context가 여전히 mounted 상태인지 확인
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                      '메모가 저장되었습니다',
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
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              // context가 여전히 mounted 상태인지 확인
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                      '메모 저장에 실패했습니다',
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
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: const BoxDecoration(
                              color: Colors.black,
                            ),
                            child: const Text(
                              '저장',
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
                ],
              ),
            ),

            // Safe area bottom
            Container(height: 32, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

// Unused component removed after switching design to rectangular dialog
