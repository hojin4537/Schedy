import 'package:flutter/material.dart';

/// 카테고리의 데이터를 담는 공통 모델 (todo, event 등에서 사용)
class CategoryModel {
  final String? id;
  final String name;
  final Color color;
  final String uid;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CategoryModel({
    this.id,
    required this.name,
    required this.color,
    required this.uid,
    this.createdAt,
    this.updatedAt,
  });

  factory CategoryModel.general() {
    return const CategoryModel(
      id: null,
      name: '일반',
      color: Color(4288585374), // 고정 색상
      uid: '',
    );
  }

  factory CategoryModel.fromFirestore(Map<String, dynamic> data, String docId) {
    final colorValue = data['color'];
    Color tagColor;

    if (colorValue is int) {
      tagColor = Color(colorValue);
    } else {
      tagColor = Colors.grey;
    }

    return CategoryModel(
      id: docId,
      name: data['name'] as String? ?? '일반',
      color: tagColor,
      uid: data['uid'] as String? ?? '',
      createdAt: _parseDateTime(data['createdAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  factory CategoryModel.fallback() {
    return const CategoryModel(
      id: null,
      name: '일반',
      color: Colors.grey,
      uid: '',
    );
  }

  bool get isGeneral => name == '일반';
  bool get isCustom => !isGeneral;

  /// 카테고리 정보를 Map 형태로 변환 (할일 편집용)
  Map<String, dynamic> toMap() {
    return {
      'categoryId': id,
      'categoryName': name,
      'categoryColor': color.value,
    };
  }

  /// 일반 카테고리 정보를 Map 형태로 반환
  static Map<String, dynamic> generalInfo() {
    return {
      'categoryId': null,
      'categoryName': '일반',
      'categoryColor': 4288585374,
    };
  }

  /// DateTime 필드를 안전하게 파싱하는 헬퍼 메서드
  static DateTime? _parseDateTime(dynamic dateTime) {
    if (dateTime == null) return null;

    // Firestore Timestamp인 경우
    if (dateTime.toString().contains('Timestamp')) {
      return dateTime.toDate();
    }

    // String인 경우 DateTime으로 파싱 시도
    if (dateTime is String) {
      try {
        return DateTime.parse(dateTime);
      } catch (e) {
        print('DateTime 파싱 오류: $dateTime, 오류: $e');
        return null;
      }
    }

    // DateTime인 경우 그대로 반환
    if (dateTime is DateTime) {
      return dateTime;
    }

    return null;
  }
}
