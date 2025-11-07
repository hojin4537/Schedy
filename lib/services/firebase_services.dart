import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import 'dart:convert';

Future<void> saveTodo(DateTime date, String text, {String? categoryId}) async {
  print('=== saveTodo 호출 ===');
  print('날짜: $date');
  print('텍스트: $text');
  print('카테고리 ID: $categoryId');

  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  print('UID: $uid');
  print('Firestore 인스턴스: $firestore');

  if (uid == null) {
    print('에러: 사용자가 로그인되지 않음');
    throw Exception('사용자가 로그인되지 않았습니다.');
  }

  final todoData = {
    'uid': uid,
    'date': date.toIso8601String(),
    'text': text,
    'isDone': false,
    'createdAt': Timestamp.now(),
    'categoryId': categoryId,
  };

  print('저장할 데이터: $todoData');

  try {
    final docRef = await firestore.collection('todos').add(todoData);
    print('할일 저장 성공! 문서 ID: ${docRef.id}');
  } catch (e) {
    print('할일 저장 실패: $e');
    print('에러 스택: ${StackTrace.current}');
    rethrow;
  }
}

// 자연어 처리용 확장된 할일 저장 메서드
Future<void> saveTodoExtended(
  DateTime date,
  String text, {
  String? categoryId,
  String? time,
  String? memo,
  String? repeat,
}) async {
  print('=== saveTodoExtended 호출 ===');
  print('날짜: $date');
  print('텍스트: $text');
  print('카테고리 ID: $categoryId');
  print('시간: $time');
  print('메모: $memo');
  print('반복: $repeat');

  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  if (uid == null) {
    print('에러: 사용자가 로그인되지 않음');
    throw Exception('사용자가 로그인되지 않았습니다.');
  }

  // 반복 할일인 경우 루틴으로 저장
  if (repeat != null && repeat.isNotEmpty) {
    print('반복 할일 감지: 루틴으로 저장 - $repeat');

    // 반복 타입을 기존 루틴 시스템 형식으로 변환
    String repeatType = _convertToRoutineRepeatType(repeat);

    // 종료일을 1년 후로 설정
    final endDate = DateTime(date.year + 1, date.month, date.day);

    // 카테고리 정보 가져오기
    String? categoryName;
    int? categoryColor;
    if (categoryId != null) {
      try {
        final categoryDoc = await firestore
            .collection('categories')
            .doc(categoryId)
            .get();
        if (categoryDoc.exists) {
          final categoryData = categoryDoc.data()!;
          categoryName = categoryData['name'] as String?;
          categoryColor = categoryData['color'] as int?;
        }
      } catch (e) {
        print('카테고리 정보 가져오기 실패: $e');
      }
    }

    // 기존 루틴 시스템 사용
    await saveRoutine(
      title: text,
      startDate: date.toIso8601String(),
      categoryId: categoryId,
      categoryName: categoryName,
      categoryColor: categoryColor,
      time: time,
      repeatType: repeatType,
      endDate: endDate.toIso8601String(),
      originalRepeatPattern: repeat, // 자연어 원본 패턴 전달
    );

    print('루틴으로 저장 완료');
    return;
  }

  // 단일 할일인 경우 기존 방식으로 저장
  final todoData = {
    'uid': uid,
    'date': date.toIso8601String(),
    'text': text,
    'isDone': false,
    'createdAt': Timestamp.now(),
    'categoryId': categoryId,
  };

  // 추가 필드가 있는 경우에만 추가
  if (time != null && time.isNotEmpty) {
    todoData['time'] = time;
  }
  if (memo != null && memo.isNotEmpty) {
    todoData['memo'] = memo;
  }

  print('저장할 데이터: $todoData');

  try {
    final docRef = await firestore.collection('todos').add(todoData);
    print('확장된 할일 저장 성공! 문서 ID: ${docRef.id}');
  } catch (e) {
    print('확장된 할일 저장 실패: $e');
    print('에러 스택: ${StackTrace.current}');
    rethrow;
  }
}

