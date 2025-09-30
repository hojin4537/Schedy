/// 시간 선택 관련 데이터를 담는 공통 모델
class TimeSelectionModel {
  final String? currentTime;
  final bool isInteractive;
  final int selectedHour;
  final int selectedMinute;

  const TimeSelectionModel({
    this.currentTime,
    this.isInteractive = false,
    this.selectedHour = -1,
    this.selectedMinute = -1,
  });

  factory TimeSelectionModel.fromTodo(Object todo, {bool interactive = false}) {
    String currentTime = '';
    if (todo is Map<String, dynamic>) {
      currentTime = (todo['time'] as String?) ?? '';
    }

    int selectedHour;
    int selectedMinute;
    
    if (currentTime.isNotEmpty) {
      final parts = currentTime.split(':');
      selectedHour = int.tryParse(parts[0]) ?? 9;
      selectedMinute = int.tryParse(parts[1]) ?? 0;
    } else if (interactive) {
      // 상호작용 모드: 초기 미선택
      selectedHour = -1;
      selectedMinute = -1;
    } else {
      // 기존 투두 모드: 기본 09:00
      selectedHour = 9;
      selectedMinute = 0;
    }

    return TimeSelectionModel(
      currentTime: currentTime,
      isInteractive: interactive,
      selectedHour: selectedHour,
      selectedMinute: selectedMinute,
    );
  }

  bool get canConfirm => selectedHour != -1 && selectedMinute != -1;
  bool get hasValidTime => selectedHour >= 0 && selectedMinute >= 0;
}
