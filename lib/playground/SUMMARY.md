/*
# Playground 폴더 전체 요약

## 📁 폴더 구조
```
lib/playground/
├── README.md                           # 전체 개요
├── SUMMARY.md                          # 이 파일 (전체 요약)
├── chat/                               # AI 채팅 기능
│   ├── README.md                       # 채팅 기능 설명
│   └── chat_view.dart                  # 채팅 UI 및 로직
└── natural_language_input/             # 자연어 입력 처리
    ├── README.md                       # 자연어 처리 설명
    └── gemini_api_service.dart         # Gemini API 연동 서비스
```

## 🚀 주요 기능

### 1. AI 채팅 (Chat)
- **파일**: `chat/chat_view.dart`
- **기능**: Gemini API를 사용한 지능형 채팅
- **특징**: 
  - 사용자 할일/일정 데이터 기반 컨텍스트 인식
  - 실시간 대화형 인터페이스
  - Firebase 인증 연동

### 2. 자연어 입력 처리 (Natural Language Input)
- **파일**: `natural_language_input/gemini_api_service.dart`
- **기능**: 자연어를 구조화된 데이터로 변환
- **특징**:
  - 할일 자연어 파싱 (`parseTodoWithGemini`)
  - 일정 자연어 파싱 (`parsePlanWithGemini`)
  - AI 채팅 지원 (`askGemini`, `askGeminiWithUserData`)

## 🔧 기술 스택
- **AI**: Google Generative AI (Gemini 1.5 Pro)
- **백엔드**: Firebase (Firestore, Auth)
- **프론트엔드**: Flutter
- **데이터 처리**: JSON 파싱, 자연어 처리

## 📝 사용 예시

### 할일 입력
```
"내일 오후 5시 강남역에서 현균이 과외"
→ 자동으로 날짜, 시간, 카테고리 추출
```

### 일정 입력
```
"매주 화요일 저녁 7시부터 9시까지 독서 모임"
→ 반복 일정으로 자동 변환
```

### AI 채팅
```
사용자: "오늘 할 일이 뭐야?"
AI: "오늘은 [할일 목록]이 있습니다..."
```

## ⚠️ 주의사항
- **현재 상태**: 프로덕션에서 사용되지 않는 실험적 기능
- **보안**: API 키가 하드코딩되어 있음
- **성능**: 최적화가 필요할 수 있음
*/