// 자연어 반복 패턴을 루틴 반복 타입으로 변환
String _convertToRoutineRepeatType(String repeatPattern) {
  if (repeatPattern.contains('매일')) {
    return '매일';
  } else if (repeatPattern.contains('매주')) {
    return '매주';
  } else if (repeatPattern.contains('격주')) {
    return '격주';
  } else if (repeatPattern.contains('매달') || repeatPattern.contains('매월')) {
    return '매달';
  } else if (repeatPattern.contains('매년')) {
    return '매년';
  } else if (repeatPattern.contains('3일마다') || repeatPattern.contains('3일마다')) {
    return '매일'; // 3일마다는 매일로 처리 (기존 시스템 제한)
  } else {
    return '매주'; // 기본값
  }
}

Future<void> savePlan({
  required String title,
  String? memo,
  required DateTime start,
  DateTime? end,
  int? color,
  String? repeat,
  String? categoryId,
  String? categoryName,
  int? categoryColor,
  bool? allDay,
  bool? hasTime,
}) async {
  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  print('=== savePlan 호출 ===');
  print('제목: $title');
  print('시작: $start');
  print('종료: $end');
  print('반복: $repeat');
  print('Repeat setting: $repeat'); // 디버깅용 로그
  print('allDay: $allDay, hasTime: $hasTime');

  if (repeat != null) {
    // 반복 일정인 경우 - 날짜 리스트로 저장
    // end가 null이면 3개월 후까지 생성 (무한 반복을 위한 초기 생성)
    final List<DateTime> dates = _generateRepeatDates(start, end, repeat);
    print('Generated dates count: ${dates.length}'); // 디버깅용 로그

    final data = {
      'uid': uid,
      'title': title,
      'memo': memo ?? '',
      'repeat': repeat,
      'start': start.toIso8601String(),
      'end': end?.toIso8601String(), // null이면 무한 반복
      'isActive': true, // 활성화 상태 추가
      'dates': dates
          .map(
            (date) =>
                DateTime(date.year, date.month, date.day).toIso8601String(),
          )
          .toList(),
      'createdAt': Timestamp.now(),
    };
    if (color != null) {
      data['color'] = color;
    }
    if (categoryId != null) data['categoryId'] = categoryId;
    if (categoryName != null) data['categoryName'] = categoryName;
    if (categoryColor != null) data['categoryColor'] = categoryColor;
    if (allDay != null) data['allDay'] = allDay;
    if (hasTime != null) data['hasTime'] = hasTime;
    await firestore.collection('plans').add(data);
  } else {
    // 단일 일정 저장
    final data = {
      'uid': uid,
      'title': title,
      'memo': memo ?? '',
      'start': start.toIso8601String(),
      'end': end?.toIso8601String(),
      'createdAt': Timestamp.now(),
    };
    if (color != null) {
      data['color'] = color;
    }
    if (categoryId != null) data['categoryId'] = categoryId;
    if (categoryName != null) data['categoryName'] = categoryName;
    if (categoryColor != null) data['categoryColor'] = categoryColor;
    if (allDay != null) data['allDay'] = allDay;
    if (hasTime != null) data['hasTime'] = hasTime;
    print('[savePlan] final write payload (single): ' + data.toString());
    await firestore.collection('plans').add(data);
  }
}

// 반복 일정의 날짜들을 생성하는 함수
List<DateTime> _generateRepeatDates(
  DateTime start,
  DateTime? end,
  String repeat,
) {
  print('Generating dates for repeat: $repeat'); // 디버깅용 로그
  List<DateTime> dates = [];

  // 로컬 시간으로 날짜만 추출 (UTC 변환 없이)
  DateTime currentDate = DateTime(start.year, start.month, start.day);

  print('Start date: $currentDate, End: $end'); // 디버깅용 로그

  // end가 null이면 무한 반복으로 처리
  final isInfinite = end == null;

  // 반복 패턴 파싱
  final repeatPattern = _parseRepeatPattern(repeat);
  print('파싱된 반복 패턴: $repeatPattern'); // 디버깅용 로그

  if (isInfinite) {
    // 무한 반복: 3개월치 일정 생성
    final maxDate = currentDate.add(Duration(days: 90));
    print('무한 반복: $currentDate부터 $maxDate까지 생성');

    while (!currentDate.isAfter(maxDate)) {
      dates.add(currentDate);
      print('Added infinite date: $currentDate'); // 디버깅용 로그

      currentDate = _getNextDate(currentDate, repeatPattern);
    }
  } else {
    // 유한 반복: 지정된 종료일까지
    final endDate = DateTime(end.year, end.month, end.day);
    print('유한 반복: $currentDate부터 $endDate까지 생성');

    while (!currentDate.isAfter(endDate)) {
      dates.add(currentDate);
      print('Added finite date: $currentDate'); // 디버깅용 로그

      currentDate = _getNextDate(currentDate, repeatPattern);
    }
  }

  print('Total dates generated: ${dates.length}'); // 디버깅용 로그
  return dates;
}

