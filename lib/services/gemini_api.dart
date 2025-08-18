import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'firebase_services.dart';
// import 'package:shared_preferences/shared_preferences.dart';

String encodeTodos(Map<DateTime, dynamic> todosByDate) {
  final converted = todosByDate.map(
    (key, value) => MapEntry(key.toIso8601String(), value),
  );
  return jsonEncode(converted);
}

String encodeEvents(Map<DateTime, dynamic> events) {
  final converted = events.map(
    (key, value) => MapEntry(key.toIso8601String(), value),
  );
  return jsonEncode(converted);
}

Future<String> askGemini(
  String question,
  String todosJson,
  String eventsJson,
) async {
  print('=== askGemini 시작 ===');
  print('질문: $question');
  print('todosJson 길이: ${todosJson.length}');
  print('eventsJson 길이: ${eventsJson.length}');

  try {
    final model = GenerativeModel(
      model: 'gemini-1.5-pro',
      apiKey: 'AIzaSyA3lJro5qZzxjbldV2WboJM4qvZjcr63C8',
    );
    print('GenerativeModel 생성 완료');

    final content = [
      Content.text(
        '아래는 내 할일 데이터야: $todosJson.\n'
        '아래는 내 일정 데이터야: $eventsJson.\n'
        '사용자 질문: $question\n'
        '이 데이터를 참고해서 답변해줘.',
      ),
    ];
    print('Content 생성 완료');

    print('Gemini API 호출 시작...');
    final response = await model.generateContent(content);
    print('Gemini API 응답 받음');
    print('응답 텍스트: "${response.text}"');

    final result = response.text ?? '응답 없음';
    print('최종 반환값: "$result"');
    return result;
  } catch (e) {
    print('askGemini에서 오류 발생: $e');
    print('오류 타입: ${e.runtimeType}');
    return '응답 없음';
  }
}

// Firebase에서 사용자 데이터를 가져와서 Gemini API를 호출하는 함수
Future<String> askGeminiWithUserData(String question) async {
  try {
    print('Starting askGeminiWithUserData with question: $question');

    // Firebase에서 사용자의 할일과 일정 데이터를 가져옴
    final todosByDate = await getUserTodos();
    final plansByDate = await getUserPlans();

    print('Retrieved todos: ${todosByDate.length} dates');
    print('Retrieved plans: ${plansByDate.length} dates');

    // 데이터를 JSON으로 인코딩
    final todosJson = encodeTodos(todosByDate);
    final eventsJson = encodeEvents(plansByDate);

    print('Todos JSON length: ${todosJson.length}');
    print('Events JSON length: ${eventsJson.length}');

    // Gemini API 호출
    final response = await askGemini(question, todosJson, eventsJson);
    print('Gemini response received');

    return response;
  } catch (e) {
    print('Error in askGeminiWithUserData: $e');
    return '죄송합니다. 데이터를 가져오는 중 오류가 발생했습니다: $e';
  }
}

