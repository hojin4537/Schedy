import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'firebase_services.dart';

/// Gemini AI API 서비스
class GeminiApiService {
  static const String _apiKey = 'AIzaSyA3lJro5qZzxjbldV2WboJM4qvZjcr63C8';
  static const String _model = 'gemini-1.5-pro';

  /// 기본 Gemini API 호출
  static Future<String> askGemini(
    String question,
    String todosJson,
    String eventsJson,
  ) async {
    print('=== askGemini 시작 ===');
    print('질문: $question');
    print('todosJson 길이: ${todosJson.length}');
    print('eventsJson 길이: ${eventsJson.length}');

    try {
      final model = GenerativeModel(model: _model, apiKey: _apiKey);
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

  /// Firebase에서 사용자 데이터를 가져와서 Gemini API를 호출하는 함수
  static Future<String> askGeminiWithUserData(String question) async {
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

  /// 할일 자연어 파싱
  static Future<Map<String, dynamic>?> parseTodoWithGemini(String input) async {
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

JSON 형식으로만 응답해주세요. 다른 설명은 포함하지 마세요.
''';

    print('Gemini API 호출 시작...');
    final response = await askGemini(prompt, '', '');
    print('Gemini API 응답 받음: "$response"');

    if (response != null && response.isNotEmpty && response != '응답 없음') {
      try {
        // JSON 파싱 시도
        final jsonStart = response.indexOf('{');
        final jsonEnd = response.lastIndexOf('}') + 1;

        if (jsonStart >= 0 && jsonEnd > jsonStart) {
          final jsonString = response.substring(jsonStart, jsonEnd);
          print('추출된 JSON 문자열: $jsonString');

          final result = jsonDecode(jsonString) as Map<String, dynamic>;
          print('파싱된 결과: $result');
          return result;
        } else {
          print('JSON 형식을 찾을 수 없음');
          return null;
        }
      } catch (e) {
        print('JSON 파싱 오류: $e');
        return null;
      }
    } else {
      print('Gemini API 응답이 유효하지 않음');
      return null;
    }
  }

  /// 투두 자연어 입력 처리 (카테고리 자동 선택 없음)
  static Future<Map<String, dynamic>?> processTodoInput(String input) async {
    print('=== processTodoInput 시작 ===');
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
오늘은 $today입니다. 아래 문장에서 할일 정보를 추출하여 완전한 JSON으로 반환하세요.

입력: "$input"

응답 형식 (모든 필드 필수):
{
  "text": "할일 제목",
  "date": "YYYY-MM-DD",
  "time": "HH:MM 또는 null",
  "memo": "메모 내용 또는 null",
  "repeat": "반복 정보 또는 null",
  "routineType": "루틴 타입 또는 null"
}

주의사항:
- 시간은 24시간 형식 (HH:MM)
- 오후는 12시 이후로 변환 (예: 오후 3시 → 15:00)
- 날짜가 명확하지 않으면 오늘 날짜 사용
- 모든 필드를 반드시 포함하여 완전한 JSON 반환
- JSON만 반환, 설명이나 다른 텍스트 없음

**날짜 계산 규칙 (중요!):**
- "오늘": $today
- "내일": $tomorrow
- "다음 주 [요일]": 다음 주 해당 요일의 정확한 날짜 계산
- "매주 [요일]": 오늘이 해당 요일이면 오늘, 아니면 다음 해당 요일
- "매일": 오늘 날짜 ($today)
- "매월 [일]": 이번 달 해당 일자, 지났으면 다음 달

**요일별 날짜 계산:**
- 월요일: 1, 화요일: 2, 수요일: 3, 목요일: 4, 금요일: 5, 토요일: 6, 일요일: 7
- 오늘($today)이 수요일이면 "매주 수요일"은 오늘 날짜
- 오늘이 화요일이면 "매주 수요일"은 다음 주 수요일 날짜

**구체적인 날짜 계산 예시:**
- 오늘이 2025-08-26 (화요일)이고 "매주 수요일"이면 → 2025-08-27 (수요일)
- 오늘이 2025-08-27 (수요일)이고 "매주 수요일"이면 → 2025-08-27 (오늘)
- "다음 주 월요일"이면 → 2025-09-01 (월요일)
- "매월 1일"이고 오늘이 8월 26일이면 → 2025-09-01 (다음 달 1일)

**반복 패턴 규칙:**
1. **매일**: "매일 아침 운동하기" → repeat: "매일", routineType: "daily"
2. **매주**: "매주 월요일 아침 7시에 운동하기" → repeat: "매주 월요일", routineType: "weekly"
3. **매월**: "매월 1일 정리하기" → repeat: "매월 1일", routineType: "monthly"
4. **특정 요일**: "화요일마다 정리하기" → repeat: "매주 화요일", routineType: "weekly"
5. **주기적**: "3일마다 물 마시기" → repeat: "3일마다", routineType: "custom"
6. **조건부**: "출근할 때마다 체크리스트 확인하기" → repeat: "출근할 때마다", routineType: "conditional"

**시간 규칙:**
- 시간이 있으면: "오후 3시에 회의 준비하기" → time: "15:00"
- 시간이 없으면: "내일 회의 준비하기" → time: null
- "하루종일" 키워드가 있으면: "하루종일 정리하기" → time: null, routineType: "allDay"

예시:
"내일 오후 3시에 회의 준비하기"
{
  "text": "회의 준비하기",
  "date": "$tomorrow",
  "time": "15:00",
  "memo": "",
  "repeat": null,
  "routineType": null
}

"매주 월요일 아침 7시에 운동하기"
{
  "text": "아침 운동하기",
  "date": "다음 월요일 날짜 (YYYY-MM-DD)",
  "time": "07:00",
  "memo": "",
  "repeat": "매주 월요일",
  "routineType": "weekly"
}

"수요일마다 11시 과외"
{
  "text": "과외",
  "date": "다음 수요일 날짜 (YYYY-MM-DD)",
  "time": "11:00",
  "memo": "",
  "repeat": "매주 수요일",
  "routineType": "weekly"
}

"매일 아침 물 마시기"
{
  "text": "아침 물 마시기",
  "date": "$today",
  "time": null,
  "memo": "",
  "repeat": "매일",
  "routineType": "daily"
}

"하루종일 정리하기"
{
  "text": "정리하기",
  "date": "$today",
  "time": null,
  "memo": "",
  "repeat": null,
  "routineType": "allDay"
}
''';

    print('Gemini API 호출 시작...');
    final response = await askGemini(prompt, '', '');
    print('Gemini API 응답 받음: "$response"');

    if (response != null && response.isNotEmpty && response != '응답 없음') {
      try {
        // JSON 파싱 시도
        final jsonStart = response.indexOf('{');
        final jsonEnd = response.lastIndexOf('}') + 1;

        if (jsonStart >= 0 && jsonEnd > jsonStart) {
          final jsonString = response.substring(jsonStart, jsonEnd);
          print('추출된 JSON 문자열: $jsonString');

          final result = jsonDecode(jsonString) as Map<String, dynamic>;
          print('파싱된 결과: $result');

          // 검증 및 보완
          final validatedResult = _validateAndCompleteTodoResult(result, input);
          print('검증 및 보완된 결과: $validatedResult');

          return validatedResult;
        } else {
          print('JSON 형식을 찾을 수 없음');
          return null;
        }
      } catch (e) {
        print('JSON 파싱 오류: $e');
        return null;
      }
    } else {
      print('Gemini API 응답이 유효하지 않음');
      return null;
    }
  }

  /// 투두 결과 검증 및 보완
  static Map<String, dynamic> _validateAndCompleteTodoResult(
    Map<String, dynamic> result,
    String originalInput,
  ) {
    final validated = Map<String, dynamic>.from(result);

    // 필수 필드 확인 및 기본값 설정
    validated['text'] = validated['text'] ?? originalInput;
    validated['date'] =
        validated['date'] ?? DateTime.now().toIso8601String().substring(0, 10);
    validated['time'] = validated['time'] ?? null;
    validated['memo'] = validated['memo'] ?? ''; // 빈 문자열로 기본값 설정
    validated['repeat'] = validated['repeat'] ?? null;
    validated['routineType'] = validated['routineType'] ?? null;

    return validated;
  }

  /// 이벤트 자연어 파싱
  static Future<Map<String, dynamic>?> parseEventWithGemini(
    String input,
  ) async {
    print('=== parseEventWithGemini 시작 ===');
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
오늘은 $today입니다. 아래 문장에서 이벤트 정보를 추출하여 완전한 JSON으로 반환하세요.

입력: "$input"

응답 형식 (모든 필드 필수):
{
  "title": "이벤트 제목",
  "start": "YYYY-MM-DD",
  "end": "YYYY-MM-DD", 
  "startTime": "HH:MM",
  "endTime": "HH:MM",
  "repeat": "반복 정보 또는 null",
  "description": "원본 입력"
}

주의사항:
- 시간은 24시간 형식 (HH:MM)
- 오후는 12시 이후로 변환 (예: 오후 3시 → 15:00)
- endTime은 startTime + 1시간으로 설정
- 날짜가 명확하지 않으면 오늘 날짜 사용
- 반복 일정의 경우:
  * "매주 월요일" → repeat: "매주 월요일"
  * "매일" → repeat: "매일"
  * "매주" → repeat: "매주"
  * "매월" → repeat: "매월"
  * "매년" → repeat: "매년"
- 모든 필드를 반드시 포함하여 완전한 JSON 반환
- JSON만 반환, 설명이나 다른 텍스트 없음

예시:
"다음주부터 월요일 11시마다 과외" → repeat: "매주 월요일"
"매일 아침 7시 운동" → repeat: "매일"
"매주 금요일 저녁 회식" → repeat: "매주 금요일"
''';

    print('Gemini API 호출 시작...');
    final response = await askGemini(prompt, '', '');
    print('Gemini API 응답 받음: "$response"');

    if (response.isNotEmpty && response != '응답 없음') {
      try {
        // JSON 파싱 시도
        final jsonStart = response.indexOf('{');
        final jsonEnd = response.lastIndexOf('}') + 1;

        if (jsonStart >= 0 && jsonEnd > jsonStart) {
          final jsonString = response.substring(jsonStart, jsonEnd);
          print('추출된 JSON 문자열: $jsonString');

          final result = jsonDecode(jsonString) as Map<String, dynamic>;
          print('파싱된 결과: $result');

          // endTime이 null이면 startTime + 1시간으로 설정
          if (result['endTime'] == null && result['startTime'] != null) {
            final startTime = result['startTime'] as String;
            if (startTime.contains(':')) {
              final parts = startTime.split(':');
              if (parts.length == 2) {
                int hour = int.parse(parts[0]);
                int minute = int.parse(parts[1]);
                hour = (hour + 1) % 24; // 1시간 후, 24시간 넘어가면 0으로
                result['endTime'] =
                    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
                print('endTime 자동 설정: ${result['endTime']}');
              }
            }
          }

          // 필수 필드 검증 및 기본값 설정
          if (result['start'] == null) {
            result['start'] = DateTime.now().toIso8601String().split('T')[0];
          }
          if (result['end'] == null) {
            result['end'] = result['start'];
          }
          if (result['startTime'] == null) {
            result['startTime'] = '00:00';
          }
          if (result['endTime'] == null) {
            result['endTime'] = '01:00';
          }
          if (result['title'] == null || result['title'].toString().isEmpty) {
            result['title'] = input;
          }

          print('검증 및 보완된 결과: $result');
          return result;
        } else {
          print('JSON 형식을 찾을 수 없음');
          return null;
        }
      } catch (e) {
        print('JSON 파싱 오류: $e');
        return null;
      }
    } else {
      print('Gemini API 응답이 유효하지 않음');
      return null;
    }
  }

  /// 할일 데이터 인코딩
  static String encodeTodos(Map<DateTime, dynamic> todosByDate) {
    final converted = todosByDate.map(
      (key, value) => MapEntry(key.toIso8601String(), value),
    );
    return jsonEncode(converted);
  }

  /// 이벤트 데이터 인코딩
  static String encodeEvents(Map<DateTime, dynamic> events) {
    final converted = events.map(
      (key, value) => MapEntry(key.toIso8601String(), value),
    );
    return jsonEncode(converted);
  }
}
