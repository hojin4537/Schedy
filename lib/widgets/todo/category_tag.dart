import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CategoryTag extends StatelessWidget {
  final String? categoryId;
  final double fontSize;
  final EdgeInsets padding;

  const CategoryTag({
    super.key,
    this.categoryId,
    this.fontSize = 11,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    if (categoryId == null) {
      // 일반 카테고리 (null인 경우) - 고정 색상 사용
      return Container(
        padding: padding,
        decoration: const BoxDecoration(color: Color(4288585374)),
        child: Text(
          '일반',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: 0.2,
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
            tagColor = Colors.grey[400]!;
          }

          return Container(
            padding: padding,
            decoration: BoxDecoration(color: tagColor),
            child: Text(
              categoryName,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 0.2,
              ),
            ),
          );
        } else {
          // 카테고리를 찾을 수 없는 경우
          return Container(
            padding: padding,
            decoration: BoxDecoration(color: Colors.grey[400]!),
            child: Text(
              '일반',
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                letterSpacing: 0.2,
              ),
            ),
          );
        }
      },
    );
  }
}
