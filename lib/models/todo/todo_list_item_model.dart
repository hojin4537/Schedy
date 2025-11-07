/// 할일 목록 아이템의 데이터를 담는 모델
class TodoListItemModel {
  final String id;
  final String text;
  final String date;
  final String? categoryId;
  final String? memo;
  final String? deadline;
  final bool isDone;
  final String uid;
  final double? manualOrder;
  final DateTime? createdAt;
  final bool manualOrderLocked;

  const TodoListItemModel({
    required this.id,
    required this.text,
    required this.date,
    this.categoryId,
    this.memo,
    this.deadline,
    required this.isDone,
    required this.uid,
    this.manualOrder,
    this.createdAt,
    this.manualOrderLocked = false,
  });

  factory TodoListItemModel.fromMap(Map<String, dynamic> map, String docId) {
    return TodoListItemModel(
      id: docId,
      text: map['text'] ?? '',
      date: map['date'] ?? '',
      categoryId: map['categoryId'],
      memo: map['memo'],
      deadline: _parseDeadline(map),
      isDone: map['isDone'] ?? false,
      uid: map['uid'] ?? '',
      manualOrder: _parseManualOrder(map['manualOrder']),
      createdAt: _parseDateTime(map['createdAt']),
      manualOrderLocked: _parseManualOrderLocked(map['manualOrderLocked']),
    );
  }

  bool get hasMemo => (memo?.trim() ?? '').isNotEmpty;
  bool get hasDeadline => (deadline?.trim() ?? '').isNotEmpty;
  bool get hasMeta => hasMemo || hasDeadline;

  TodoListItemModel copyWith({
    double? manualOrder,
    bool? manualOrderLocked,
    String? deadline,
  }) {
    return TodoListItemModel(
      id: id,
      text: text,
      date: date,
      categoryId: categoryId,
      memo: memo,
      deadline: deadline ?? this.deadline,
      isDone: isDone,
      uid: uid,
      manualOrder: manualOrder ?? this.manualOrder,
      createdAt: createdAt,
      manualOrderLocked: manualOrderLocked ?? this.manualOrderLocked,
    );
  }

  static double? _parseManualOrder(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value);
    }
    try {
      if (value.toString().contains('Timestamp')) {
        final dynamic date = value.toDate();
        if (date is DateTime) {
          return date;
        }
      }
    } catch (_) {}
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }

  static bool _parseManualOrderLocked(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is String) {
      final lower = value.toLowerCase();
      if (lower == 'true') return true;
      if (lower == 'false') return false;
    }
    return false;
  }

  static String? _parseDeadline(Map<String, dynamic> map) {
    final dynamic deadline = map['deadline'] ?? map['time'];
    if (deadline == null) return null;
    if (deadline is String) {
      return deadline.trim().isEmpty ? null : deadline;
    }
    return null;
  }
}
