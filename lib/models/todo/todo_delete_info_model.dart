class TodoDeleteInfoModel {
  final String? id;
  final String uid;
  final String text;
  final bool isRoutine;
  final String? routineId;
  final String? routineName;
  final DateTime? createdAt;

  TodoDeleteInfoModel({
    this.id,
    required this.uid,
    required this.text,
    this.isRoutine = false,
    this.routineId,
    this.routineName,
    this.createdAt,
  });

  factory TodoDeleteInfoModel.fromMap(
    Map<String, dynamic> map, {
    String? idFallback,
  }) {
    return TodoDeleteInfoModel(
      id: map['id'] ?? idFallback,
      uid: map['uid'] ?? '',
      text: map['text'] ?? '',
      isRoutine: map['isRoutine'] ?? false,
      routineId: map['routineId'],
      routineName: map['routineName'],
      createdAt: _parseCreatedAt(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'text': text,
      'isRoutine': isRoutine,
      'routineId': routineId,
      'routineName': routineName,
      'createdAt': createdAt,
    };
  }

  bool get isRoutineTodo => isRoutine && routineId != null;

  /// createdAt 필드를 안전하게 파싱하는 헬퍼 메서드
  static DateTime? _parseCreatedAt(dynamic createdAt) {
    if (createdAt == null) return null;

    // Firestore Timestamp인 경우
    if (createdAt.toString().contains('Timestamp')) {
      return createdAt.toDate();
    }

    // String인 경우 DateTime으로 파싱 시도
    if (createdAt is String) {
      try {
        return DateTime.parse(createdAt);
      } catch (e) {
        print('createdAt 파싱 오류: $createdAt, 오류: $e');
        return null;
      }
    }

    // DateTime인 경우 그대로 반환
    if (createdAt is DateTime) {
      return createdAt;
    }

    return null;
  }
}
