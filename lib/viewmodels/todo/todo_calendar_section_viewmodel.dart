import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TodoCalendarSectionViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 해당 날짜의 카테고리별 할일 개수와 완료 상태 스트림
  Stream<Map<String, dynamic>> getCategoryColorsAndCompletionStream(
    DateTime date,
  ) {
    final dateString = _formatDateToString(date);

    return _firestore
        .collection('todos')
        .where('uid', isEqualTo: _auth.currentUser?.uid)
        .snapshots()
        .asyncMap((todosSnapshot) async {
          if (todosSnapshot.docs.isEmpty) return {};

          final todos = todosSnapshot.docs;
          final dateTodos = _filterTodosByDate(todos, dateString);

          if (dateTodos.isEmpty) return {};

          final categoryIds = _extractCategoryIds(dateTodos);
          final categoryColors = await _getCategoryColors(categoryIds);

          final result = _buildCategoryResult(categoryIds, categoryColors);
          result['_allCompleted'] = _areAllTodosCompleted(dateTodos);
          result['_remainingCount'] = _countRemainingTodos(dateTodos);

          return result;
        });
  }

  // 날짜를 문자열로 변환하는 헬퍼 메서드
  String _formatDateToString(DateTime date) {
    return date.toIso8601String().substring(0, 10);
  }

  // 해당 날짜의 할일들만 필터링
  List<QueryDocumentSnapshot> _filterTodosByDate(
    List<QueryDocumentSnapshot> todos,
    String targetDate,
  ) {
    return todos.where((doc) {
      final todo = doc.data() as Map<String, dynamic>;
      final raw = todo['date'];
      if (raw == null) return false;

      final todoDateStr = _convertDateToString(raw);
      return todoDateStr.startsWith(targetDate);
    }).toList();
  }

  // 날짜 데이터를 문자열로 변환
  String _convertDateToString(dynamic raw) {
    if (raw is String) {
      return raw;
    } else if (raw is Timestamp) {
      return raw.toDate().toIso8601String();
    } else {
      return raw.toString();
    }
  }

  // 할일에서 카테고리 ID 추출
  Set<String> _extractCategoryIds(List<QueryDocumentSnapshot> dateTodos) {
    final categoryIds = <String>{};

    for (final doc in dateTodos) {
      final todo = doc.data() as Map<String, dynamic>;
      final categoryId = todo['categoryId'] as String?;

      if (categoryId != null) {
        categoryIds.add(categoryId);
      } else {
        categoryIds.add('general');
      }
    }

    return categoryIds;
  }

  // 카테고리 색상 정보 가져오기
  Future<Map<String, Color>> _getCategoryColors(Set<String> categoryIds) async {
    final categoryColors = <String, Color>{};

    try {
      final categoriesSnapshot = await _firestore
          .collection('categories')
          .where('uid', isEqualTo: _auth.currentUser?.uid)
          .get();

      for (final doc in categoriesSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final categoryId = doc.id;
        final colorValue = data['color'] as int?;
        if (colorValue != null) {
          categoryColors[categoryId] = Color(colorValue);
        }
      }
    } catch (e) {
      print('카테고리 색상 가져오기 오류: $e');
    }

    // 일반 카테고리 고정 색상 추가
    categoryColors['general'] = const Color(4288585374);

    return categoryColors;
  }

  // 카테고리 결과 구성 (최대 5개, 순서 조정)
  Map<String, dynamic> _buildCategoryResult(
    Set<String> categoryIds,
    Map<String, Color> categoryColors,
  ) {
    final result = <String, dynamic>{};
    int count = 0;

    // 일반 카테고리를 먼저 추가
    if (categoryIds.contains('general') && count < 5) {
      result['general'] = categoryColors['general']!;
      count++;
    }

    // 그 다음에 다른 카테고리들 추가
    for (final categoryId in categoryIds) {
      if (count >= 5) break;
      if (categoryId != 'general' && categoryColors.containsKey(categoryId)) {
        result[categoryId] = categoryColors[categoryId]!;
        count++;
      }
    }

    return result;
  }

  // 해당 날짜의 모든 할일이 완료되었는지 확인
  bool _areAllTodosCompleted(List<QueryDocumentSnapshot> dateTodos) {
    if (dateTodos.isEmpty) return false;

    return dateTodos.every((doc) {
      final todo = doc.data() as Map<String, dynamic>;

      // 실제 사용되는 필드들 확인
      final isDone = todo['isDone'];
      final completed = todo['completed'];

      // isDone 또는 completed가 true인 경우만 완료로 처리
      bool isCompleted = false;

      if (isDone == true || completed == true) {
        isCompleted = true;
      }

      return isCompleted;
    });
  }

  int _countRemainingTodos(List<QueryDocumentSnapshot> dateTodos) {
    int remaining = 0;
    for (final doc in dateTodos) {
      final todo = doc.data() as Map<String, dynamic>;
      final isDone = todo['isDone'] == true;
      final completed = todo['completed'] == true;
      if (!(isDone || completed)) remaining++;
    }
    return remaining;
  }

  // 해당 날짜의 완료 상태만 스트림 (취소선용)
  Stream<bool> getCompletionStatusStream(DateTime date) {
    final dateString = _formatDateToString(date);

    return _firestore
        .collection('todos')
        .where('uid', isEqualTo: _auth.currentUser?.uid)
        .snapshots()
        .map((todosSnapshot) {
          if (todosSnapshot.docs.isEmpty) return false;

          final todos = todosSnapshot.docs;
          final dateTodos = _filterTodosByDate(todos, dateString);

          return _areAllTodosCompleted(dateTodos);
        });
  }

  // 할일이 있는 날짜들 스트림 (캘린더 전체용)
  Stream<Set<String>> getDatesWithTodosStream() {
    return _firestore
        .collection('todos')
        .where('uid', isEqualTo: _auth.currentUser?.uid)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return <String>{};

          final dates = <String>{};
          for (final doc in snapshot.docs) {
            final todo = doc.data() as Map<String, dynamic>;
            final raw = todo['date'];
            if (raw == null) continue;

            final todoDateStr = _convertDateToString(raw);
            final prefix = todoDateStr.length >= 10
                ? todoDateStr.substring(0, 10)
                : todoDateStr;
            dates.add(prefix);
          }

          return dates;
        });
  }

  // 현재 월의 날짜별 점 색상 스트림: {'yyyy-MM-dd': [Color, ...]}
  Stream<Map<String, List<Color>>> getMonthDotColorsStream(DateTime month) {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value(<String, List<Color>>{});
    }

    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 1);

    final todosQuery = _firestore
        .collection('todos')
        .where('uid', isEqualTo: user.uid)
        .where('date', isGreaterThanOrEqualTo: startOfMonth.toIso8601String())
        .where('date', isLessThan: endOfMonth.toIso8601String());

    return todosQuery.snapshots().asyncMap((snapshot) async {
      if (snapshot.docs.isEmpty) return <String, List<Color>>{};

      // 카테고리 색상 맵 로드
      final categoriesSnapshot = await _firestore
          .collection('categories')
          .where('uid', isEqualTo: user.uid)
          .get();
      final Map<String, Color> categoryIdToColor = {};
      for (final doc in categoriesSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final colorValue = data['color'] as int?;
        if (colorValue != null) {
          categoryIdToColor[doc.id] = Color(colorValue);
        }
      }
      // 일반 카테고리 기본색
      categoryIdToColor['general'] = const Color(4288585374);

      // 날짜별 색상 수집 (완료되지 않은 항목만)
      final Map<String, Set<Color>> temp = {};
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final bool isCompleted =
            data['isDone'] == true || data['completed'] == true;
        if (isCompleted) continue;
        final rawDate = data['date'];
        if (rawDate == null) continue;
        final iso = rawDate is String
            ? rawDate
            : (rawDate is Timestamp
                  ? rawDate.toDate().toIso8601String()
                  : rawDate.toString());
        if (iso.length < 10) continue;
        final ymd = iso.substring(0, 10);

        final categoryId = (data['categoryId'] as String?) ?? 'general';
        final color = categoryIdToColor[categoryId];
        if (color == null) continue;
        temp.putIfAbsent(ymd, () => <Color>{});
        if (temp[ymd]!.length < 5) {
          temp[ymd]!.add(color);
        }
      }

      // Set -> List로 변환하고 최대 3개 점으로 제한
      final Map<String, List<Color>> result = {};
      temp.forEach((k, v) {
        result[k] = v.take(3).toList();
      });
      return result;
    });
  }

  // 날짜 생성 헬퍼 메서드
  DateTime createDateFromDay(int day, DateTime focusedDay) {
    return DateTime(focusedDay.year, focusedDay.month, day);
  }

  // 선택된 날짜인지 확인하는 헬퍼 메서드
  bool isDateSelected(int day, DateTime focusedDay, DateTime? selectedDay) {
    if (selectedDay == null) return false;

    return selectedDay.day == day &&
        selectedDay.month == focusedDay.month &&
        selectedDay.year == focusedDay.year;
  }

  // Todo 인디케이터용 카테고리 색상만 추출
  Map<String, Color> extractCategoryColors(Map<String, dynamic> data) {
    final categoryColors = <String, Color>{};

    data.forEach((key, value) {
      if (key != '_allCompleted') {
        if (value is Color) {
          categoryColors[key] = value;
        } else if (value is int) {
          // int 값인 경우 Color로 변환
          categoryColors[key] = Color(value);
        }
      }
    });

    return categoryColors;
  }
}
