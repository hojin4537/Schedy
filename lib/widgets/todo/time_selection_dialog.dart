import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../common/delete_popup.dart';

class TimeSelectionDialog {
  static void show({
    required BuildContext context,
    required Map<String, dynamic> todo,
    required String docId,
    bool interactive = false,
    void Function(TimeOfDay selected)? onSelected,
  }) {
    // 기존 사용처(투두)에서는 열기 전에 기존 시트를 닫아야 해서 pop 수행
    // 루틴 등 새 사용처(interactive)에서는 닫지 않음
    if (!interactive) {
      Navigator.pop(context);
    }

    // 기본 선택값
    String currentTime = todo['time'] ?? '';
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

    // 시간 바텀시트 표시
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => StatefulBuilder(
        builder: (context, setBottomSheetState) {
          return Container(
            decoration: const BoxDecoration(color: Colors.white),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'TIME',
                        style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.close,
                            color: Colors.grey[400],
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Title with delete icon
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        '시간 설정',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w300,
                          color: Colors.grey[900],
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          final bool? confirmed = await DeletePopup.show(
                            context,
                            title: '시간 삭제',
                            message: '시간 알림을 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.',
                            confirmText: '삭제',
                            cancelText: '취소',
                          );
                          if (confirmed != true) return;

                          await _deleteTime(context, todo, docId);
                          Navigator.pop(context);
                        },
                        child: Icon(
                          CupertinoIcons.trash,
                          size: 20,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hour selection
                      Text(
                        '시',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[500],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 200,
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 6,
                                crossAxisSpacing: 6,
                                mainAxisSpacing: 6,
                                childAspectRatio: 1.2,
                              ),
                          itemCount: 24,
                          itemBuilder: (context, index) {
                            final hour = index;
                            final isSelected = hour == selectedHour;
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () async {
                                  setBottomSheetState(() {
                                    selectedHour = hour;
                                  });
                                  if (!interactive) {
                                    // 기존 동작: 즉시 저장
                                    await _saveTime(
                                      context,
                                      selectedHour,
                                      selectedMinute,
                                      todo,
                                      docId,
                                    );
                                  }
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.black
                                        : Colors.white,
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.transparent
                                          : Colors.grey[200]!,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      hour.toString().padLeft(2, '0'),
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.grey[600],
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Minute selection
                      Text(
                        '분',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[500],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 120,
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 6,
                                crossAxisSpacing: 6,
                                mainAxisSpacing: 6,
                                childAspectRatio: 1.2,
                              ),
                          itemCount: 12,
                          itemBuilder: (context, index) {
                            final minute = index * 5;
                            final isSelected = minute == selectedMinute;
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () async {
                                  setBottomSheetState(() {
                                    selectedMinute = minute;
                                  });
                                  if (!interactive) {
                                    // 기존 동작: 즉시 저장
                                    await _saveTime(
                                      context,
                                      selectedHour,
                                      selectedMinute,
                                      todo,
                                      docId,
                                    );
                                  }
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.black
                                        : Colors.white,
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.transparent
                                          : Colors.grey[200]!,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      minute.toString().padLeft(2, '0'),
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.grey[600],
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),

                if (!interactive)
                  // Safe area bottom
                  Container(height: 32, color: Colors.white)
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: Colors.grey[200]!),
                              ),
                              child: Text(
                                '취소',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Builder(
                            builder: (context) {
                              final bool canConfirm =
                                  selectedHour != -1 && selectedMinute != -1;
                              return GestureDetector(
                                onTap: canConfirm
                                    ? () {
                                        if (onSelected != null) {
                                          onSelected(
                                            TimeOfDay(
                                              hour: selectedHour,
                                              minute: selectedMinute,
                                            ),
                                          );
                                        }
                                        Navigator.pop(context);
                                      }
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: canConfirm
                                        ? Colors.black
                                        : Colors.grey[200],
                                  ),
                                  child: Text(
                                    '확인',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: canConfirm
                                          ? Colors.white
                                          : Colors.grey[500],
                                      fontSize: 14,
                                      fontWeight: FontWeight.w300,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  static Future<void> _saveTime(
    BuildContext context,
    int selectedHour,
    int selectedMinute,
    Map<String, dynamic> todo,
    String docId,
  ) async {
    try {
      final timeString =
          '${selectedHour.toString().padLeft(2, '0')}:${selectedMinute.toString().padLeft(2, '0')}';

      // 루틴 할일인 경우 관련된 모든 루틴 할일의 시간 수정
      if (todo['isRoutine'] == true && todo['routineId'] != null) {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('todos')
            .where('routineId', isEqualTo: todo['routineId'])
            .get();

        for (var doc in querySnapshot.docs) {
          await doc.reference.update({'time': timeString});
        }
      } else {
        // 일반 할일인 경우 해당 할일만 수정
        await FirebaseFirestore.instance.collection('todos').doc(docId).update({
          'time': timeString,
        });
      }

      // 성공 스낵바
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            '시간이 설정되었습니다',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w300),
          ),
          backgroundColor: Colors.white,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Colors.grey[200]!),
          ),
          elevation: 0,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            '시간 설정에 실패했습니다',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w300),
          ),
          backgroundColor: Colors.white,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Colors.grey[200]!),
          ),
          elevation: 0,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
    }
  }

  static Future<void> _deleteTime(
    BuildContext context,
    Map<String, dynamic> todo,
    String docId,
  ) async {
    try {
      // 루틴 할일인 경우 관련된 모든 루틴 할일의 시간 삭제
      if (todo['isRoutine'] == true && todo['routineId'] != null) {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('todos')
            .where('routineId', isEqualTo: todo['routineId'])
            .get();

        for (var doc in querySnapshot.docs) {
          await doc.reference.update({'time': null});
        }
      } else {
        // 일반 할일인 경우 해당 할일만 시간 삭제
        await FirebaseFirestore.instance.collection('todos').doc(docId).update({
          'time': null,
        });
      }

      // 성공 스낵바
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            '시간이 삭제되었습니다',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w300),
          ),
          backgroundColor: Colors.white,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Colors.grey[200]!),
          ),
          elevation: 0,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            '시간 삭제에 실패했습니다',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w300),
          ),
          backgroundColor: Colors.white,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Colors.grey[200]!),
          ),
          elevation: 0,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      );
    }
  }
}
