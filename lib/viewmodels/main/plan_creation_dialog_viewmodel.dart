import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
// import '../../playground/natural_language_input/gemini_api_service.dart';
import '../../services/firebase_services.dart';

/// 일정 생성 다이얼로그의 비즈니스 로직을 관리하는 ViewModel
class PlanCreationDialogViewModel extends ChangeNotifier {
  bool _is_loading = false;
  String? _error_message;
  Map<String, dynamic>? _parsed_result;

  // Getters
  bool get is_loading => _is_loading;
  String? get error_message => _error_message;
  Map<String, dynamic>? get parsed_result => _parsed_result;

  PlanCreationDialogViewModel();

  /// 자연어 텍스트를 파싱하여 일정 정보 추출
  Future<bool> parse_plan_text(String text) async {
    try {
      set_loading(true);
      clear_error();
      
      // TODO: playground 기능이 주석처리되어 임시로 비활성화
      // final result = await parsePlanWithGemini(text.trim());
      
      // 임시 구현: 기본 텍스트를 일정으로 설정
      _parsed_result = {
        'title': text.trim(),
        'start': DateTime.now().toIso8601String(),
        'end': DateTime.now().toIso8601String(),
        'startTime': '00:00',
        'endTime': '00:00',
        'repeat': null,
      };
      
      if (_parsed_result != null) {
        notifyListeners();
        return true;
      } else {
        set_error('AI 파싱에 실패했습니다. 다시 시도해주세요.');
        return false;
      }
    } catch (e) {
      set_error('파싱 중 오류가 발생했습니다: $e');
      return false;
    } finally {
      set_loading(false);
    }
  }

  /// 일정 저장
  Future<bool> save_plan({
    required String title,
    required DateTime start_date,
    required DateTime end_date,
    required TimeOfDay start_time,
    required TimeOfDay end_time,
    int? color,
    String? repeat,
    String? category_id,
    String? category_name,
    int? category_color,
  }) async {
    try {
      set_loading(true);
      clear_error();
      
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        set_error('로그인이 필요합니다');
        return false;
      }

      // 시작일과 시작 시간 결합
      final start_date_time = DateTime(
        start_date.year,
        start_date.month,
        start_date.day,
        start_time.hour,
        start_time.minute,
      );

      // 종료일과 종료 시간 결합
      final end_date_time = DateTime(
        end_date.year,
        end_date.month,
        end_date.day,
        end_time.hour,
        end_time.minute,
      );

      await savePlan(
        title: title.trim(),
        memo: null,
        start: start_date_time,
        end: repeat != null ? end_date_time : null,
        color: color,
        repeat: repeat,
        categoryId: category_id,
        categoryName: category_name,
        categoryColor: category_color,
      );

      return true;
    } catch (e) {
      set_error('일정 저장에 실패했습니다: $e');
      return false;
    } finally {
      set_loading(false);
    }
  }

  /// 로딩 상태 설정
  void set_loading(bool loading) {
    _is_loading = loading;
    notifyListeners();
  }

  /// 에러 메시지 설정
  void set_error(String message) {
    _error_message = message;
    notifyListeners();
  }

  /// 에러 메시지 초기화
  void clear_error() {
    _error_message = null;
    notifyListeners();
  }

  /// 파싱 결과 초기화
  void clear_parsed_result() {
    _parsed_result = null;
    notifyListeners();
  }
}
