import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// 카테고리 색상 바 위젯
Widget buildCategoryColorBar({
  required String? selectedCategoryId,
  required String? selectedCategoryName,
  required Color? selectedCategoryColor,
  required bool swipeFromRight,
  required Function(String?, String?, Color?, bool) onCategoryChanged,
  required DateTime? selectedDay,
}) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
    return SizedBox.shrink();
  }

  return StreamBuilder<QuerySnapshot>(
    stream: FirebaseFirestore.instance
        .collection('categories')
        .where('uid', isEqualTo: uid)
        .snapshots(),
    builder: (context, snapshot) {
      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
        return SizedBox.shrink();
      }

      final categories = snapshot.data!.docs;

      // "일반" 카테고리를 맨 앞으로 정렬
      final sortedCategories = List<QueryDocumentSnapshot>.from(categories);
      sortedCategories.sort((a, b) {
        final aData = a.data() as Map<String, dynamic>;
        final bData = b.data() as Map<String, dynamic>;
        final aName = aData['name'] as String;
        final bName = bData['name'] as String;

        // "일반" 카테고리를 항상 맨 앞으로
        if (aName == '일반') return -1;
        if (bName == '일반') return 1;

        // 나머지는 이름 순으로 정렬
        return aName.compareTo(bName);
      });

      // '일반' 카테고리가 처음 로드될 때 자동으로 선택
      if (selectedCategoryId == null && sortedCategories.isNotEmpty) {
        final generalCategory = sortedCategories.firstWhere(
          (cat) => (cat.data() as Map<String, dynamic>)['name'] == '일반',
          orElse: () => sortedCategories.first,
        );
        final generalData = generalCategory.data() as Map<String, dynamic>;
        final generalId = generalCategory.id;
        final generalName = generalData['name'] as String;
        final generalColor = Color(generalData['color'] as int);

        // 초기 카테고리 설정
        WidgetsBinding.instance.addPostFrameCallback((_) {
          onCategoryChanged(generalId, generalName, generalColor, true);
        });
      }

      return Row(
        children: sortedCategories.map((category) {
          final categoryData = category.data() as Map<String, dynamic>;
          final categoryId = category.id;
          final categoryName = categoryData['name'] as String;
          final colorValue = categoryData['color'] as int;
          final color = Color(colorValue);
          // null이거나 '일반' 카테고리일 때 선택된 것으로 표시
          final isSelected = selectedCategoryId == categoryId;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                // 새로운 카테고리 선택 (선택 해제 불가)
                final currentIndex = sortedCategories.indexOf(category);
                final previousIndex = selectedCategoryId != null
                    ? sortedCategories.indexWhere(
                        (cat) => cat.id == selectedCategoryId,
                      )
                    : -1;

                // 스와이프 방향 결정
                bool newSwipeFromRight = true;
                if (previousIndex == -1) {
                  // 처음 선택하는 경우
                  newSwipeFromRight = true;
                } else {
                  // 이전 선택과 비교하여 방향 결정
                  newSwipeFromRight = currentIndex > previousIndex;
                }

                onCategoryChanged(
                  categoryId,
                  categoryName,
                  color,
                  newSwipeFromRight,
                );
              },
              child: AnimatedContainer(
                duration: Duration(milliseconds: 200),
                height: 20,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: color.withOpacity(0.4),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      categoryName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 2),
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('todos')
                          .where('uid', isEqualTo: uid)
                          .where('isDone', isEqualTo: false)
                          .snapshots(),
                      builder: (context, todoSnapshot) {
                        if (!todoSnapshot.hasData) {
                          return SizedBox.shrink();
                        }

                        // 클라이언트 사이드에서 날짜와 카테고리별 필터링
                        final filteredTodos = todoSnapshot.data!.docs.where((
                          doc,
                        ) {
                          final todoData = doc.data() as Map<String, dynamic>;
                          final todoCategoryId = todoData['categoryId'];
                          final todoDate = todoData['date'] as String;

                          // 날짜 필터링 (선택된 날짜와 일치하는지)
                          final isSameDate =
                              selectedDay != null &&
                              todoDate.startsWith(
                                selectedDay.toIso8601String().substring(0, 10),
                              );

                          // 카테고리 필터링 (정확히 해당 카테고리 ID인 경우만)
                          final isSameCategory = todoCategoryId == categoryId;

                          return isSameDate && isSameCategory;
                        }).toList();

                        final todoCount = filteredTodos.length;
                        return todoCount > 0
                            ? Text(
                                '$todoCount',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              )
                            : SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      );
    },
  );
}
