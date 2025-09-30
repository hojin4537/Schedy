import 'package:flutter/material.dart';

/// 설정 항목의 데이터를 담는 모델
class SettingsItemModel {
  final String title;
  final String subtitle;
  final String route;
  final IconData? icon;
  final bool isEnabled;

  const SettingsItemModel({
    required this.title,
    required this.subtitle,
    required this.route,
    this.icon,
    this.isEnabled = true,
  });
}

/// 설정 섹션의 데이터를 담는 모델
class SettingsSectionModel {
  final String title;
  final List<SettingsItemModel> items;
  final double topSpacing;
  final double bottomSpacing;

  const SettingsSectionModel({
    required this.title,
    required this.items,
    this.topSpacing = 12.0,
    this.bottomSpacing = 48.0,
  });
}
