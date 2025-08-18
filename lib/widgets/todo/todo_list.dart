import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'todo_bottom_sheet.dart';

// 할일 목록 위젯
Widget todoList(DateTime? selectedDay, String? selectedCategoryId) {
  if (selectedDay == null) {
    return SizedBox.shrink();
  }
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
    return SizedBox.shrink();
  }

  // 안정적인 쿼리 사용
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
              SizedBox(height: 8),
              Text(
                '인덱스가 아직 생성 중일 수 있습니다. 잠시 후 다시 시도해주세요.',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        );
      }
      if (!snapshot.hasData) {
        return Center(child: CircularProgressIndicator());
      }

      final allDocs = snapshot.data!.docs;

      // 클라이언트 사이드에서 날짜와 카테고리 필터링
      final filteredDocs = allDocs.where((doc) {
        final todo = doc.data() as Map<String, dynamic>;
        final todoDate = todo['date'] as String;
        final todoCategoryId = todo['categoryId'] as String?;

        // 날짜 필터링 - ISO 문자열에서 날짜 부분만 추출
        final selectedDateString = selectedDay.toIso8601String().substring(
          0,
          10,
        );
        final isSameDate = todoDate.startsWith(selectedDateString);

        // 카테고리 필터링
        final isSameCategory = selectedCategoryId == null
            ? todoCategoryId ==
                  null // 일반 카테고리 선택 시: categoryId가 null인 할일만
            : todoCategoryId ==
                  selectedCategoryId; // 다른 카테고리 선택 시: 해당 카테고리 ID와 일치하는 할일만

        return isSameDate && isSameCategory;
      }).toList();

      if (filteredDocs.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 32,
                color: Colors.grey[300],
              ),
              SizedBox(height: 12),
              Text(
                '할 일이 없습니다',
                style: TextStyle(
                  color: Colors.grey[500],
                  fontWeight: FontWeight.w300,
                ),
              ),
              SizedBox(height: 6),
              Text(
                '새로운 할일을 추가해보세요',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey[400],
                  fontWeight: FontWeight.w400,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        );
      }

      return ListView.builder(
        physics: NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: filteredDocs.length,
        itemBuilder: (context, index) {
          final todo = filteredDocs[index].data() as Map<String, dynamic>;
          final docId = filteredDocs[index].id;
          final isDone = todo['isDone'] ?? false;
          final categoryId = todo['categoryId'] as String?;
          final String memo = (todo['memo'] as String?)?.trim() ?? '';
          final bool hasMemo = memo.isNotEmpty;
          final bool hasTime =
              ((todo['time'] as String?) != null &&
              (todo['time'] as String).isNotEmpty);
          final bool hasMeta = hasMemo || hasTime;

          return GestureDetector(
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.white,
                barrierColor: Colors.black.withOpacity(0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                isScrollControlled: true,
                builder: (context) => TodoBottomSheet(
                  todo: todo,
                  docId: docId,
                  selectedDate: selectedDay,
                ),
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
              child: Stack(
                children: [
                  Row(
                    children: [
                      // Checkbox
                      GestureDetector(
                        onTap: () async {
                          // 체크박스 상태 토글
                          await FirebaseFirestore.instance
                              .collection('todos')
                              .doc(docId)
                              .update({'isDone': !isDone});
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
                              ? Icon(Icons.check, size: 20, color: Colors.white)
                              : null,
                        ),
                      ),
                      SizedBox(width: 12),
                      // Content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              todo['text'] ?? '',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: isDone ? Colors.grey[500] : Colors.black,
                                decoration: isDone
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                                decorationColor: isDone
                                    ? Colors.grey[500]
                                    : null,
                                decorationThickness: isDone ? 1.2 : null,
                              ),
                            ),
                            SizedBox(height: 8),
                            // Category tag
                            _buildCategoryTag(categoryId),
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
                                      todo['time'] as String,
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
                  // Removed bottom Positioned row; now inline under category
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _buildCategoryTag(String? categoryId) {
  if (categoryId == null) {
    // 일반 카테고리 (null인 경우) - 고정 색상 사용
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Color(4288585374)),
      child: Text(
        '일반',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  // Firebase에서 카테고리 정보 가져오기
  return FutureBuilder<DocumentSnapshot>(
    future: FirebaseFirestore.instance
        .collection('categories')
        .doc(categoryId)
        .get(),
    builder: (context, snapshot) {
      if (snapshot.hasData && snapshot.data!.exists) {
        final data = snapshot.data!.data() as Map<String, dynamic>;
        final categoryName = data['name'] as String? ?? '일반';
        final colorValue = data['color'];

        // 색상 변환
        Color tagColor;
        if (colorValue is int) {
          tagColor = Color(colorValue);
        } else {
          tagColor = Colors.grey;
        }

        return Container(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: tagColor),
          child: Text(
            categoryName,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        );
      } else {
        // 카테고리를 찾을 수 없는 경우
        return Container(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: Colors.grey),
          child: Text(
            '일반',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        );
      }
    },
  );
}

// 할일 입력 필드 위젯
Widget todoTextField({
  required TextEditingController controller,
  required void Function(String) onSubmitted,
}) {
  return Padding(
    padding: const EdgeInsets.all(20.0),
    child: TextField(
      onSubmitted: onSubmitted,
      style: TextStyle(fontWeight: FontWeight.w600),
      controller: controller,
      decoration: InputDecoration(
        contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 0),
        hintText: "할 일을 입력하세요",
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.black, width: 2),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.black, width: 2),
        ),
        disabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.black, width: 2),
        ),
      ),
    ),
  );
}
