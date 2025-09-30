import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firebase_services.dart';

/// 이벤트 추가 화면의 비즈니스 로직을 관리하는 ViewModel
class EventAddViewModel extends ChangeNotifier {
  // 상태 변수들
  DateTime? _startDateTime;
  DateTime? _endDateTime;
  String _selectedRepeat = "매일";
  String? _selectedCategoryId;
  String? _selectedCategoryName;
  Color? _selectedCategoryColor;
  bool _swipeFromRight = true;
  bool _isAllDay = false;
  bool _isLoading = false;

  // Getters
  DateTime? get startDateTime => _startDateTime;
  DateTime? get endDateTime => _endDateTime;
  String get selectedRepeat => _selectedRepeat;
  String? get selectedCategoryId => _selectedCategoryId;
  String? get selectedCategoryName => _selectedCategoryName;
  Color? get selectedCategoryColor => _selectedCategoryColor;
  bool get swipeFromRight => _swipeFromRight;
  bool get isAllDay => _isAllDay;
  bool get isLoading => _isLoading;

  EventAddViewModel();

  /// 초기화
  Future<void> init(
    DateTime focusedDay, {
    Map<String, dynamic>? editData,
  }) async {
    if (editData != null) {
      await _loadEditData(editData);
    } else {
      _startDateTime = null;
      _endDateTime = null;
      _selectedRepeat = "매일";
      _isAllDay = false;
      await _initDefaultCategory();
    }
    notifyListeners();
  }

  /// 편집 데이터 로드
  Future<void> _loadEditData(Map<String, dynamic> data) async {
    // 제목과 메모는 View에서 직접 처리

    // 시작/종료 시간 설정
    if (data['start'] != null) {
      _startDateTime = DateTime.tryParse(data['start']);
    }
    if (data['end'] != null) {
      _endDateTime = DateTime.tryParse(data['end']);
    }

    // 카테고리 설정
    if (data['categoryId'] != null) {
      _selectedCategoryId = data['categoryId'] as String?;
    }
    if (data['categoryName'] != null) {
      _selectedCategoryName = data['categoryName'] as String?;
    }
    if (data['categoryColor'] != null) {
      _selectedCategoryColor = Color(data['categoryColor'] as int);
    } else if (data['color'] != null) {
      _selectedCategoryColor = Color(data['color'] as int);
    }

    // 편집 모드에서 카테고리 이름/ID가 없고 색만 있는 경우, 색으로 카테고리 역추적
    if ((_selectedCategoryName == null || _selectedCategoryName!.isEmpty) &&
        _selectedCategoryColor != null) {
      await _resolveCategoryFromColor(_selectedCategoryColor!);
    }

    // 카테고리 정보가 없는 경우 기본 카테고리("일반")로 설정
    if (_selectedCategoryId == null && _selectedCategoryName == null) {
      _setDefaultCategory();
    }

    // 반복 설정
    _selectedRepeat = data['repeat'] ?? "매일";
    if (data['allDay'] == true) {
      _isAllDay = true;
    }
  }

  /// 색상으로 카테고리 역추적
  Future<void> _resolveCategoryFromColor(Color color) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final snap = await FirebaseFirestore.instance
          .collection('categories')
          .where('uid', isEqualTo: uid)
          .get();

      for (final d in snap.docs) {
        final data = d.data();
        final c = data['color'];
        if (c is int && c == color.value) {
          _selectedCategoryId = d.id;
          _selectedCategoryName = data['name'] as String?;
          _selectedCategoryColor = Color(c);
          notifyListeners();
          return;
        }
      }
    } catch (_) {}
  }

  /// 기본 카테고리 초기화
  Future<void> _initDefaultCategory() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('categories')
          .where('uid', isEqualTo: uid)
          .get();

      if (snapshot.docs.isEmpty) {
        _setDefaultCategory();
        return;
      }

      // "일반" 카테고리를 찾고, 없으면 UI 기본값으로 "일반"을 강제 설정
      QueryDocumentSnapshot<Map<String, dynamic>>? generalDoc;
      for (final d in snapshot.docs) {
        final data = d.data();
        if ((data['name'] as String?) == '일반') {
          generalDoc = d;
          break;
        }
      }

      if (generalDoc != null) {
        final data = generalDoc.data();
        final dynamic colorValue = data['color'];

        Color resolvedColor;
        if (colorValue is int) {
          resolvedColor = Color(colorValue);
        } else if (colorValue is String) {
          try {
            final v = colorValue.trim();
            if (v.startsWith('#')) {
              final hex = v.substring(1);
              final intVal = int.parse(hex, radix: 16);
              resolvedColor = Color(intVal).withOpacity(1);
            } else {
              resolvedColor = Color(int.parse(v));
            }
          } catch (_) {
            resolvedColor = const Color(4288585374);
          }
        } else {
          resolvedColor = const Color(4288585374);
        }

        _selectedCategoryId = null;
        _selectedCategoryName = '일반';
        _selectedCategoryColor = resolvedColor;
      } else {
        _setDefaultCategory();
      }
    } catch (_) {
      _setDefaultCategory();
    }
  }

  /// 기본 카테고리 설정
  void _setDefaultCategory() {
    _selectedCategoryId = null;
    _selectedCategoryName = '일반';
    _selectedCategoryColor = const Color(4288585374);
  }

  /// 시작 시간 설정
  void setStartDateTime(DateTime dateTime) {
    _startDateTime = dateTime;
    notifyListeners();
  }

  /// 종료 시간 설정
  void setEndDateTime(DateTime dateTime) {
    _endDateTime = dateTime;
    notifyListeners();
  }

  /// 반복 설정 변경
  void setRepeat(String repeat) {
    _selectedRepeat = repeat;
    notifyListeners();
  }

  /// 카테고리 변경
  void setCategory(
    String? id,
    String? name,
    Color? color,
    bool swipeFromRight,
  ) {
    _selectedCategoryId = id;
    _selectedCategoryName = name;
    _selectedCategoryColor = color;
    _swipeFromRight = swipeFromRight;
    notifyListeners();
  }

  /// 하루종일 토글
  void toggleAllDay() {
    _isAllDay = !_isAllDay;
    notifyListeners();
  }

  /// 이벤트 저장
  Future<Map<String, dynamic>?> saveEvent({
    required String title,
    required String memo,
    required DateTime focusedDay,
  }) async {
    if (title.isEmpty) return null;

    try {
      _setLoading(true);

      var start = _startDateTime ?? focusedDay;
      var end = _endDateTime ?? start;

      if (_isAllDay) {
        start = DateTime(start.year, start.month, start.day, 0, 0);
        end = DateTime(end.year, end.month, end.day, 23, 59);
      }

      final result = {
        'title': title,
        'memo': memo,
        'start': start,
        'end': end,
        'repeat': _selectedRepeat,
        'allDay': _isAllDay,
        'hasTime':
            !_isAllDay && (_startDateTime != null || _endDateTime != null),
        'categoryId': _selectedCategoryId,
        'categoryName': _selectedCategoryName,
        'categoryColor': _selectedCategoryColor?.value,
        'color': _selectedCategoryColor?.value, // backward compatibility
      };

      _setLoading(false);
      return result;
    } catch (e) {
      _setLoading(false);
      rethrow;
    }
  }

  /// 로딩 상태 설정
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
