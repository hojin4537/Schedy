/// 할일 메모 정보를 담는 모델
class TodoMemoInfoModel {
  final String? id;
  final String? memo;
  final bool isRoutine;
  final String? routineId;

  const TodoMemoInfoModel({
    this.id,
    this.memo,
    this.isRoutine = false,
    this.routineId,
  });

  factory TodoMemoInfoModel.fromMap(
    Map<String, dynamic> map, {
    String? idFallback,
  }) {
    return TodoMemoInfoModel(
      id: map['id'] ?? idFallback,
      memo: map['memo'],
      isRoutine: map['isRoutine'] == true,
      routineId: map['routineId'],
    );
  }

  bool get isRoutineTodo => isRoutine && routineId != null;
}