/// 반복 패턴을 파싱하여 구조화된 정보로 변환
Map<String, dynamic> _parseRepeatPattern(String repeat) {
  if (repeat.contains('매주')) {
    // 요일 추출
    final weekdays = ['월요일', '화요일', '수요일', '목요일', '금요일', '토요일', '일요일'];
    for (int i = 0; i < weekdays.length; i++) {
      if (repeat.contains(weekdays[i])) {
        return {
          'type': 'weekly',
          'weekday': i + 1, // 1=월요일, 2=화요일, ..., 7=일요일
          'interval': 1, // 매주
        };
      }
    }
    // 요일이 명시되지 않은 경우
    return {'type': 'weekly', 'weekday': null, 'interval': 1};
  } else if (repeat.contains('격주')) {
    return {'type': 'weekly', 'weekday': null, 'interval': 2};
  } else if (repeat.contains('매일')) {
    return {'type': 'daily', 'interval': 1};
  } else if (repeat.contains('매월')) {
    return {'type': 'monthly', 'interval': 1};
  } else if (repeat.contains('매년')) {
    return {'type': 'yearly', 'interval': 1};
  }

  // 기본값: 매일
  return {'type': 'daily', 'interval': 1};
}

/// 다음 날짜를 계산
DateTime _getNextDate(DateTime currentDate, Map<String, dynamic> pattern) {
  switch (pattern['type']) {
    case 'weekly':
      if (pattern['weekday'] != null) {
        // 특정 요일로 이동
        final targetWeekday = pattern['weekday'] as int;
        final currentWeekday = currentDate.weekday;

        if (currentWeekday == targetWeekday) {
          // 현재 날짜가 목표 요일이면 다음 주로 이동
          return currentDate.add(
            Duration(days: 7 * (pattern['interval'] as int)),
          );
        } else {
          // 목표 요일까지 이동
          int daysToAdd = targetWeekday - currentWeekday;
          if (daysToAdd <= 0) daysToAdd += 7;
          return currentDate.add(Duration(days: daysToAdd));
        }
      } else {
        // 요일 무관하게 주 단위로 이동
        return currentDate.add(
          Duration(days: 7 * (pattern['interval'] as int)),
        );
      }

    case 'daily':
      return currentDate.add(Duration(days: pattern['interval'] as int));

    case 'monthly':
      return DateTime(
        currentDate.year,
        currentDate.month + (pattern['interval'] as int),
        currentDate.day,
      );

    case 'yearly':
      return DateTime(
        currentDate.year + (pattern['interval'] as int),
        currentDate.month,
        currentDate.day,
      );

    default:
      return currentDate.add(Duration(days: 1));
  }
}

// 반복 일정 활성화/비활성화 함수
Future<void> togglePlan(String planId, bool isActive) async {
  final firestore = FirebaseFirestore.instance;

  if (isActive) {
    // 활성화: 현재 날짜부터 3개월 후까지 일정 생성
    final planDoc = await firestore.collection('plans').doc(planId).get();
    if (planDoc.exists) {
      final planData = planDoc.data() as Map<String, dynamic>;
      final start = DateTime.parse(planData['start']);
      final repeat = planData['repeat'];

      final endDate = DateTime.now().add(Duration(days: 90));
      final dates = _generateRepeatDates(start, endDate, repeat);

      await firestore.collection('plans').doc(planId).update({
        'isActive': true,
        'dates': dates.map((date) => date.toIso8601String()).toList(),
      });
    }
  } else {
    // 비활성화: 미래 일정들 삭제
    final planDoc = await firestore.collection('plans').doc(planId).get();
    if (planDoc.exists) {
      final planData = planDoc.data() as Map<String, dynamic>;
      final dates = (planData['dates'] as List)
          .map((dateStr) => DateTime.parse(dateStr))
          .toList();

      // 오늘 이후의 날짜들만 남기고 나머지 삭제
      final today = DateTime.now();
      final remainingDates = dates
          .where((date) => !date.isAfter(today))
          .toList();

      await firestore.collection('plans').doc(planId).update({
        'isActive': false,
        'dates': remainingDates.map((date) => date.toIso8601String()).toList(),
      });
    }
  }
}

