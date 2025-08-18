import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_svg/flutter_svg.dart';
import '../../widgets/todo/todo_bottom_sheet.dart';

class TodayView extends StatefulWidget {
  const TodayView({super.key});

  @override
  State<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<TodayView> {
  late final String todayDatePrefix; // yyyy-MM-dd
  final TextEditingController _todoController = TextEditingController();
  DateTime? _selectedDay;
  final Map<String, bool> _optimisticDoneByDocId = {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    todayDatePrefix = DateTime(
      now.year,
      now.month,
      now.day,
    ).toIso8601String().substring(0, 10);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _todoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
              ),
              child: SafeArea(
                child: Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Schedy',
                        style: TextStyle(
                          fontFamily: 'FiraSans',
                          color: Colors.black,
                          fontWeight: FontWeight.w500,
                          fontSize: 18,
                          letterSpacing: 1.5,
                        ),
                      ),
                      SvgPicture.asset(
                        'assets/icons/more_horiz_icon.svg',
                        width: 20,
                        height: 20,
                        colorFilter: const ColorFilter.mode(
                          Colors.black,
                          BlendMode.srcIn,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTodayHeader(),
            const SizedBox(height: 24),
            _buildSectionTitle("TODO"),
            const SizedBox(height: 12),
            _buildTodaysTodos(),
            const SizedBox(height: 28),
            _buildSectionTitle("EVENT"),
            const SizedBox(height: 12),
            _buildTodaysEvents(),
            const SizedBox(height: 28),
            _buildSectionTitle("SUMMARY"),
            const SizedBox(height: 12),
            _buildSummary(),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayHeader() {
    final now = DateTime.now();
    return Column(
      children: [
        const SizedBox(height: 0),
        Container(
          padding: const EdgeInsets.fromLTRB(15, 4, 15, 2),
          color: Colors.black,
          child: const Text(
            'TODAY',
            style: TextStyle(
              color: Colors.white,
              letterSpacing: 1,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 27),
        const Text(
          '투데이',
          style: TextStyle(
            color: Colors.black,
            fontSize: 30,
            fontWeight: FontWeight.w300,
            letterSpacing: 1.0,
          ),
        ),
        Text(
          '${now.year}년 ${now.month}월 ${now.day}일',
          style: TextStyle(color: Colors.black, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w400,
            letterSpacing: 1.2,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 4),
        Container(width: 48, height: 2, color: Colors.black),
      ],
    );
  }

  Widget _buildTodaysTodos() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return _emptyBox('오늘 할 일이 없습니다', subtitle: '로그인 후 확인해보세요');
    }

    Query query = FirebaseFirestore.instance
        .collection('todos')
        .where('uid', isEqualTo: uid)
        .orderBy('date', descending: false);

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Text('에러: ${snapshot.error}'),
                const SizedBox(height: 8),
                Text(
                  '잠시 후 다시 시도해주세요.',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allDocs = snapshot.data!.docs;
        final selectedDateString = (_selectedDay ?? DateTime.now())
            .toIso8601String()
            .substring(0, 10);

        // 오늘 날짜의 할일만 필터링
        final todaysDocs = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final todoDate = (data['date'] ?? '') as String;
          return todoDate.startsWith(selectedDateString);
        }).toList();

        if (todaysDocs.isEmpty) {
          return _emptyBox('오늘 할 일이 없습니다', subtitle: '새로운 할 일을 추가해보세요');
        }

        // 카테고리별 그룹핑 (null=일반 먼저)
        final Map<String?, List<QueryDocumentSnapshot>> grouped = {};
        for (final d in todaysDocs) {
          final data = d.data() as Map<String, dynamic>;
          final dynamic rawCategory = data['categoryId'];
          final String? categoryId =
              (rawCategory is String && rawCategory.isNotEmpty)
              ? rawCategory
              : null;
          grouped.putIfAbsent(categoryId, () => []).add(d);
        }

        final List<String?> categoryOrder = grouped.keys.toList()
          ..sort((a, b) {
            if (a == b) return 0;
            if (a == null) return -1;
            if (b == null) return 1;
            return a.compareTo(b);
          });

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final categoryId in categoryOrder) ...[
              _buildCategoryHeader(categoryId),
              const SizedBox(height: 12),
              ...grouped[categoryId]!.map((doc) {
                final todo = doc.data() as Map<String, dynamic>;
                final docId = doc.id;
                final bool serverIsDone = todo['isDone'] == true;
                final bool isDone = _optimisticDoneByDocId.containsKey(docId)
                    ? _optimisticDoneByDocId[docId]!
                    : serverIsDone;
                final String? timeStr = (todo['time'] as String?);
                final String memo = (todo['memo'] as String?)?.trim() ?? '';
                final bool hasMemo = memo.isNotEmpty;
                final bool hasTime = timeStr != null && timeStr.isNotEmpty;
                final bool hasMeta = hasMemo || hasTime;
                return GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.white,
                      barrierColor: Colors.black.withOpacity(0.5),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      isScrollControlled: true,
                      builder: (context) => TodoBottomSheet(
                        todo: todo,
                        docId: docId,
                        selectedDate: _selectedDay ?? DateTime.now(),
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () async {
                            final bool newValue = !isDone;
                            setState(() {
                              _optimisticDoneByDocId[docId] = newValue;
                            });
                            try {
                              await FirebaseFirestore.instance
                                  .collection('todos')
                                  .doc(docId)
                                  .update({'isDone': newValue});
                              if (mounted) {
                                setState(() {
                                  _optimisticDoneByDocId.remove(docId);
                                });
                              }
                            } catch (e) {
                              if (mounted) {
                                setState(() {
                                  _optimisticDoneByDocId[docId] = serverIsDone;
                                });
                              }
                            }
                          },
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: isDone
                                  ? Colors.grey[600]
                                  : Colors.transparent,
                              border: isDone
                                  ? null
                                  : Border.all(color: Colors.grey[400]!),
                            ),
                            alignment: Alignment.center,
                            child: isDone
                                ? const Icon(
                                    Icons.check,
                                    size: 20,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (todo['text'] ?? '') as String,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: isDone
                                      ? Colors.grey[500]
                                      : Colors.black,
                                  decoration: isDone
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                  decorationColor: isDone
                                      ? Colors.grey[500]
                                      : null,
                                  decorationThickness: isDone ? 1.2 : null,
                                ),
                              ),
                              if (hasMeta) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Expanded(
                                      child: hasMemo
                                          ? Text(
                                              memo,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w300,
                                                color: Colors.grey[600],
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                    if (hasMemo && hasTime)
                                      const SizedBox(width: 12),
                                    if (hasTime)
                                      Text(
                                        timeStr,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w400,
                                          color: Colors.grey[500],
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
              const SizedBox(height: 20),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCategoryHeader(String? categoryId) {
    if (categoryId == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          color: const Color(4288585374),
          child: const Text(
            '일반',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('categories')
          .doc(categoryId)
          .get(),
      builder: (context, snapshot) {
        String name = '일반';
        Color color = Colors.grey;
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          name = (data['name'] as String?) ?? '일반';
          final dynamic colorValue = data['color'];
          if (colorValue is int) {
            color = Color(colorValue);
          }
        }
        return Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            color: color,
            child: Text(
              name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTodaysEvents() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return _emptyBox('오늘 예정된 일정이 없습니다', subtitle: '새로운 일정을 추가해보세요');
    }

    final todayStart = DateTime.now();
    final startOfDay = DateTime(
      todayStart.year,
      todayStart.month,
      todayStart.day,
    );
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final singlePlansFuture = FirebaseFirestore.instance
        .collection('plans')
        .where('uid', isEqualTo: uid)
        .where('start', isGreaterThanOrEqualTo: startOfDay.toIso8601String())
        .where('start', isLessThan: endOfDay.toIso8601String())
        .get();

    final repeatPlansFuture = FirebaseFirestore.instance
        .collection('plans')
        .where('uid', isEqualTo: uid)
        .where('dates', arrayContains: startOfDay.toIso8601String())
        .get();

    return FutureBuilder<List<QuerySnapshot>>(
      future: Future.wait([singlePlansFuture, repeatPlansFuture]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final combinedDocs = [
          ...snapshot.data![0].docs,
          ...snapshot.data![1].docs,
        ];

        // 중복 제거 (같은 문서가 두 쿼리에 잡힐 가능성 방지)
        final unique = {for (var d in combinedDocs) d.id: d}.values.toList();

        // PlanView 정렬 기준과 동일하게 start 기준 오름차순 정렬
        unique.sort((a, b) {
          final ma = a.data() as Map<String, dynamic>;
          final mb = b.data() as Map<String, dynamic>;
          final sa = ma['start'] is String
              ? DateTime.tryParse(ma['start'])
              : null;
          final sb = mb['start'] is String
              ? DateTime.tryParse(mb['start'])
              : null;
          if (sa == null && sb == null) return 0;
          if (sa == null) return 1;
          if (sb == null) return -1;
          return sa.compareTo(sb);
        });

        if (unique.isEmpty) {
          return _emptyBox('오늘 예정된 일정이 없습니다', subtitle: '새로운 일정을 추가해보세요');
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: unique.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final title = (data['title'] ?? '').toString();
            final bool isAllDay = data['allDay'] == true;
            final bool hasTime = data['hasTime'] == true;
            final timeStr = (!isAllDay && hasTime && data['start'] != null)
                ? _formatTime(data['start'])
                : '';
            final colorValue = data['color'];
            final tagColor = colorValue is int
                ? Color(colorValue)
                : Colors.grey;
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                            if (timeStr.isNotEmpty)
                              Text(
                                timeStr,
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Builder(
                          builder: (context) {
                            final name = (data['categoryName'] ?? '일정')
                                .toString();
                            final resolved = data['categoryColor'] is int
                                ? Color((data['categoryColor'] as num).toInt())
                                : tagColor;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              color: resolved,
                              child: Text(
                                name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  letterSpacing: 1.1,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildSummary() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();

    final todosQuery = FirebaseFirestore.instance
        .collection('todos')
        .where('uid', isEqualTo: uid)
        .orderBy('date', descending: false)
        .get();

    final todayStart = DateTime.now();
    final startOfDay = DateTime(
      todayStart.year,
      todayStart.month,
      todayStart.day,
    );
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final singlePlansFuture = FirebaseFirestore.instance
        .collection('plans')
        .where('uid', isEqualTo: uid)
        .where('start', isGreaterThanOrEqualTo: startOfDay.toIso8601String())
        .where('start', isLessThan: endOfDay.toIso8601String())
        .get();

    final repeatPlansFuture = FirebaseFirestore.instance
        .collection('plans')
        .where('uid', isEqualTo: uid)
        .where('dates', arrayContains: startOfDay.toIso8601String())
        .get();

    return FutureBuilder<List<dynamic>>(
      future: Future.wait([todosQuery, singlePlansFuture, repeatPlansFuture]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();

        final todosDocs = (snapshot.data![0] as QuerySnapshot).docs;
        final todaysTodos = todosDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final dateStr = (data['date'] ?? '').toString();
          return dateStr.startsWith(todayDatePrefix);
        }).toList();

        final eventsCount =
            (snapshot.data![1] as QuerySnapshot).docs.length +
            (snapshot.data![2] as QuerySnapshot).docs.length;
        final completedCount = todaysTodos.where((d) {
          final data = d.data() as Map<String, dynamic>;
          return (data['isDone'] == true) || (data['completed'] == true);
        }).length;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            border: Border.all(color: Colors.grey[100]!),
          ),
          child: Column(
            children: [
              const Text(
                '오늘의 요약',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _summaryItem('할일', todaysTodos.length),
                  _summaryItem('일정', eventsCount),
                  _summaryItem('완료', completedCount),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _summaryItem(String label, int count) {
    return Column(
      children: [
        Text(
          '$count',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 22,
            fontWeight: FontWeight.w300,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[500],
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _emptyBox(String title, {required String subtitle}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(Icons.check_circle_outline, size: 32, color: Colors.grey[300]),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(color: Colors.grey[500])),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso);
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } catch (_) {
      return '';
    }
  }
}
