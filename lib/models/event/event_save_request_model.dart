import 'package:flutter/material.dart';

class EventSaveRequestModel {
  final String title;
  final String? memo;
  final DateTime start;
  final DateTime? end;
  final int colorValue;
  final String? repeat;
  final String? categoryId;
  final String? categoryName;
  final int? categoryColor;
  final bool allDay;
  final bool hasTime;

  const EventSaveRequestModel({
    required this.title,
    required this.start,
    this.memo,
    this.end,
    this.colorValue = 0xFFFFC107, // Colors.amber
    this.repeat,
    this.categoryId,
    this.categoryName,
    this.categoryColor,
    this.allDay = false,
    this.hasTime = false,
  });

  Map<String, dynamic> toMap() => {
    'title': title,
    'memo': memo,
    'start': start,
    'end': end,
    'color': colorValue,
    'repeat': repeat,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'categoryColor': categoryColor,
    'allDay': allDay,
    'hasTime': hasTime,
  };
}
