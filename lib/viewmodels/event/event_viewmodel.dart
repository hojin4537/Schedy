import 'package:flutter/material.dart';
import '../../models/event/event_save_request_model.dart';
import '../../services/firebase_services.dart';

class EventViewModel extends ChangeNotifier {
  DateTime focusedDay = DateTime.now();
  DateTime? selectedDay;

  // Getters

  EventViewModel() {}

  void init() {
    selectedDay = focusedDay;
  }

  void onDaySelected(DateTime date) {
    selectedDay = date;
    notifyListeners();
  }

  void onMonthChanged(DateTime date) {
    focusedDay = date;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> saveFromResult(Map<String, dynamic> result) async {
    // Debug: incoming result
    // ignore: avoid_print
    print('[EventViewModel] saveFromResult input: ' + result.toString());
    final model = EventSaveRequestModel(
      title: result['title'],
      memo: result['memo'],
      start: result['start'],
      end: result['end'],
      colorValue: (result['color'] ?? 0xFFFFC107) as int,
      repeat: result['repeat'],
      categoryId: result['categoryId'],
      categoryName: result['categoryName'],
      categoryColor: result['categoryColor'],
      allDay: result['allDay'] == true,
      hasTime: result['hasTime'] == true,
    );

    // Debug: model before savePlan
    print(
      '[EventViewModel] model.start=${model.start}, model.end=${model.end}, allDay=${model.allDay}, hasTime=${model.hasTime}',
    );

    await savePlan(
      title: model.title,
      memo: model.memo,
      start: model.start,
      end: model.end,
      color: model.colorValue,
      repeat: model.repeat,
      categoryId: model.categoryId,
      categoryName: model.categoryName,
      categoryColor: model.categoryColor,
      allDay: model.allDay,
      hasTime: model.hasTime,
    );
  }
}
