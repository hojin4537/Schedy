import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../widgets/snackbar_view.dart';
import '../../../widgets/delete_popup_view.dart';
import 'routine_edit_view.dart';
import '../../widgets/custom_app_bar.dart';

class RoutineManagementPage extends StatefulWidget {
  const RoutineManagementPage({super.key});

  @override
  State<RoutineManagementPage> createState() => _RoutineManagementPageState();
}

class _RoutineManagementPageState extends State<RoutineManagementPage> {
  final uid = FirebaseAuth.instance.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const CustomAppBar(
        isSubPage: true,
        centerTitle: '루틴 관리',
        showSearchButton: false,
      ),
      body: uid == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error, size: 64, color: Colors.red[400]),
                  SizedBox(height: 16),
                  Text(
                    '로그인이 필요합니다',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.red[600],
                    ),
                  ),
                ],
              ),
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('routines')
                  .where('uid', isEqualTo: uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error, size: 64, color: Colors.red[400]),
                        SizedBox(height: 16),
                        Text(
                          '오류가 발생했습니다',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.red[600],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '${snapshot.error}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const SizedBox.shrink(); // 로딩 상태는 전역에서 처리
                }

                final routines = snapshot.data!.docs;

                if (routines.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.loop, size: 64, color: Colors.grey[400]),
                        SizedBox(height: 16),
                        Text(
                          '등록된 루틴이 없습니다',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '루틴을 등록해보세요',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // 카테고리별로 루틴 그룹화
                final Map<String, List<Map<String, dynamic>>> groupedRoutines =
                    {};

                for (var doc in routines) {
                  final routine = doc.data() as Map<String, dynamic>;

                  // 자연어로 생성된 루틴과 기존 루틴 모두 지원
                  final String? categoryName =
                      routine['categoryName'] ?? routine['category'];
                  final String category =
                      (categoryName == null || categoryName.isEmpty)
                      ? '일반'
                      : categoryName;

                  // 루틴 이름/제목 가져오기 (자연어 생성 루틴은 title, 기존은 name)
                  final String routineName =
                      routine['title'] ?? routine['name'] ?? '이름 없음';

                  if (!groupedRoutines.containsKey(category)) {
                    groupedRoutines[category] = [];
                  }
                  groupedRoutines[category]!.add({
                    'id': doc.id,
                    'data': routine,
                    'displayName': routineName,
                  });
                }

                // 카테고리 정렬: '일반' 우선, 이후 가나다순
                final List<String> sortedCategories =
                    groupedRoutines.keys.toList()..sort((a, b) {
                      if (a == '일반' && b != '일반') return -1;
                      if (b == '일반' && a != '일반') return 1;
                      return a.compareTo(b);
                    });

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: sortedCategories.length,
                  itemBuilder: (context, index) {
                    final category = sortedCategories[index];
                    final categoryRoutines = groupedRoutines[category]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 0.0,
                            horizontal: 8.0,
                          ),
                          child: _buildCategoryNameTag(category),
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                for (
                                  int i = 0;
                                  i < categoryRoutines.length;
                                  i++
                                ) ...[
                                  _RoutineRow(
                                    displayName:
                                        categoryRoutines[i]['displayName']
                                            as String? ??
                                        '이름 없음',
                                    routine:
                                        categoryRoutines[i]['data']
                                            as Map<String, dynamic>,
                                    onTap: () {
                                      final routine =
                                          categoryRoutines[i]['data']
                                              as Map<String, dynamic>;
                                      final routineId =
                                          categoryRoutines[i]['id'] as String;
                                      _editRoutine(context, routineId, routine);
                                    },
                                    onDelete: () {
                                      final routineId =
                                          categoryRoutines[i]['id'] as String;
                                      final displayName =
                                          categoryRoutines[i]['displayName']
                                              as String? ??
                                          '';
                                      _showDeleteDialog(
                                        context,
                                        routineId,
                                        displayName,
                                      );
                                    },
                                  ),
                                  if (i != categoryRoutines.length - 1)
                                    Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      height: 1,
                                      color: Colors.white.withOpacity(0.20),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    );
                  },
                );
              },
            ),
    );
  }

  // todo_category.dart 스타일과 동일한 형태의 네임 태그 (카테고리 색상 적용)
  Widget _buildCategoryNameTag(String name) {
    // 일반 고정 색상 (todo_category.dart의 일반과 동일)
    const Color generalColor = Color(4288585374);

    if (name == '일반') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: const BoxDecoration(color: generalColor),
        child: const Text(
          '일반',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: 0.2,
          ),
        ),
      );
    }

    // Firestore에서 카테고리 이름으로 색상 조회 (없으면 회색 태그)
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('categories')
          .where('uid', isEqualTo: uid)
          .where('name', isEqualTo: name)
          .limit(1)
          .get(),
      builder: (context, snapshot) {
        Color tagColor = Colors.grey[400]!;
        String displayName = name;

        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          final data = snapshot.data!.docs.first.data() as Map<String, dynamic>;
          final colorValue = data['color'];
          if (colorValue is int) {
            tagColor = Color(colorValue);
          }
          displayName = data['name'] as String? ?? name;
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: tagColor),
          child: Text(
            displayName,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              letterSpacing: 0.2,
            ),
          ),
        );
      },
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    String routineId,
    String routineName,
  ) async {
    final confirmed = await DeletePopup.show(
      context,
      title: '루틴 삭제',
      message: '"$routineName" 루틴을 삭제하시겠습니까?\n이 루틴에서 생성된 모든 할일도 함께 삭제됩니다.',
      confirmText: '삭제',
      cancelText: '취소',
    );
    if (confirmed == true) {
      await _deleteRoutine(routineId);
    }
  }

  void _editRoutine(
    BuildContext context,
    String routineId,
    Map<String, dynamic> routine,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            RoutineEditPage(routineId: routineId, routine: routine),
      ),
    );
  }

  Future<void> _deleteRoutine(String routineId) async {
    try {
      // 루틴에서 생성된 할일들 삭제 (자연어 생성 루틴과 기존 루틴 모두 지원)
      final todosSnapshot = await FirebaseFirestore.instance
          .collection('todos')
          .where('routineId', isEqualTo: routineId)
          .get();

      final batch = FirebaseFirestore.instance.batch();

      // 할일들 삭제
      for (var doc in todosSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // 루틴 삭제
      batch.delete(
        FirebaseFirestore.instance.collection('routines').doc(routineId),
      );

      await batch.commit();

      CommonSnackBar.show(context, '루틴이 삭제되었습니다');
    } catch (e) {
      print('루틴 삭제 중 오류 발생: $e');
      CommonSnackBar.show(context, '삭제 중 오류가 발생했습니다');
    }
  }
}

