import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_auth/firebase_auth.dart';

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

  if (isInfinite) {
    // 무한 반복: 3개월치 일정 생성
    final maxDate = currentDate.add(Duration(days: 90));
    print('무한 반복: $currentDate부터 $maxDate까지 생성');

    while (!currentDate.isAfter(maxDate)) {
      dates.add(currentDate);
      print('Added infinite date: $currentDate'); // 디버깅용 로그

      switch (repeat) {
        case "매주":
          currentDate = currentDate.add(Duration(days: 7));
          break;
        case "격주":
          currentDate = currentDate.add(Duration(days: 14));
          break;
        case "매월":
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
  } else {
    // 유한 반복: 지정된 종료일까지
    final endDate = DateTime(end.year, end.month, end.day);
    print('유한 반복: $currentDate부터 $endDate까지 생성');

    while (!currentDate.isAfter(endDate)) {
      dates.add(currentDate);
      print('Added finite date: $currentDate'); // 디버깅용 로그

      switch (repeat) {
        case "매주":
          currentDate = currentDate.add(Duration(days: 7));
          break;
        case "격주":
          currentDate = currentDate.add(Duration(days: 14));
          break;
        case "매월":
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
  }

  print('Total dates generated: ${dates.length}'); // 디버깅용 로그
  return dates;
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
}) async {
  final firestore = FirebaseFirestore.instance;
  final uid = FirebaseAuth.instance.currentUser?.uid;

  if (uid == null) {
    throw Exception('사용자가 로그인되지 않았습니다.');
  }

  try {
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
) {
  print('Generating routine dates for repeat: $repeatType');
  List<DateTime> dates = [];

  DateTime currentDate = DateTime(start.year, start.month, start.day);
  final endDate = DateTime(end.year, end.month, end.day);

  print('Start date: $currentDate, End date: $endDate');

  while (!currentDate.isAfter(endDate)) {
    dates.add(currentDate);
    print('Added routine date: $currentDate');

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
