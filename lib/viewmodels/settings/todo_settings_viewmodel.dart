import 'package:flutter/material.dart';
import '../../views/todo/routine_registration_view.dart';
import '../../views/todo/routine_management_view.dart';

/// 할일 설정 페이지의 비즈니스 로직을 담는 ViewModel
class TodoSettingsViewModel extends ChangeNotifier {
  /// 설정 섹션 목록
  List<Map<String, dynamic>> get settingsSections => [
    // ROUTINE 섹션
    {
      'title': '루틴',
      'topSpacing': 12.0,
      'bottomSpacing': 48.0,
      'items': [
        {
          'title': '루틴 등록',
          'subtitle': '반복되는 할일을 등록합니다',
          'route': 'routine_registration',
          'iconAsset': 'assets/icons/routine_register.png',
        },
        {
          'title': '루틴 관리',
          'subtitle': '등록된 루틴을 관리합니다',
          'route': 'routine_management',
          'iconAsset': 'assets/icons/routine_settings.png',
        },
      ],
    },
    // CATEGORY 섹션
    {
      'title': '카테고리',
      'topSpacing': 32.0,
      'bottomSpacing': 48.0,
      'items': [
        {
          'title': '카테고리 등록',
          'subtitle': '할일 카테고리를 등록합니다',
          'route': 'category_settings',
          'iconAsset': 'assets/icons/category_register.png',
        },
        {
          'title': '카테고리 관리',
          'subtitle': '등록된 카테고리를 관리합니다',
          'route': 'category_management',
          'iconAsset': 'assets/icons/category_settings.png',
        },
      ],
    },
  ];

  /// 설정 항목 탭 처리
  void handleSettingsItemTap(BuildContext context, String route) {
    switch (route) {
      case 'routine_registration':
        _navigateToRoutineRegistration(context);
        break;
      case 'routine_management':
        _navigateToRoutineManagement(context);
        break;
      case 'category_settings':
        _navigateToCategorySettings(context);
        break;
      case 'category_management':
        _navigateToCategoryManagement(context);
        break;
      default:
        debugPrint('알 수 없는 설정 항목: $route');
    }
  }

  /// 루틴 등록 페이지로 이동
  void _navigateToRoutineRegistration(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RoutineRegistrationPage()),
    );
  }

  /// 루틴 관리 페이지로 이동
  void _navigateToRoutineManagement(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RoutineManagementPage()),
    );
  }

  /// 카테고리 설정 페이지로 이동
  void _navigateToCategorySettings(BuildContext context) {
    Navigator.pushNamed(context, '/category_settings');
  }

  /// 카테고리 관리 페이지로 이동
  void _navigateToCategoryManagement(BuildContext context) {
    Navigator.pushNamed(context, '/category_management');
  }

  /// 설정 항목 활성화/비활성화 토글
  void toggleSettingsItem(String route, bool enabled) {
    // 필요한 경우 설정 항목 상태를 변경하고 UI 업데이트
    notifyListeners();
  }

  /// 설정 항목 검색 (향후 확장 가능)
  List<Map<String, dynamic>> searchSettingsItems(String query) {
    if (query.isEmpty) return [];

    final allItems = <Map<String, dynamic>>[];
    for (final section in settingsSections) {
      final items = section['items'] as List<dynamic>;
      for (final item in items) {
        final itemMap = item as Map<String, dynamic>;
        if (itemMap['title'].toString().toLowerCase().contains(
              query.toLowerCase(),
            ) ||
            itemMap['subtitle'].toString().toLowerCase().contains(
              query.toLowerCase(),
            )) {
          allItems.add(itemMap);
        }
      }
    }

    return allItems;
  }
}