// 더 많은 반복 일정 생성 함수
Future<void> generateMorePlanDates(String planId) async {
  final firestore = FirebaseFirestore.instance;
  final planDoc = await firestore.collection('plans').doc(planId).get();

  if (planDoc.exists) {
    final planData = planDoc.data() as Map<String, dynamic>;
    final isActive = planData['isActive'] ?? false;

    if (isActive) {
      final dates = (planData['dates'] as List)
          .map((dateStr) => DateTime.parse(dateStr))
          .toList();
      final lastDate = dates.isNotEmpty ? dates.last : DateTime.now();
      final repeat = planData['repeat'];

      // 마지막 날짜부터 3개월 후까지 추가 생성
      final endDate = lastDate.add(Duration(days: 90));
      final newDates = _generateRepeatDates(
        lastDate.add(Duration(days: 1)),
        endDate,
        repeat,
      );

      final allDates = [...dates, ...newDates];

      await firestore.collection('plans').doc(planId).update({
        'dates': allDates.map((date) => date.toIso8601String()).toList(),
      });
    }
  }
}

// 사용자의 모든 할일을 가져오는 함수
Future<Map<DateTime, List<Map<String, dynamic>>>> getUserTodos() async {
  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  print('Getting todos for UID: $uid');

  if (uid == null) {
    print('No user logged in');
    return {};
  }

  try {
    final querySnapshot = await firestore
        .collection('todos')
        .where('uid', isEqualTo: uid)
        .get();

    print('Found ${querySnapshot.docs.length} todos');

    Map<DateTime, List<Map<String, dynamic>>> todosByDate = {};

    for (var doc in querySnapshot.docs) {
      final data = doc.data();
      final date = DateTime.parse(data['date']);
      final dateKey = DateTime(date.year, date.month, date.day);

      if (!todosByDate.containsKey(dateKey)) {
        todosByDate[dateKey] = [];
      }

      todosByDate[dateKey]!.add({
        'id': doc.id,
        'text': data['text'],
        'isDone': data['isDone'],
        'createdAt': data['createdAt'] is Timestamp
            ? (data['createdAt'] as Timestamp).toDate().toIso8601String()
            : data['createdAt'].toString(),
      });
    }

    print('Processed todos: $todosByDate');
    return todosByDate;
  } catch (e) {
    print('Error getting todos: $e');
    return {};
  }
}

// 사용자의 모든 일정을 가져오는 함수
Future<Map<DateTime, List<Map<String, dynamic>>>> getUserPlans() async {
  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  print('Getting plans for UID: $uid');

  if (uid == null) {
    print('No user logged in');
    return {};
  }

  try {
    final querySnapshot = await firestore
        .collection('plans')
        .where('uid', isEqualTo: uid)
        .get();

    print('Found ${querySnapshot.docs.length} plans');

    Map<DateTime, List<Map<String, dynamic>>> plansByDate = {};

    for (var doc in querySnapshot.docs) {
      final data = doc.data();
      final startDate = DateTime.parse(data['start']);
      final dateKey = DateTime(startDate.year, startDate.month, startDate.day);

      if (!plansByDate.containsKey(dateKey)) {
        plansByDate[dateKey] = [];
      }

      plansByDate[dateKey]!.add({
        'id': doc.id,
        'title': data['title'],
        'memo': data['memo'],
        'start': data['start'],
        'end': data['end'],
        'createdAt': data['createdAt'] is Timestamp
            ? (data['createdAt'] as Timestamp).toDate().toIso8601String()
            : data['createdAt'].toString(),
      });
    }

    print('Processed plans: $plansByDate');
    return plansByDate;
  } catch (e) {
    print('Error getting plans: $e');
    return {};
  }
}

