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
      createdAt: map['createdAt']?.toDate(),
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
}
