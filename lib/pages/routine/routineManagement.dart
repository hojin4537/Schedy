import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/common/snackbar.dart';
import '../../widgets/common/delete_popup.dart';
import 'routineEdit.dart';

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
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          '루틴 관리',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w300,
            fontSize: 15,
          ),
        ),
        centerTitle: false,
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
                  return Center(child: CircularProgressIndicator());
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
                  final dynamic rawCategory = routine['category'];
                  final String category =
                      (rawCategory == null ||
                          (rawCategory is String && rawCategory.isEmpty))
                      ? '일반'
                      : rawCategory.toString();

                  if (!groupedRoutines.containsKey(category)) {
                    groupedRoutines[category] = [];
                  }
                  groupedRoutines[category]!.add({
                    'id': doc.id,
                    'data': routine,
                  });
                }

                return ListView.builder(
                  padding: EdgeInsets.all(16),
                  itemCount: groupedRoutines.length,
                  itemBuilder: (context, index) {
                    final category = groupedRoutines.keys.elementAt(index);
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
                        SizedBox(height: 12),
                        ...categoryRoutines.map((routineItem) {
                          final routine =
                              routineItem['data'] as Map<String, dynamic>;
                          final routineId = routineItem['id'] as String;

                          return GestureDetector(
                            onTap: () {
                              _editRoutine(context, routineId, routine);
                            },
                            child: Container(
                              margin: EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            routine['name'] ?? '이름 없음',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.black,
                                            ),
                                          ),
                                          SizedBox(height: 6),
                                          _buildRoutineInfo(routine),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _showDeleteDialog(
                                        context,
                                        routineId,
                                        routine['name'] ?? '',
                                      ),
                                      icon: Icon(
                                        CupertinoIcons.delete,
                                        color: Colors.red[400],
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                        SizedBox(height: 24),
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

  Widget _buildRoutineInfo(Map<String, dynamic> routine) {
    final startDate = DateTime.tryParse(routine['startDate'] ?? '');
    final endDate = DateTime.tryParse(routine['endDate'] ?? '');
    final repeat = routine['repeat'] ?? '';
    final time = routine['time'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (startDate != null && endDate != null)
          Text(
            '${startDate.year}년 ${startDate.month}월 ${startDate.day}일 ~ ${endDate.year}년 ${endDate.month}월 ${endDate.day}일',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        SizedBox(height: 4),
        Row(
          children: [
            if (repeat.isNotEmpty)
              Text(
                repeat,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            if (time != null) ...[
              if (repeat.isNotEmpty) SizedBox(width: 8),
              Text(
                time,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ],
        ),
      ],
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
      // 루틴에서 생성된 할일들 삭제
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
      CommonSnackBar.show(context, '삭제 중 오류가 발생했습니다');
    }
  }
}
