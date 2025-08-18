import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../common/delete_popup.dart';

class MemoDialog {
  static void show({
    required BuildContext context,
    required Map<String, dynamic> todo,
    required String docId,
  }) {
    final TextEditingController memoController = TextEditingController(
      text: todo['memo'] ?? '',
    );

    // 현재 바텀시트 닫기
    Navigator.pop(context);

    // 메모 바텀시트 표시
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => Container(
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
                    'MEMO',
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
                    '메모 추가하기',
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
                        title: '메모 삭제',
                        message: '메모를 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.',
                        confirmText: '삭제',
                        cancelText: '취소',
                      );
                      if (confirmed != true) return;

                      try {
                        // 루틴 할일인 경우 관련된 모든 루틴 할일의 메모 삭제
                        if (todo['isRoutine'] == true &&
                            todo['routineId'] != null) {
                          final querySnapshot = await FirebaseFirestore.instance
                              .collection('todos')
                              .where('routineId', isEqualTo: todo['routineId'])
                              .get();

                          for (var d in querySnapshot.docs) {
                            await d.reference.update({
                              'memo': FieldValue.delete(),
                            });
                          }
                        } else {
                          // 일반 할일인 경우 해당 할일만 메모 삭제
                          await FirebaseFirestore.instance
                              .collection('todos')
                              .doc(docId)
                              .update({'memo': FieldValue.delete()});
                        }

                        Navigator.pop(context);

                        // 성공 스낵바
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text(
                              '메모가 삭제되었습니다',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            backgroundColor: Colors.white,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              side: BorderSide(color: Colors.grey[200]!),
                            ),
                            elevation: 0,
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text(
                              '메모 삭제에 실패했습니다',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            backgroundColor: Colors.white,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              side: BorderSide(color: Colors.grey[200]!),
                            ),
                            elevation: 0,
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        );
                      }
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
              padding: EdgeInsets.fromLTRB(
                24,
                0,
                24,
                MediaQuery.of(context).viewInsets.bottom + 32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Memo input
                  Text(
                    '메모 내용',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[500],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      border: Border.all(color: Colors.grey[100]!),
                    ),
                    child: TextField(
                      controller: memoController,
                      maxLines: 6,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w300,
                        color: Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: '메모를 입력하세요',
                        hintStyle: TextStyle(
                          color: Colors.grey[400],
                          fontWeight: FontWeight.w300,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(16),
                      ),
                      autofocus: true,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[200]!),
                              color: Colors.white,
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
                        child: GestureDetector(
                          onTap: () async {
                            try {
                              // 루틴 할일인 경우 관련된 모든 루틴 할일의 메모 수정
                              if (todo['isRoutine'] == true &&
                                  todo['routineId'] != null) {
                                final querySnapshot = await FirebaseFirestore
                                    .instance
                                    .collection('todos')
                                    .where(
                                      'routineId',
                                      isEqualTo: todo['routineId'],
                                    )
                                    .get();

                                for (var doc in querySnapshot.docs) {
                                  await doc.reference.update({
                                    'memo': memoController.text.trim(),
                                  });
                                }
                              } else {
                                // 일반 할일인 경우 해당 할일만 수정
                                await FirebaseFirestore.instance
                                    .collection('todos')
                                    .doc(docId)
                                    .update({
                                      'memo': memoController.text.trim(),
                                    });
                              }
                              Navigator.pop(context);

                              // 성공 스낵바
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text(
                                    '메모가 저장되었습니다',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.w300,
                                    ),
                                  ),
                                  backgroundColor: Colors.white,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    side: BorderSide(color: Colors.grey[200]!),
                                  ),
                                  elevation: 0,
                                  margin: const EdgeInsets.all(16),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text(
                                    '메모 저장에 실패했습니다',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.w300,
                                    ),
                                  ),
                                  backgroundColor: Colors.white,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    side: BorderSide(color: Colors.grey[200]!),
                                  ),
                                  elevation: 0,
                                  margin: const EdgeInsets.all(16),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                              );
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: const BoxDecoration(
                              color: Colors.black,
                            ),
                            child: Text(
                              '저장',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Safe area bottom
            Container(height: 32, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
