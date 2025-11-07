class UserModel {
  final String? uid;
  final String? email;
  final String? name;
  final bool emailVerified;
  final DateTime? verifiedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserModel({
    this.uid,
    this.email,
    this.name,
    this.emailVerified = false,
    this.verifiedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromFirestore(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      email: data['email'],
      name: data['name'],
      emailVerified: data['emailVerified'] ?? false,
      verifiedAt: _parseDateTime(data['verifiedAt']),
      createdAt: _parseDateTime(data['createdAt']),
      updatedAt: _parseDateTime(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'name': name,
      'emailVerified': emailVerified,
      'verifiedAt': verifiedAt,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    bool? emailVerified,
    DateTime? verifiedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      emailVerified: emailVerified ?? this.emailVerified,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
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
