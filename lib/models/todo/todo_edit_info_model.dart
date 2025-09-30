/// 할일 편집에 필요한 핵심 정보 모델
class TodoEditInfoModel {
  final String? id;
  final String text;
  final bool isRoutine;
  final String? routineId;
  final String? categoryId;
  final String? categoryName;
  final int? categoryColor;

  const TodoEditInfoModel({
    this.id,
    required this.text,
    this.isRoutine = false,
    this.routineId,
    this.categoryId,
    this.categoryName,
    this.categoryColor,
  });

  factory TodoEditInfoModel.fromMap(
    Map<String, dynamic> map, {
    String? idFallback,
  }) {
    return TodoEditInfoModel(
      id: map['id'] ?? idFallback,
      text: map['text'] ?? '',
      isRoutine: map['isRoutine'] == true,
      routineId: map['routineId'],
      categoryId: map['categoryId'],
      categoryName: map['categoryName'],
      categoryColor: map['categoryColor'],
    );
  }

  bool get isRoutineTodo => isRoutine && routineId != null;
}