Future<Map<String, dynamic>?> parseTodoWithGemini(String input) async {
  print('=== parseTodoWithGemini 시작 ===');
  print('입력 텍스트: "$input"');

  // 현재 날짜 계산
  final now = DateTime.now();
  final today =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  final tomorrow =
      '${now.add(Duration(days: 1)).year}-${now.add(Duration(days: 1)).month.toString().padLeft(2, '0')}-${now.add(Duration(days: 1)).day.toString().padLeft(2, '0')}';

  print('오늘 날짜: $today');
  print('내일 날짜: $tomorrow');

  // 사용자의 카테고리를 가져옴
  final categories = await getUserCategories();
  print('가져온 카테고리: $categories');

  String categoryPrompt = '';
  if (categories.isNotEmpty) {
    categoryPrompt = '사용자의 카테고리 목록:\n';
    for (final category in categories) {
      categoryPrompt += '- ${category['name']}\n';
    }
    categoryPrompt += '\n위 카테고리 중에서 가장 적절한 것을 선택해주세요.';
  } else {
    categoryPrompt = '카테고리가 없으므로 "기타"로 설정해주세요.';
  }

  final prompt =
      '''
오늘은 $today 입니다.
아래 문장에서 날짜, 시간, 카테고리를 추출하고, 나머지 내용은 요약해서 JSON으로 반환해줘.

$categoryPrompt

**예시:**
"내일 오후 5시 강남역에서 현균이 과외"
{
  "date": "$tomorrow",
  "time": "17:00",
  "category": "공부",
  "summary": "오후 5시 강남역에서 현균이 과외"
}

"오늘 저녁 8시에 운동하기"
{
  "date": "$today",
  "time": "20:00",
  "category": "운동",
  "summary": "오늘 저녁 8시에 운동하기"
}

"다음 주 월요일 오전 9시 회의"
{
  "date": "다음 주 월요일 날짜 (YYYY-MM-DD 형식)",
  "time": "09:00",
  "category": "업무",
  "summary": "다음 주 월요일 오전 9시 회의"
}

문장: "$input"
반드시 JSON만 반환해줘. 날짜가 명확하지 않으면 오늘 날짜($today)를 사용해줘. 시간이 명확하지 않으면 null을 사용해줘. 카테고리는 위에서 제공한 목록 중에서 선택해주세요.
''';

  print('프롬프트 전송: $prompt');

  try {
    print('askGemini 호출 시작...');
    final response = await askGemini(prompt, '', '');
    print('askGemini 응답 받음: "$response"');

    if (response.isEmpty || response == '응답 없음') {
      print('응답이 비어있거나 "응답 없음"');
      return null;
    }

    // 코드 블록 마커 제거
    String cleanResponse = response.trim();
    if (cleanResponse.startsWith('```json')) {
      cleanResponse = cleanResponse.substring(7); // '```json' 제거
    }
    if (cleanResponse.startsWith('```')) {
      cleanResponse = cleanResponse.substring(3); // '```' 제거
    }
    if (cleanResponse.endsWith('```')) {
      cleanResponse = cleanResponse.substring(
        0,
        cleanResponse.length - 3,
      ); // 끝의 '```' 제거
    }
    cleanResponse = cleanResponse.trim();

    print('정리된 응답: "$cleanResponse"');

    print('JSON 파싱 시도...');
    final result = jsonDecode(cleanResponse);
    print('JSON 파싱 성공: $result');

    return result;
  } catch (e) {
    print('오류 발생: $e');
    print('오류 타입: ${e.runtimeType}');
    return null;
  }
}

// 일정을 자연어로 파싱하는 함수
Future<Map<String, dynamic>?> parsePlanWithGemini(String input) async {
  print('=== parsePlanWithGemini 시작 ===');
  print('입력 텍스트: "$input"');

  // 현재 날짜 계산
  final now = DateTime.now();
  final today =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  final tomorrow =
      '${now.add(Duration(days: 1)).year}-${now.add(Duration(days: 1)).month.toString().padLeft(2, '0')}-${now.add(Duration(days: 1)).day.toString().padLeft(2, '0')}';

  print('오늘 날짜: $today');
  print('내일 날짜: $tomorrow');

  final prompt =
      '''
오늘은 $today 입니다.
아래 문장에서 일정 정보를 추출하고 JSON으로 반환해줘.

**일정 인식 규칙:**
- 제목: 일정의 주요 내용을 요약해서 제목으로 설정
- 시작일: 명시된 날짜 또는 오늘 날짜
- 종료일: 기간이 명시되면 계산, 없으면 시작일과 동일
- 시간: 명시된 시간이 있으면 사용, 없으면 "00:00"
- 반복: "매주", "매일", "격주", "매달", "매년" 등의 키워드가 있으면 반복으로 분류
- 메모: 자연어 입력 시에는 null로 설정

**시간 처리:**
- 시간이 명시되지 않으면 "00:00"으로 설정
- 시작 시간과 종료 시간이 같으면 하루 종일 일정으로 처리

**반복 처리:**
- 반복 키워드가 있으면 "repeat" 필드에 반복 타입 저장
- 반복이 없으면 "repeat": null
- 반복 일정에서 종료일이 명시되지 않으면 "end": null (무한 반복)
- 무한 반복은 초기에 3개월치 일정을 생성하고 필요시 추가 생성

**예시:**
"내일 오후 3시부터 5시까지 회의"
{
  "title": "회의",
  "start": "$tomorrow",
  "end": "$tomorrow",
  "startTime": "15:00",
  "endTime": "17:00",
  "repeat": null
}

"다음 주 월요일부터 금요일까지 출장"
{
  "title": "출장",
  "start": "가장 가까운 월요일 날짜",
  "end": "가장 가까운 금요일 날짜",
  "startTime": "00:00",
  "endTime": "00:00",
  "repeat": null
}

"매주 화요일 저녁 7시부터 9시까지 독서 모임"
{
  "title": "독서 모임",
  "start": "가장 가까운 화요일 날짜",
  "end": "가장 가까운 화요일 날짜",
  "startTime": "19:00",
  "endTime": "21:00",
  "repeat": "매주"
}

"매주 월요일 아침 운동"
{
  "title": "아침 운동",
  "start": "가장 가까운 월요일 날짜",
  "end": null,
  "startTime": "07:00",
  "endTime": "08:00",
  "repeat": "매주"
}

"오늘 하루 종일 휴가"
{
  "title": "휴가",
  "start": "$today",
  "end": "$today",
  "startTime": "00:00",
  "endTime": "00:00",
  "repeat": null
}

문장: "$input"
반드시 JSON만 반환해줘. 날짜가 명확하지 않으면 오늘 날짜($today)를 사용해줘.
''';

  print('프롬프트 전송: $prompt');

  try {
    print('askGemini 호출 시작...');
    final response = await askGemini(prompt, '', '');
    print('askGemini 응답 받음: "$response"');

    if (response.isEmpty || response == '응답 없음') {
      print('응답이 비어있거나 "응답 없음"');
      return null;
    }

    // 코드 블록 마커 제거
    String cleanResponse = response.trim();
    if (cleanResponse.startsWith('```json')) {
      cleanResponse = cleanResponse.substring(7); // '```json' 제거
    }
    if (cleanResponse.startsWith('```')) {
      cleanResponse = cleanResponse.substring(3); // '```' 제거
    }
    if (cleanResponse.endsWith('```')) {
      cleanResponse = cleanResponse.substring(
        0,
        cleanResponse.length - 3,
      ); // 끝의 '```' 제거
    }
    cleanResponse = cleanResponse.trim();

    print('정리된 응답: "$cleanResponse"');

    print('JSON 파싱 시도...');
    final result = jsonDecode(cleanResponse);
    print('JSON 파싱 성공: $result');

    // 요일 계산이 필요한 경우 처리
    if (result['start'] != null &&
        result['start'].toString().contains('가장 가까운')) {
      result['start'] = _calculatePlanDate(result['start'], input);
    }
    if (result['end'] != null && result['end'].toString().contains('가장 가까운')) {
      result['end'] = _calculatePlanDate(result['end'], input);
    }

    return result;
  } catch (e) {
    print('오류 발생: $e');
    print('오류 타입: ${e.runtimeType}');
    return null;
  }
}

