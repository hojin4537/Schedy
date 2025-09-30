/// 할일 목록 아이템의 데이터를 담는 모델
class TodoListItemModel {
  final String id;
  final String text;
  final String date;
  final String? categoryId;
  final String? memo;
  final String? time;
  final bool isDone;
  final String uid;

  const TodoListItemModel({
    required this.id,
    required this.text,
    required this.date,
    this.categoryId,
    this.memo,
    this.time,
    required this.isDone,
    required this.uid,
  });

  factory TodoListItemModel.fromMap(Map<String, dynamic> map, String docId) {
    return TodoListItemModel(
      id: docId,
      text: map['text'] ?? '',
      date: map['date'] ?? '',
      categoryId: map['categoryId'],
      memo: map['memo'],
      time: map['time'],
      isDone: map['isDone'] ?? false,
      uid: map['uid'] ?? '',
    );
  }

  bool get hasMemo => (memo?.trim() ?? '').isNotEmpty;
  bool get hasTime => (time?.trim() ?? '').isNotEmpty;
  bool get hasMeta => hasMemo || hasTime;
}
