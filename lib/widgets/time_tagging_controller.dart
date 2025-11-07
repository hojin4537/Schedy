import 'package:flutter/material.dart';

class TimeTaggingController extends TextEditingController {
  TimeTaggingController({super.text});

  List<_TimeToken> _timeTokens = [];
  String? _extractedTime;

  /// 추출된 시간 정보 (HH:MM 형식)
  String? get extractedTime => _extractedTime;

  /// 현재 텍스트에서 시간이 태깅된 부분들을 반환
  List<String> get timeTags =>
      _timeTokens.map((token) => token.originalText).toList();

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final baseStyle = style ?? const TextStyle();
    final textValue = value.text;
    final children = <TextSpan>[];
    _timeTokens = [];
    _extractedTime = null;

    // 연속된 단어들을 조합하여 시간 패턴 찾기
    final words = textValue.split(RegExp(r'\s+'));
    final processedIndices = <int>{};
    final timeTokens = <_TimeToken>[];

    // 1부터 3개까지 연속된 단어 조합으로 시간 패턴 찾기 (긴 패턴부터)
    for (int length = 3; length >= 1; length--) {
      for (int start = 0; start <= words.length - length; start++) {
        // 이미 처리된 인덱스는 건너뛰기
        bool alreadyProcessed = false;
        for (int i = start; i < start + length; i++) {
          if (processedIndices.contains(i)) {
            alreadyProcessed = true;
            break;
          }
        }
        if (alreadyProcessed) continue;

        // 연속된 단어들을 조합
        final combinedWords = words.sublist(start, start + length).join(' ');
        final timeResult = _parseTime(combinedWords);

        if (timeResult != null) {
          timeTokens.add(_TimeToken(combinedWords, timeResult));
          _extractedTime = timeResult;

          // 처리된 인덱스들 기록
          for (int i = start; i < start + length; i++) {
            processedIndices.add(i);
          }
        }
      }
    }

    // _timeTokens 업데이트
    _timeTokens = timeTokens;

    // 결과를 TextSpan으로 변환 (연속된 배경색 처리)
    for (int i = 0; i < words.length; i++) {
      final word = words[i];

      if (processedIndices.contains(i)) {
        // 태깅된 시간 표시 (연속된 배경색)
        children.add(
          TextSpan(
            text: word,
            style: baseStyle.copyWith(
              backgroundColor: const Color(0xFFFFF3A6),
              fontWeight: FontWeight.w600,
              color: const Color(0xFF8B4513),
            ),
          ),
        );

        // 단어 사이의 공백도 배경색 적용 (다음 단어도 태깅된 경우)
        if (i < words.length - 1 && processedIndices.contains(i + 1)) {
          children.add(
            TextSpan(
              text: ' ',
              style: baseStyle.copyWith(
                backgroundColor: const Color(0xFFFFF3A6),
              ),
            ),
          );
        } else if (i < words.length - 1) {
          children.add(TextSpan(text: ' ', style: baseStyle));
        }
      } else {
        children.add(TextSpan(text: word, style: baseStyle));

        // 단어 사이에 공백 추가 (마지막 단어 제외)
        if (i < words.length - 1) {
          children.add(TextSpan(text: ' ', style: baseStyle));
        }
      }
    }