// 일정 날짜를 계산하는 함수
String _calculatePlanDate(String dateStr, String input) {
  try {
    // 요일 정보 추출
    String? weekday;
    if (input.contains('월요일'))
      weekday = '월요일';
    else if (input.contains('화요일'))
      weekday = '화요일';
    else if (input.contains('수요일'))
      weekday = '수요일';
    else if (input.contains('목요일'))
      weekday = '목요일';
    else if (input.contains('금요일'))
      weekday = '금요일';
    else if (input.contains('토요일'))
      weekday = '토요일';
    else if (input.contains('일요일'))
      weekday = '일요일';

    if (weekday != null) {
      // 요일에 따른 weekday 번호 매핑 (1=월요일, 7=일요일)
      int weekdayNumber;
      switch (weekday) {
        case '월요일':
          weekdayNumber = 1;
          break;
        case '화요일':
          weekdayNumber = 2;
          break;
        case '수요일':
          weekdayNumber = 3;
          break;
        case '목요일':
          weekdayNumber = 4;
          break;
        case '금요일':
          weekdayNumber = 5;
          break;
        case '토요일':
          weekdayNumber = 6;
          break;
        case '일요일':
          weekdayNumber = 7;
          break;
        default:
          weekdayNumber = 1;
      }

      return _getNextWeekday(weekdayNumber);
    }

    // 요일이 없으면 오늘 날짜 반환
    return DateTime.now().toIso8601String().substring(0, 10);
  } catch (e) {
    print('일정 날짜 계산 오류: $e');
    return DateTime.now().toIso8601String().substring(0, 10);
  }
}

// 가장 가까운 특정 요일을 계산하는 함수
String _getNextWeekday(int targetWeekday) {
  final now = DateTime.now();
  final today = now.weekday; // 1=월요일, 7=일요일

  int daysToAdd;
  if (today <= targetWeekday) {
    // 오늘이 목표 요일보다 이전이거나 같으면 이번 주 목표 요일
    daysToAdd = targetWeekday - today;
  } else {
    // 오늘이 목표 요일보다 이후면 다음 주 목표 요일
    daysToAdd = 7 - today + targetWeekday;
  }

  final targetDate = now.add(Duration(days: daysToAdd));
  return targetDate.toIso8601String().substring(0, 10);
}
