/*
# Natural Language Input Processing

## 개요
Gemini AI를 사용하여 자연어로 입력된 할일과 일정을 구조화된 데이터로 변환하는 기능입니다.

## 주요 기능

### 할일 자연어 파싱
- `parseTodoWithGemini()`: 할일 입력을 날짜, 시간, 카테고리로 분해
- 사용자 카테고리 목록 기반 자동 분류
- 날짜가 명확하지 않으면 오늘 날짜로 설정

### 일정 자연어 파싱
- `parsePlanWithGemini()`: 일정 입력을 구조화된 데이터로 변환
- 시작일, 종료일, 시간, 반복 정보 자동 추출
- 요일 기반 날짜 계산 (예: "다음 주 월요일")

### AI 채팅 지원
- `askGemini()`: 기본 Gemini API 호출
- `askGeminiWithUserData()`: 사용자 데이터 기반 AI 응답

## 사용 예시

### 할일 입력
```
"내일 오후 5시 강남역에서 현균이 과외"
→ {
  "date": "2024-01-XX",
  "time": "17:00",
  "category": "공부",
  "summary": "오후 5시 강남역에서 현균이 과외"
}
```

### 일정 입력
```
"매주 화요일 저녁 7시부터 9시까지 독서 모임"
→ {
  "title": "독서 모임",
  "start": "2024-01-XX",
  "end": "2024-01-XX",
  "startTime": "19:00",
  "endTime": "21:00",
  "repeat": "매주"
}
```

## 기술 스택
- Google Generative AI (Gemini 1.5 Pro)
- JSON 파싱 및 데이터 변환
- Firebase 데이터 연동

## 파일 구조
- `gemini_api_service.dart`: 메인 자연어 처리 서비스

## 주의사항
- API 키가 하드코딩되어 있음 (보안 주의)
- 현재 프로덕션에서 사용되지 않음
- 성능 최적화 필요할 수 있음
*/
