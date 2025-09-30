import 'package:flutter/material.dart';

import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firebase_services.dart';
// import '../../playground/natural_language_input/gemini_api_service.dart';

// 할일 추가 다이얼로그
void showTodoAddDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) {
      TextEditingController _todoController = TextEditingController();
      bool isLoading = false;
      return StatefulBuilder(
        builder: (context, setState) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '자연어로 할일 등록',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                      fontFamily: "GothicA1",
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 24),
                  TextField(
                    controller: _todoController,
                    style: TextStyle(fontFamily: "GothicA1", fontSize: 16),
                    decoration: InputDecoration(
                      hintText: '예) 내일 오후 5시, 현균이 과외',
                      hintStyle: TextStyle(
                        color: Colors.grey[500],
                        fontFamily: "GothicA1",
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    autofocus: true,
                  ),
                  SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: Text(
                          '닫기',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontFamily: "GothicA1",
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: isLoading
                            ? null
                            : () async {
                                print('=== 등록 버튼 클릭 ===');
                                print(
                                  '입력된 텍스트: "${_todoController.text.trim()}"',
                                );

                                setState(() => isLoading = true);
                                print('로딩 상태 시작');

                                // TODO: playground 기능이 주석처리되어 임시로 비활성화
                                // final result = await parseTodoWithGemini(
                                //   _todoController.text.trim(),
                                // );

                                // 임시 구현: 기본 텍스트를 할일로 설정
                                final result = {
                                  'title': _todoController.text.trim(),
                                  'date': DateTime.now().toIso8601String(),
                                  'time': '00:00',
                                  'category': '일반',
                                  'summary': _todoController.text.trim(),
                                };
                                print('임시 파싱 결과: $result');

                                setState(() => isLoading = false);
                                print('로딩 상태 종료');

                                if (result.isNotEmpty) {
                                  print('파싱 성공 - 확인 다이얼로그 표시');
                                  Navigator.of(context).pop();
                                  showDialog(
                                    context: context,
                                    builder: (context) =>
                                        TodoConfirmDialog(result: result),
                                  );
                                } else {
                                  print('파싱 실패 - 스낵바 표시');
                                  // context가 여전히 mounted 상태인지 확인
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('AI 파싱 실패! 다시 시도해보세요.'),
                                      ),
                                    );
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                        child: isLoading
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text('등록'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

// 할일 확인 다이얼로그
class TodoConfirmDialog extends StatefulWidget {
  final Map<String, dynamic> result;
  const TodoConfirmDialog({required this.result});

  @override
  State<TodoConfirmDialog> createState() => _TodoConfirmDialogState();
}

class _TodoConfirmDialogState extends State<TodoConfirmDialog> {
  late TextEditingController summaryController;
  late DateTime date;
  late TimeOfDay time;
  String? selectedCategory;
  Color selectedColor = Colors.grey;
  List<Map<String, dynamic>> userCategories = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    summaryController = TextEditingController(
      text: widget.result['summary'] ?? '',
    );
    date = DateTime.tryParse(widget.result['date'] ?? '') ?? DateTime.now();

    // 시간 설정
    final timeStr = widget.result['time'];
    if (timeStr != null) {
      final parts = timeStr.split(':');
      time = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } else {
      time = TimeOfDay.now();
    }

    // 파싱된 카테고리로 초기 설정
    selectedCategory = widget.result['category'];

    // 사용자 카테고리 로드
    _loadUserCategories();
  }

  Future<void> _loadUserCategories() async {
    try {
      final categories = await getUserCategories();
      setState(() {
        userCategories = categories;

        // 파싱된 카테고리가 사용자 카테고리에 있는지 확인
        if (selectedCategory != null) {
          final categoryExists = categories.any(
            (cat) => cat['name'] == selectedCategory,
          );
          if (!categoryExists && categories.isNotEmpty) {
            // 파싱된 카테고리가 없으면 첫 번째 카테고리로 설정
            selectedCategory = categories.first['name'];
          }
        } else if (categories.isNotEmpty) {
          // 파싱된 카테고리가 없으면 첫 번째 카테고리로 설정
          selectedCategory = categories.first['name'];
        }

        // 색상 설정
        if (selectedCategory != null) {
          Map<String, dynamic> selectedCat = {'color': Colors.grey.value};
          for (final cat in categories) {
            if (cat['name'] == selectedCategory) {
              selectedCat = cat;
              break;
            }
          }
          selectedColor = Color(selectedCat['color']);
        }

        isLoading = false;
      });
    } catch (e) {
      print('카테고리 로드 실패: $e');
      setState(() {
        selectedColor = Colors.grey;
        isLoading = false;
      });
    }
  }

  Future<void> _selectTime() async {
    // 루틴인 경우 시간 수정 불가
    if (widget.result['isRoutine'] == true) return;

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: time,
    );
    if (picked != null && picked != time) {
      setState(() {
        time = picked;
      });
    }
  }

  void _selectCategory(String category) {
    print('카테고리 선택: $category');
    print('이전 선택된 카테고리: $selectedCategory');

    setState(() {
      selectedCategory = category;

      // firstWhere 대신 다른 방법 사용
      Map<String, dynamic> selectedCat = {'color': Colors.grey.value};
      for (final cat in userCategories) {
        if (cat['name'] == category) {
          selectedCat = cat;
          break;
        }
      }

      selectedColor = Color(selectedCat['color']);
    });

    print('카테고리 변경 후: $selectedCategory');
    print('색상 변경 후: $selectedColor');
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.result['isRoutine'] == true ? '루틴으로 등록할까요?' : '할일로 등록할까요?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: "GothicA1",
              ),
            ),
            if (widget.result['isRoutine'] == true) ...[
              SizedBox(height: 8),
              Text(
                widget.result['endDate'] != null
                    ? '루틴은 지정된 종료일까지 반복되며, 언제든지 중지하거나 삭제할 수 있습니다.'
                    : '루틴은 무한히 반복되며, 언제든지 중지하거나 삭제할 수 있습니다.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            SizedBox(height: 20),

            // 루틴 정보 표시 (루틴인 경우에만)
            if (widget.result['isRoutine'] == true) ...[
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.repeat, color: Colors.blue[600], size: 20),
                        SizedBox(width: 8),
                        Text(
                          '${widget.result['repeatType']} 반복',
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      '시작일: ${widget.result['date']}',
                      style: TextStyle(color: Colors.blue[700], fontSize: 12),
                    ),
                    Text(
                      widget.result['endDate'] != null
                          ? '종료일: ${widget.result['endDate']}'
                          : '종료일: 없음 (무한 반복)',
                      style: TextStyle(color: Colors.blue[700], fontSize: 12),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),
            ],

            // 제목 입력
            TextField(
              controller: summaryController,
              decoration: InputDecoration(
                labelText: widget.result['isRoutine'] == true
                    ? '루틴 제목'
                    : '할일 제목',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.black, width: 2),
                ),
              ),
            ),
            SizedBox(height: 16),

            // 날짜 선택
            InkWell(
              onTap: widget.result['isRoutine'] == true
                  ? null
                  : () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) setState(() => date = picked);
                    },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: widget.result['isRoutine'] == true
                      ? '루틴 시작일'
                      : '날짜',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.black, width: 2),
                  ),
                  suffixIcon: widget.result['isRoutine'] == true
                      ? Icon(Icons.lock, color: Colors.grey[400], size: 16)
                      : null,
                ),
                child: Text(
                  '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
                  style: widget.result['isRoutine'] == true
                      ? TextStyle(color: Colors.grey[600])
                      : null,
                ),
              ),
            ),
            SizedBox(height: 16),

            // 시간 선택
            InkWell(
              onTap: _selectTime,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: widget.result['isRoutine'] == true
                      ? '루틴 시간'
                      : '시간',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.black, width: 2),
                  ),
                  suffixIcon: widget.result['isRoutine'] == true
                      ? Icon(Icons.lock, color: Colors.grey[400], size: 16)
                      : null,
                ),
                child: Text(
                  '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                  style: widget.result['isRoutine'] == true
                      ? TextStyle(color: Colors.grey[600])
                      : null,
                ),
              ),
            ),
            SizedBox(height: 16),

            // 카테고리 선택
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.result['isRoutine'] == true ? '루틴 카테고리' : '카테고리',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                ),
                SizedBox(height: 8),
                if (isLoading)
                  const SizedBox.shrink() // 로딩 상태는 전역에서 처리
                else if (userCategories.isEmpty)
                  Text(
                    '카테고리가 없습니다. 설정에서 카테고리를 추가해주세요.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 14),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: userCategories.map((category) {
                      final isSelected = selectedCategory == category['name'];
                      final color = Color(category['color']);
                      return GestureDetector(
                        onTap: () => _selectCategory(category['name']),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected ? color : Colors.grey[200],
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? color : Colors.grey[300]!,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            category['name'],
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.grey[700],
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
            SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    '취소',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(width: 8),
                ElevatedButton(
                  onPressed: selectedCategory == null
                      ? null
                      : () async {
                          print('=== 할일 저장 시작 ===');
                          print('날짜: $date');
                          print('시간: $time');
                          print('카테고리: $selectedCategory');
                          print('요약: ${summaryController.text}');

                          try {
                            final uid = FirebaseAuth.instance.currentUser?.uid;
                            if (uid == null) {
                              print('사용자 로그인 상태가 아닙니다');
                              // context가 여전히 mounted 상태인지 확인
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '로그인이 필요합니다',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.w500,
                                        fontSize: 14,
                                      ),
                                    ),
                                    backgroundColor: Colors.white.withOpacity(
                                      0.5,
                                    ),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      side: BorderSide(
                                        color: Colors.grey[200]!,
                                        width: 1,
                                      ),
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    margin: EdgeInsets.all(16),
                                  ),
                                );
                              }
                              return;
                            }

                            // 날짜와 시간을 결합
                            final dateTime = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );

                            // 선택된 카테고리의 ID 찾기
                            Map<String, dynamic> selectedCat = {
                              'id': null,
                              'color': Colors.grey.value,
                            };
                            for (final cat in userCategories) {
                              if (cat['name'] == selectedCategory) {
                                selectedCat = cat;
                                break;
                              }
                            }

                            await saveParsedTodo(
                              title: summaryController.text.trim(),
                              date: dateTime.toIso8601String(),
                              categoryId: selectedCat['id'],
                              categoryName: selectedCategory,
                              categoryColor: selectedCat['color'],
                              time:
                                  '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                            );

                            print('할일 저장 성공');
                            Navigator.of(context).pop();
                            // context가 여전히 mounted 상태인지 확인
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('할일이 등록되었습니다')),
                              );
                            }
                          } catch (e) {
                            print('할일 저장 실패: $e');
                            // context가 여전히 mounted 상태인지 확인
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('할일 등록에 실패했습니다: $e'),
                                  backgroundColor: Colors.red[600],
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: Text('확인'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
