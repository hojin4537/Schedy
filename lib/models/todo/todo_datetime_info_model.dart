class TodoDatetimeInfoModel {
  final String? id;
  final String uid;
  final String text;
  final DateTime date;
  final bool isDone;
  final bool isRoutine;
  final String? routineId;
  final String? repeatType;
  final String? categoryId;
  final String? categoryName;
  final int? categoryColor;
  final String? time;
  final String? memo;

  TodoDatetimeInfoModel({
    this.id,
    required this.uid,
    required this.text,
    required this.date,
    this.isDone = false,
    this.isRoutine = false,
    this.routineId,
    this.repeatType,
    this.categoryId,
    this.categoryName,
    this.categoryColor,
    this.time,
    this.memo,
  });

  factory TodoDatetimeInfoModel.fromMap(
    Map<String, dynamic> map, {
    String? idFallback,
  }) {
    return TodoDatetimeInfoModel(
      id: map['id'] ?? idFallback,
      uid: map['uid'] ?? '',
      text: map['text'] ?? '',
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      isDone: map['isDone'] ?? false,
      isRoutine: map['isRoutine'] ?? false,
      routineId: map['routineId'],
      repeatType: map['repeatType'],
      categoryId: map['categoryId'],
      categoryName: map['categoryName'],
      categoryColor: map['categoryColor'],
      time: map['time'],
      memo: map['memo'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'text': text,
      'date': date.toIso8601String(),
      'isDone': isDone,
      'isRoutine': isRoutine,
      'routineId': routineId,
      'repeatType': repeatType,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'categoryColor': categoryColor,
      'time': time,
      'memo': memo,
    };
  }

  bool isSameCalendarDay(DateTime other) {
    return date.year == other.year &&
        date.month == other.month &&
        date.day == other.day;
  }
}
