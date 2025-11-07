import 'package:flutter/material.dart';
import '../../models/category/category_model.dart';
import '../../viewmodels/todo/todo_category_viewmodel.dart';
import '../../services/gemini_api_service.dart';

/// 이벤트 생성의 자연어 파싱을 관리하는 ViewModel
class EventCreationViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, dynamic>? _parsedResult;
  final TodoCategoryViewModel _categoryViewModel = TodoCategoryViewModel();

  // Getters
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic>? get parsedResult => _parsedResult;

  /// 자연어 텍스트를 파싱하여 이벤트 정보 추출
  Future<bool> parseEventText(String text) async {
    try {
      _setLoading(true);
      _clearError();

      print('자연어 파싱 시작...');

      // Gemini AI를 사용하여 자연어 파싱
      final result = await GeminiApiService.parseEventWithGemini(text);

      if (result != null) {
        _parsedResult = result;
        print('파싱 결과: true');
        print('파싱된 결과: $_parsedResult');
        _setLoading(false);
        return true;
      } else {
        _setError('파싱에 실패했습니다.');
        _setLoading(false);
        return false;
      }
    } catch (e) {
      print('자연어 파싱 오류: $e');
      _setError('파싱 중 오류가 발생했습니다: $e');
      _setLoading(false);
      return false;
    }
  }

  /// AI 파싱 결과를 EventViewModel 형식으로 변환
  Future<Map<String, dynamic>> convertToEventResult(
    Map<String, dynamic> parsedResult,
    DateTime selectedDay,
    String originalText,
    String? categoryId,
  ) async {
    try {
      print('파싱된 결과로 일정 생성: $parsedResult');
      print('선택된 카테고리 ID: $categoryId');

      // 날짜와 시간을 결합하여 DateTime 객체 생성
      DateTime startDateTime, endDateTime;
      bool isAllDay = false;
      bool hasTime = true;

      try {
        // 인라인 편집 결과 키(startDate/endDate)를 우선 고려
        final startDate =
            (parsedResult['start'] ?? parsedResult['startDate'])?.toString() ??
            selectedDay.toIso8601String();
        final endDate =
            (parsedResult['end'] ?? parsedResult['endDate'])?.toString() ??
            startDate;
        final String? startTimeRaw = parsedResult['startTime']?.toString();
        final String? endTimeRaw = parsedResult['endTime']?.toString();

        final startTime = startTimeRaw ?? '00:00';
        final endTime = endTimeRaw ?? '01:00';

        startDateTime = _parseDateTimeWithTime(startDate, startTime);
        endDateTime = _parseDateTimeWithTime(endDate, endTime);

        // 시간과 날짜 정보가 없으면 하루종일로 처리
        // 사용자가 실제로 시간과 날짜를 입력했는지 확인
        final userInputTime = parsedResult['description'] ?? originalText;
        final hasUserSpecifiedTime =
            userInputTime.contains('시') ||
            userInputTime.contains('오전') ||
            userInputTime.contains('오후') ||
            userInputTime.contains('아침') ||
            userInputTime.contains('점심') ||
            userInputTime.contains('저녁');

        final hasUserSpecifiedDate =
            userInputTime.contains('오늘') ||
            userInputTime.contains('내일') ||
            userInputTime.contains('모레') ||
            userInputTime.contains('다음주') ||
            userInputTime.contains('이번주') ||
            userInputTime.contains('월') ||
            userInputTime.contains('화') ||
            userInputTime.contains('수') ||
            userInputTime.contains('목') ||
            userInputTime.contains('금') ||
            userInputTime.contains('토') ||
            userInputTime.contains('일') ||
            userInputTime.contains('주') ||
            userInputTime.contains('달') ||
            userInputTime.contains('년');

        // 날짜가 명시되지 않은 경우: 날짜는 선택된 날짜(selectedDay)를 기준으로 강제 설정
        if (!hasUserSpecifiedDate) {
          final adjustedStartHour = hasUserSpecifiedTime
              ? startDateTime.hour
              : 0;
          final adjustedStartMinute = hasUserSpecifiedTime
              ? startDateTime.minute
              : 0;
          final adjustedEndHour = hasUserSpecifiedTime ? endDateTime.hour : 0;
          final adjustedEndMinute = hasUserSpecifiedTime
              ? endDateTime.minute
              : 0;

          startDateTime = DateTime(
            selectedDay.year,
            selectedDay.month,
            selectedDay.day,
            adjustedStartHour,
            adjustedStartMinute,
          );
          endDateTime = DateTime(
            selectedDay.year,
            selectedDay.month,
            selectedDay.day,
            adjustedEndHour,
            adjustedEndMinute,
          );

          // 시간이 명시되지 않았다면 하루종일 처리
          if (!hasUserSpecifiedTime) {
            isAllDay = true;
            hasTime = false;
          } else {
            isAllDay = false;
            hasTime = true;
          }
        } else if (!hasUserSpecifiedTime &&
            startTimeRaw == null &&
            endTimeRaw == null) {
          // 날짜는 명시되었으나 시간만 없는 경우: 하루종일 처리
          isAllDay = true;
          hasTime = false;
          startDateTime = DateTime(
            startDateTime.year,
            startDateTime.month,
            startDateTime.day,
          );
          endDateTime = DateTime(
            endDateTime.year,
            endDateTime.month,
            endDateTime.day,
          );
        } else {
          // 날짜와 시간이 모두 명시된 경우: 시간 기반 이벤트로 그대로 유지
          isAllDay = false;
          hasTime = true;
        }

        // 반복 일정인 경우 종료일을 1년 후로 설정
        if (parsedResult['repeat'] != null &&
            parsedResult['repeat'].toString().isNotEmpty) {
          final repeatPattern = parsedResult['repeat'].toString();
          if (repeatPattern.contains('매주') ||
              repeatPattern.contains('매일') ||
              repeatPattern.contains('매월') ||
              repeatPattern.contains('매년')) {
            // 반복 일정은 1년 동안 생성
            // 종료일은 시작일 + 1년, 시간은 시작시간 + 1시간
            endDateTime = DateTime(
              startDateTime.year + 1,
              startDateTime.month,
              startDateTime.day,
              startDateTime.hour + 1, // 시작시간 + 1시간
              startDateTime.minute,
            );
          }
        }

        print('생성된 startDateTime: $startDateTime');
        print('생성된 endDateTime: $endDateTime');
      } catch (e) {
        print('날짜/시간 파싱 오류: $e');
        // 파싱 실패 시 기본값 사용
        startDateTime = selectedDay;
        endDateTime = selectedDay.add(Duration(hours: 1));
      }

      // 카테고리 정보 가져오기
      String? finalCategoryId = categoryId;
      String? finalCategoryName;
      Color? finalCategoryColor;

      // 카테고리 ID가 있으면 상세 정보 가져오기
      if (finalCategoryId != null) {
        try {
          // Firebase에서 카테고리 정보 가져오기
          final categoriesStream = _categoryViewModel.getUserCategoriesStream();
          final categories = await categoriesStream.first;
          final category = categories.firstWhere(
            (cat) => cat.id == finalCategoryId,
            orElse: () => CategoryModel(
              id: finalCategoryId,
              name: '알 수 없음',
              color: Colors.grey,
              uid: '',
            ),
          );

          finalCategoryName = category.name;
          finalCategoryColor = category.color;
        } catch (e) {
          print('카테고리 정보 가져오기 실패: $e');
          // 실패 시 기본값 사용
          finalCategoryName = '알 수 없음';
          finalCategoryColor = Colors.grey;
        }
      }

      // 파싱된 결과를 EventViewModel 형식에 맞게 변환
      final eventResult = {
        'title': parsedResult['title'] ?? originalText,
        'start': startDateTime,
        'end': endDateTime,
        'memo': '', // 메모는 빈 문자열로 설정
        'repeat': parsedResult['repeat'],
        'allDay': isAllDay, // 하루종일 여부
        'hasTime': hasTime, // 시간 정보 여부
        'categoryId': finalCategoryId, // 카테고리 ID
        'categoryName': finalCategoryName, // 카테고리 이름
        'categoryColor': finalCategoryColor?.value, // 카테고리 색상
      };

      print('변환된 eventResult: $eventResult');
      return eventResult;
    } catch (e) {
      print('이벤트 결과 변환 오류: $e');
      // 오류 발생 시 기본값 반환
      return createDefaultEventResult(originalText, selectedDay, categoryId);
    }
  }

  /// 기본 이벤트 결과 생성 (파싱 실패 시)
  Future<Map<String, dynamic>> createDefaultEventResult(
    String text,
    DateTime selectedDay,
    String? categoryId,
  ) async {
    print('파싱 결과 없음, 기본 텍스트 사용');
    print('선택된 카테고리 ID: $categoryId');

    // 카테고리 정보 가져오기
    String? finalCategoryId = categoryId;
    String? finalCategoryName;
    Color? finalCategoryColor;

    // 카테고리 ID가 있으면 상세 정보 가져오기
    if (finalCategoryId != null) {
      try {
        // Firebase에서 카테고리 정보 가져오기
        final categoriesStream = _categoryViewModel.getUserCategoriesStream();
        final categories = await categoriesStream.first;
        final category = categories.firstWhere(
          (cat) => cat.id == finalCategoryId,
          orElse: () => CategoryModel(
            id: finalCategoryId,
            name: '알 수 없음',
            color: Colors.grey,
            uid: '',
          ),
        );

        finalCategoryName = category.name;
        finalCategoryColor = category.color;
      } catch (e) {
        print('카테고리 정보 가져오기 실패: $e');
        // 실패 시 기본값 사용
        finalCategoryName = '알 수 없음';
        finalCategoryColor = Colors.grey;
      }
    }

    final result = {
      'title': text,
      'start': selectedDay,
      'end': selectedDay.add(Duration(hours: 1)),
      'memo': '', // 메모는 빈 문자열로 설정
      'allDay': false,
      'hasTime': true,
      'categoryId': finalCategoryId, // 카테고리 ID
      'categoryName': finalCategoryName, // 카테고리 이름
      'categoryColor': finalCategoryColor?.value, // 카테고리 색상
    };

    print('생성된 result: $result');
    return result;
  }

  /// 문자열 날짜와 시간을 DateTime으로 변환하는 헬퍼 메서드
  DateTime _parseDateTimeWithTime(String dateString, String timeString) {
    try {
      // 날짜 파싱
      final date = DateTime.parse(dateString);

      // 시간 파싱 (HH:MM 형식)
      final timeParts = timeString.split(':');
      if (timeParts.length == 2) {
        final hour = int.parse(timeParts[0]);
        final minute = int.parse(timeParts[1]);

        // 날짜와 시간을 결합
        return DateTime(date.year, date.month, date.day, hour, minute);
      } else {
        // 시간 파싱 실패 시 날짜만 반환
        return date;
      }
    } catch (e) {
      print('날짜/시간 파싱 오류: $dateString, $timeString, $e');
      return DateTime.now();
    }
  }

  /// 로딩 상태 설정
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// 에러 메시지 설정
  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  /// 에러 메시지 초기화
  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// 파싱 결과 초기화
  void clearParsedResult() {
    _parsedResult = null;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