// 사용자의 카테고리를 가져오는 함수
Future<List<Map<String, dynamic>>> getUserCategories() async {
  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  if (uid == null) {
    return [];
  }

  try {
    final querySnapshot = await firestore
        .collection('categories')
        .where('uid', isEqualTo: uid)
        .get();

    return querySnapshot.docs.map((doc) {
      final data = doc.data();
      return {
        'id': doc.id,
        'name': data['name'] as String,
        'color': data['color'] as int,
      };
    }).toList();
  } catch (e) {
    print('Error getting categories: $e');
    return [];
  }
}

// 자연어로 파싱된 할일을 저장하는 함수
Future<void> saveParsedTodo({
  required String title,
  required String date,
  String? categoryId,
  String? categoryName,
  int? categoryColor,
  String? time, // 시간 정보 추가
}) async {
  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  if (uid == null) {
    throw Exception('사용자가 로그인되지 않았습니다.');
  }

  try {
    // 일반 할일로 저장
    final todoData = {
      'uid': uid,
      'text': title, // 기존 할일 목록과 호환되도록 text 필드 사용
      'title': title, // 새로운 필드도 함께 저장
      'date': date,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'categoryColor': categoryColor,
      'time': time, // 시간 정보 저장
      'deadline': time,
      'isDone': false, // 기존 필드명 사용
      'completed': false, // 새로운 필드명도 함께 저장
      'createdAt': Timestamp.now(),
    };

    await firestore.collection('todos').add(todoData);
    print('할일이 성공적으로 저장되었습니다.');
  } catch (e) {
    print('할일 저장 중 오류 발생: $e');
    throw Exception('할일 저장에 실패했습니다: $e');
  }
}

// 루틴을 저장하는 함수
Future<void> saveRoutine({
  required String title,
  required String startDate,
  String? categoryId,
  String? categoryName,
  int? categoryColor,
  String? time,
  required String repeatType,
  String? endDate, // 종료일 추가
  String? originalRepeatPattern, // 자연어 원본 패턴 추가
}) async {
  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  if (uid == null) {
    throw Exception('사용자가 로그인되지 않았습니다.');
  }

  try {
    // 요일 정보 추출 및 설정
    List<String>? weekdays;
    Map<String, String>? weekdayTimes;

    if (originalRepeatPattern != null) {
      // 자연어 패턴에서 요일 정보 추출
      if (originalRepeatPattern.contains('요일')) {
        final weekdayMap = {
          '월요일': '월',
          '화요일': '화',
          '수요일': '수',
          '목요일': '목',
          '금요일': '금',
          '토요일': '토',
          '일요일': '일',
        };

        for (final entry in weekdayMap.entries) {
          if (originalRepeatPattern.contains(entry.key)) {
            weekdays = [entry.value];
            break;
          }
        }

        // 요일별 시간 설정 (time이 있으면)
        if (weekdays != null && time != null) {
          weekdayTimes = {};
          for (final weekday in weekdays) {
            weekdayTimes[weekday] = time;
          }
        }
      }
    }

    // 루틴 메타데이터 저장
    final routineData = {
      'uid': uid,
      'title': title,
      'startDate': startDate,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'categoryColor': categoryColor,
      'time': time,
      'repeatType': repeatType,
      'endDate': endDate, // 종료일 저장
      'isActive': true,
      'createdAt': Timestamp.now(),
      // 요일 정보 추가
      'weekdays': weekdays,
      'weekdayTimes': weekdayTimes,
      // 자연어 원본 패턴 저장 (디버깅용)
      'originalRepeatPattern': originalRepeatPattern,
    };

    final routineDoc = await firestore.collection('routines').add(routineData);
    final routineId = routineDoc.id;

    // 시작일부터 3개월간의 반복 할일 생성 (초기 생성)
    final startDateTime = DateTime.parse(startDate);
    final endDateToUse = endDate != null
        ? DateTime.parse(endDate)
        : startDateTime.add(Duration(days: 90)); // 종료일이 있으면 그것을 사용, 없으면 3개월

    final dates = _generateRoutineDates(
      startDateTime,
      endDateToUse,
      repeatType,
      weekdays, // 요일 정보 전달
    );

    // 각 날짜에 할일 생성
    for (final date in dates) {
      final todoData = {
        'uid': uid,
        'text': title,
        'title': title,
        'date': date.toIso8601String(),
        'categoryId': categoryId,
        'categoryName': categoryName,
        'categoryColor': categoryColor,
        'time': time,
        'isDone': false,
        'completed': false,
        'routineId': routineId, // 루틴 ID 연결
        'isRoutine': true,
        'repeatType': repeatType,
        'createdAt': Timestamp.now(),
      };

      await firestore.collection('todos').add(todoData);
    }

    print('루틴이 성공적으로 저장되었습니다. 생성된 할일 수: ${dates.length}');
    print('요일 정보: $weekdays');
    print('요일별 시간: $weekdayTimes');
  } catch (e) {
    print('루틴 저장 중 오류 발생: $e');
    throw Exception('루틴 저장에 실패했습니다: $e');
  }
}

