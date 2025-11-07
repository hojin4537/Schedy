import 'package:flutter/material.dart';
import '../../services/firebase_services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TodoViewModel extends ChangeNotifier {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _selectedCategoryId;
  Color? _selectedCategoryColor;

  // Getters
  DateTime get focusedDay => _focusedDay;
  DateTime? get selectedDay => _selectedDay;
  String? get selectedCategoryId => _selectedCategoryId;
  Color? get selectedCategoryColor => _selectedCategoryColor;

  // 초기화
  TodoViewModel() {
    _selectedDay = DateTime.now();
    _selectedCategoryId = null;
    _selectedCategoryColor = const Color(4288585374);
  }

  // 저장된 이미지 로드 (private)
  Future<void> _loadSavedImage() async {
    try {
      final imageUrl = await getCalendarImage(_focusedDay);
      if (imageUrl != null) {
        print('저장된 이미지 로드 성공: $imageUrl');
        notifyListeners();
      } else {
        print('저장된 이미지 없음');
        notifyListeners();
      }
    } catch (e) {
      print('저장된 이미지 로드 실패: $e');
      notifyListeners();
    }
  }

  // 저장된 이미지 로드 (public)
  Future<void> loadSavedImage() async {
    await _loadSavedImage();
  }

  // 날짜 선택
  void selectDay(DateTime date) {
    _selectedDay = date;
    notifyListeners();
  }

  // 월 변경
  void changeMonth(DateTime date) {
    _focusedDay = date;
    notifyListeners();
  }

  // 카테고리 선택
  void selectCategory(String? categoryId, Color? categoryColor) {
    _selectedCategoryId = categoryId;
    _selectedCategoryColor = categoryColor;
    notifyListeners();
  }

  // 할일 추가
  Future<void> addTodo(
    String text,
    String? categoryId,
    DateTime date, {
    String? deadline,
  }) async {
    try {
      await addTodoWithCategory(
        text,
        categoryId,
        date,
        deadline: deadline,
      );
      notifyListeners();
    } catch (e) {
      print('할일 추가 실패: $e');
      rethrow;
    }
  }

  // 카테고리와 함께 할일 추가
  Future<void> addTodoWithCategory(
    String text,
    String? categoryId,
    DateTime date, {
    String? deadline,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('사용자가 로그인되지 않았습니다');

      await FirebaseFirestore.instance.collection('todos').add({
        'text': text,
        'categoryId': categoryId,
        'date': date.toIso8601String(),
        'isDone': false,
        'createdAt': FieldValue.serverTimestamp(),
        // 스트림/쿼리와 일치하도록 'uid' 필드 사용
        'uid': user.uid,
        'deadline': deadline,
        'time': deadline,
      });
    } catch (e) {
      print('할일 추가 실패: $e');
      rethrow;
    }
  }

  // 할일 완료 상태 토글
  Future<void> toggleTodo(String docId, bool isDone) async {
    try {
      await FirebaseFirestore.instance.collection('todos').doc(docId).update({
        'isDone': isDone,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      notifyListeners();
    } catch (e) {
      print('할일 상태 변경 실패: $e');
      rethrow;
    }
  }

  // 할일 삭제
  Future<void> deleteTodo(String docId) async {
    try {
      await FirebaseFirestore.instance.collection('todos').doc(docId).delete();
      notifyListeners();
    } catch (e) {
      print('할일 삭제 실패: $e');
      rethrow;
    }
  }

  // 할일 수정
  Future<void> updateTodo(String docId, String text, String? categoryId) async {
    try {
      await FirebaseFirestore.instance.collection('todos').doc(docId).update({
        'text': text,
        'categoryId': categoryId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      notifyListeners();
    } catch (e) {
      print('할일 수정 실패: $e');
      rethrow;
    }
  }

  // 할일 목록 조회
  Stream<QuerySnapshot> getTodos(DateTime date) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Stream.empty();
    }

    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    return FirebaseFirestore.instance
        .collection('todos')
        .where('userId', isEqualTo: user.uid)
        .where('date', isGreaterThanOrEqualTo: startOfDay.toIso8601String())
        .where('date', isLessThan: endOfDay.toIso8601String())
        .orderBy('date')
        .snapshots();
  }

  // 카테고리별 할일 목록 조회
  Stream<QuerySnapshot> getTodosByCategory(DateTime date, String? categoryId) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Stream.empty();
    }

    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    Query query = FirebaseFirestore.instance
        .collection('todos')
        .where('userId', isEqualTo: user.uid)
        .where('date', isGreaterThanOrEqualTo: startOfDay.toIso8601String())
        .where('date', isLessThan: endOfDay.toIso8601String());

    if (categoryId != null) {
      query = query.where('categoryId', isEqualTo: categoryId);
    }

    return query.orderBy('date').snapshots();
  }

  // 할일 통계 조회
  Future<Map<String, int>> getTodoStats(DateTime date) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return {'total': 0, 'completed': 0, 'pending': 0};

      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await FirebaseFirestore.instance
          .collection('todos')
          .where('userId', isEqualTo: user.uid)
          .where('date', isGreaterThanOrEqualTo: startOfDay.toIso8601String())
          .where('date', isLessThan: endOfDay.toIso8601String())
          .get();

      int total = snapshot.docs.length;
      int completed = snapshot.docs
          .where((doc) => doc.data()['isDone'] == true)
          .length;
      int pending = total - completed;

      return {'total': total, 'completed': completed, 'pending': pending};
    } catch (e) {
      print('할일 통계 조회 실패: $e');
      return {'total': 0, 'completed': 0, 'pending': 0};
    }
  }

  @override
  void dispose() {
    super.dispose();
  }
}