    return TextSpan(style: baseStyle, children: children);
  }

  /// 시간 문자열을 파싱하여 HH:MM 형식으로 변환
  static String? _parseTime(String input) {
    if (input.isEmpty) return null;

    String working = input.trim().toLowerCase();
    if (working.isEmpty) return null;

    // 문장부호 제거
    working = working.replaceAll(RegExp(r'[.,;!?]+$'), '');
    if (working.isEmpty) return null;

    // 시간 패턴 매칭 - 모든 형식 지원 (우선순위 순으로 정렬)
    final patterns = [
      // 1. "오후 10시 30분", "오후10시30분", "오후 10시30분", "오후10시 30분"
      RegExp(r'^(오후|저녁|밤|pm)\s*(\d{1,2})시\s*(\d{1,2})분$'),
      // 2. "오전 10시 30분", "오전10시30분", "오전 10시30분", "오전10시 30분"
      RegExp(r'^(오전|새벽|아침|am)\s*(\d{1,2})시\s*(\d{1,2})분$'),
      // 3. "오후 10시 반", "오후10시반", "오후 10시반", "오후10시 반"
      RegExp(r'^(오후|저녁|밤|pm)\s*(\d{1,2})시\s*반$'),
      // 4. "오전 10시 반", "오전10시반", "오전 10시반", "오전10시 반"
      RegExp(r'^(오전|새벽|아침|am)\s*(\d{1,2})시\s*반$'),
      // 5. "오후 10시", "오후10시", "오후3시", "오후 3시"
      RegExp(r'^(오후|저녁|밤|pm)\s*(\d{1,2})시$'),
      // 6. "오전 10시", "오전10시", "오전3시", "오전 3시"
      RegExp(r'^(오전|새벽|아침|am)\s*(\d{1,2})시$'),
      // 7. "오후 10:30", "오후10:30", "오후3:30", "오후 3:30"
      RegExp(r'^(오후|저녁|밤|pm)\s*(\d{1,2}):(\d{1,2})$'),
      // 8. "오전 10:30", "오전10:30", "오전3:30", "오전 3:30"
      RegExp(r'^(오전|새벽|아침|am)\s*(\d{1,2}):(\d{1,2})$'),
      // 9. "10시 30분", "10시30분"
      RegExp(r'^(\d{1,2})시\s*(\d{1,2})분$'),
      // 10. "10시 반", "10시반"
      RegExp(r'^(\d{1,2})시\s*반$'),
      // 11. "10시", "1시"
      RegExp(r'^(\d{1,2})시$'),
      // 12. "10:30", "13:00"
      RegExp(r'^(\d{1,2}):(\d{1,2})$'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(working);
      if (match != null) {
        return _convertToTimeFormat(match, working);
      }
    }

    return null;
  }

  /// 매치된 시간을 HH:MM 형식으로 변환
  static String? _convertToTimeFormat(RegExpMatch match, String original) {
    String? period;
    String? hourStr;
    String? minuteStr;

    // 패턴에 따라 그룹을 안전하게 추출
    try {
      if (match.groupCount >= 3) {
        // 3개 그룹: (period)(hour)(minute) 또는 (hour)(minute)(second)
        period = match.group(1);
        hourStr = match.group(2);
        minuteStr = match.group(3);
      } else if (match.groupCount >= 2) {
        // 2개 그룹: (period)(hour) 또는 (hour)(minute)
        period = match.group(1);
        hourStr = match.group(2);
      } else if (match.groupCount >= 1) {
        // 1개 그룹: (hour)만
        hourStr = match.group(1);
      }
    } catch (e) {
      // 그룹 접근 실패 시 null 반환
      return null;
    }

    if (hourStr == null || hourStr.isEmpty) return null;

    int hour = int.tryParse(hourStr) ?? -1;
    if (hour < 0) return null;

    int minute = 0;
    if (minuteStr != null) {
      minute = int.tryParse(minuteStr) ?? 0;
    } else if (original.contains('시 반') || original.contains('시반')) {
      // "시반" 패턴 처리 (30분) - 띄어쓰기 있는 경우와 없는 경우 모두
      minute = 30;
    }

    // 시간 범위 검증
    if (hour < 0 || hour > 23) return null;
    if (minute < 0 || minute > 59) return null;

    // 오전/오후 처리
    if (period != null && period.isNotEmpty) {
      final periodLower = period.toLowerCase().trim();
      if (periodLower.contains('오후') ||
          periodLower.contains('저녁') ||
          periodLower.contains('밤') ||
          periodLower.contains('pm')) {
        if (hour > 0 && hour < 12) {
          hour += 12;
        }
      } else if (periodLower.contains('오전') ||
          periodLower.contains('새벽') ||
          periodLower.contains('아침') ||
          periodLower.contains('am')) {
        if (hour == 12) {
          hour = 0;
        }
      }
    }

    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  /// 입력된 텍스트에서 시간 부분을 제거하고 순수 텍스트만 반환
  String get cleanText {
    String result = text;
    for (final token in _timeTokens) {
      result = result.replaceAll(token.originalText, '').trim();
    }
    // 연속된 공백을 하나로 정리
    return result.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// 시간 정보와 함께 할일 텍스트를 반환
  Map<String, String?> get todoData => {
    'text': cleanText,
    'time': _extractedTime,
  };
}

class _TimeToken {
  final String originalText;
  final String normalizedTime;

  _TimeToken(this.originalText, this.normalizedTime);
}

// 테스트용 확장 메서드
extension TimeTaggingTest on TimeTaggingController {
  /// 테스트용: 다양한 시간 형식 파싱 테스트
  static void testTimeParsing() {
    final testCases = [
      // 기본 패턴
      '10시',
      '10시반',
      '10시 반', // 띄어쓰기 있는 시반
      '10:30',
      '13:00',
      '11시 30분', // 띄어쓰기 있는 시분
      '11시30분',

      // 오전/오후 패턴
      '오후 1시',
      '오후1시',
      '오후 3시',
      '오후3시',
      '오후 11시',
      '오후11시',
      '오전 9시',
      '오전9시',

      // 오전/오후 + 분 패턴
      '오전 9시 30분',
      '오전9시30분',
      '오후 1시 30분',
      '오후1시30분',

      // 오전/오후 + 시반 패턴 (새로 추가)
      '오후 10시 반',
      '오후10시반',
      '오전 9시 반',
      '오전9시반',

      // 복합 패턴
      '3시',
      '3:30',
    ];

    print('=== 시간 파싱 테스트 ===');
    for (final testCase in testCases) {
      final result = TimeTaggingController._parseTime(testCase);
      print('"$testCase" → $result');
    }
    print('=== 테스트 완료 ===');
  }
}