// 루틴 날짜들을 생성하는 함수
List<DateTime> _generateRoutineDates(
  DateTime start,
  DateTime end,
  String repeatType,
  List<String>? weekdays, // 요일 정보 추가
) {
  print('Generating routine dates for repeat: $repeatType');
  print('Weekdays: $weekdays');
  List<DateTime> dates = [];

  DateTime currentDate = DateTime(start.year, start.month, start.day);
  final endDate = DateTime(end.year, end.month, end.day);

  print('Start date: $currentDate, End date: $endDate');

  while (!currentDate.isAfter(endDate)) {
    // 요일이 지정된 경우 해당 요일만 추가
    if (weekdays != null && weekdays.isNotEmpty) {
      final weekdayNames = ['월', '화', '수', '목', '금', '토', '일'];
      final currentWeekday = weekdayNames[currentDate.weekday - 1];

      if (weekdays.contains(currentWeekday)) {
        dates.add(currentDate);
        print('Added weekday routine date: $currentDate ($currentWeekday)');
      }
    } else {
      // 요일이 지정되지 않은 경우 모든 날짜 추가
      dates.add(currentDate);
      print('Added routine date: $currentDate');
    }

    switch (repeatType) {
      case "매일":
        currentDate = currentDate.add(Duration(days: 1));
        break;
      case "매주":
        currentDate = currentDate.add(Duration(days: 7));
        break;
      case "격주":
        currentDate = currentDate.add(Duration(days: 14));
        break;
      case "매달":
        currentDate = DateTime(
          currentDate.year,
          currentDate.month + 1,
          currentDate.day,
        );
        break;
      case "매년":
        currentDate = DateTime(
          currentDate.year + 1,
          currentDate.month,
          currentDate.day,
        );
        break;
      default:
        currentDate = currentDate.add(Duration(days: 1));
        break;
    }
  }

  print('Total routine dates generated: ${dates.length}');
  return dates;
}

// 루틴을 활성화/비활성화하는 함수
Future<void> toggleRoutine(String routineId, bool isActive) async {
  final firestore = FirebaseFirestore.instance;

  try {
    await firestore.collection('routines').doc(routineId).update({
      'isActive': isActive,
    });

    if (!isActive) {
      // 루틴을 비활성화할 때 미래의 모든 루틴 할일 삭제
      final now = DateTime.now();
      final querySnapshot = await firestore
          .collection('todos')
          .where('routineId', isEqualTo: routineId)
          .where(
            'date',
            isGreaterThanOrEqualTo: now.toIso8601String().substring(0, 10),
          )
          .get();

      for (var doc in querySnapshot.docs) {
        await doc.reference.delete();
      }
    }

    print('루틴 상태가 변경되었습니다: isActive = $isActive');
  } catch (e) {
    print('루틴 상태 변경 중 오류 발생: $e');
    throw Exception('루틴 상태 변경에 실패했습니다: $e');
  }
}