class _RoutineRow extends StatelessWidget {
  final String displayName;
  final Map<String, dynamic> routine;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _RoutineRow({
    required this.displayName,
    required this.routine,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                      fontFamily: 'Pretendard',
                    ),
                  ),
                  const SizedBox(height: 6),
                  _RoutineInfoInline(routine: routine),
                ],
              ),
            ),
            IconButton(
              onPressed: onDelete,
              icon: Icon(
                CupertinoIcons.delete,
                color: Colors.red[400],
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutineInfoInline extends StatelessWidget {
  final Map<String, dynamic> routine;
  const _RoutineInfoInline({required this.routine});

  @override
  Widget build(BuildContext context) {
    final startDate = DateTime.tryParse(routine['startDate'] ?? '');
    final endDate = DateTime.tryParse(routine['endDate'] ?? '');
    final repeat = routine['repeatType'] ?? routine['repeat'] ?? '';
    final time = routine['time'];

    final List<Widget> chips = [];
    if (startDate != null && endDate != null) {
      chips.add(
        Text(
          '${startDate.year}.${startDate.month}.${startDate.day} ~ ${endDate.year}.${endDate.month}.${endDate.day}',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      );
    }
    if (repeat.isNotEmpty) {
      if (chips.isNotEmpty) chips.add(const SizedBox(width: 8));
      chips.add(
        Text(repeat, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      );
    }
    if (time != null && time.isNotEmpty) {
      if (chips.isNotEmpty) chips.add(const SizedBox(width: 8));
      chips.add(
        Text(time, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      );
    }

    return Row(children: chips);
  }
}