// 루틴 할일을 추가로 생성하는 함수 (필요할 때 호출)
Future<void> generateMoreRoutineTodos(String routineId) async {
  final firestore = FirebaseFirestore.instance;

  try {
    // 루틴 정보 가져오기
    final routineDoc = await firestore
        .collection('routines')
        .doc(routineId)
        .get();
    if (!routineDoc.exists) {
      throw Exception('루틴을 찾을 수 없습니다.');
    }

    final routineData = routineDoc.data()!;
    final startDate = DateTime.parse(routineData['startDate']);
    final repeatType = routineData['repeatType'];
    final uid = routineData['uid'];

    // 가장 최근 루틴 할일의 날짜 찾기
    final latestTodoQuery = await firestore
        .collection('todos')
        .where('routineId', isEqualTo: routineId)
        .orderBy('date', descending: true)
        .limit(1)
        .get();

    DateTime lastDate;
    if (latestTodoQuery.docs.isNotEmpty) {
      lastDate = DateTime.parse(latestTodoQuery.docs.first.data()['date']);
    } else {
      lastDate = startDate;
    }

    // 3개월 후까지 추가 할일 생성
    final endDate = lastDate.add(Duration(days: 90));
    final dates = _generateRoutineDates(
      lastDate.add(Duration(days: 1)),
      endDate,
      repeatType,
      routineData['weekdays'] as List<String>?, // 요일 정보 전달
    );

    // 각 날짜에 할일 생성
    for (final date in dates) {
      final todoData = {
        'uid': uid,
        'text': routineData['title'],
        'title': routineData['title'],
        'date': date.toIso8601String(),
        'categoryId': routineData['categoryId'],
        'categoryName': routineData['categoryName'],
        'categoryColor': routineData['categoryColor'],
        'time': routineData['time'],
        'isDone': false,
        'completed': false,
        'routineId': routineId,
        'isRoutine': true,
        'repeatType': repeatType,
        'createdAt': Timestamp.now(),
      };

      await firestore.collection('todos').add(todoData);
    }

    print('추가 루틴 할일이 생성되었습니다: ${dates.length}개');
  } catch (e) {
    print('추가 루틴 할일 생성 중 오류 발생: $e');
    throw Exception('추가 루틴 할일 생성에 실패했습니다: $e');
  }
}

// 캘린더 이미지 저장 (Firestore에 Base64로 저장)
Future<String> saveCalendarImage(DateTime date, File imageFile) async {
  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  if (uid == null) {
    throw Exception('사용자가 로그인되지 않았습니다.');
  }

  try {
    print('이미지를 Base64로 인코딩 시작');

    // 이미지 파일을 Base64로 인코딩
    final bytes = await imageFile.readAsBytes();
    final base64String = base64Encode(bytes);
    print('Base64 인코딩 완료: ${base64String.length} characters');

    // Firestore에 이미지 데이터 저장
    await firestore
        .collection('calendar_images')
        .doc('${uid}_${date.year}_${date.month.toString().padLeft(2, '0')}')
        .set({
          'uid': uid,
          'date': '${date.year}_${date.month.toString().padLeft(2, '0')}',
          'imageData': base64String,
          'imageType': 'base64',
          'uploadedAt': Timestamp.now(),
        });

    print('Firestore에 이미지 저장 완료');

    // Base64 문자열을 반환 (URL 대신)
    return base64String;
  } catch (e) {
    print('캘린더 이미지 저장 실패: $e');
    throw Exception('캘린더 이미지 저장에 실패했습니다: $e');
  }
}

// 캘린더 이미지 로드 (Base64 데이터 반환)
Future<String?> getCalendarImage(DateTime date) async {
  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  if (uid == null) {
    return null;
  }

  try {
    final doc = await firestore
        .collection('calendar_images')
        .doc('${uid}_${date.year}_${date.month.toString().padLeft(2, '0')}')
        .get();

    if (doc.exists) {
      final imageData = doc.data()?['imageData'];
      if (imageData != null) {
        print('Base64 이미지 데이터 로드 성공: ${imageData.length} characters');
        return imageData;
      }
    }
    print('저장된 이미지 데이터 없음');
    return null;
  } catch (e) {
    print('캘린더 이미지 로드 실패: $e');
    return null;
  }
}

// 캘린더 이미지 삭제 (Base64 데이터 삭제)
Future<void> deleteCalendarImage(DateTime date) async {
  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  if (uid == null) {
    throw Exception('사용자가 로그인되지 않았습니다.');
  }

  try {
    // Firestore에서 이미지 데이터 삭제
    await firestore
        .collection('calendar_images')
        .doc('${uid}_${date.year}_${date.month.toString().padLeft(2, '0')}')
        .delete();

    print('캘린더 이미지 삭제 성공');
  } catch (e) {
    print('캘린더 이미지 삭제 실패: $e');
  }
}
