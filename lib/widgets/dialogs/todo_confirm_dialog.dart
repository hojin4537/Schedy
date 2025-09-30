import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firebase_services.dart';

/// 할일 확인 및 수정 다이얼로그 컴포넌트
class TodoConfirmDialog extends StatefulWidget {
  final Map<String, dynamic> parsed_result;
  final VoidCallback? on_success;

  const TodoConfirmDialog({
    super.key,
    required this.parsed_result,
    this.on_success,
  });

  @override
  State<TodoConfirmDialog> createState() => _TodoConfirmDialogState();
}

class _TodoConfirmDialogState extends State<TodoConfirmDialog> {
  late TextEditingController _summary_controller;
  late DateTime _selected_date;
  late TimeOfDay _selected_time;
  String? _selected_category;
  Color _selected_color = Colors.grey;
  List<Map<String, dynamic>> _user_categories = [];
  bool _is_loading = true;

  @override
  void initState() {
    super.initState();
    _summary_controller = TextEditingController(
      text: widget.parsed_result['summary'] ?? '',
    );
    _selected_date = DateTime.tryParse(widget.parsed_result['date'] ?? '') ?? DateTime.now();
    
    final time_str = widget.parsed_result['time'];
    if (time_str != null) {
      final parts = time_str.split(':');
      _selected_time = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } else {
      _selected_time = TimeOfDay.now();
    }
    
    _selected_category = widget.parsed_result['category'];
    _load_user_categories();
  }

  Future<void> _load_user_categories() async {
    try {
      final categories = await getUserCategories();
      setState(() {
        _user_categories = categories;
        if (_selected_category != null) {
          final category_exists = categories.any(
            (cat) => cat['name'] == _selected_category,
          );
          if (!category_exists && categories.isNotEmpty) {
            _selected_category = categories.first['name'];
          }
        } else if (categories.isNotEmpty) {
          _selected_category = categories.first['name'];
        }
        if (_selected_category != null) {
          Map<String, dynamic> selected_cat = {'color': Colors.grey.value};
          for (final cat in categories) {
            if (cat['name'] == _selected_category) {
              selected_cat = cat;
              break;
            }
          }
          _selected_color = Color(selected_cat['color']);
        }
        _is_loading = false;
      });
    } catch (e) {
      setState(() {
        _selected_color = Colors.grey;
        _is_loading = false;
      });
    }
  }

  @override
  void dispose() {
    _summary_controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
    );

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: _is_loading
            ? const SizedBox(
                height: 120,
                child: Center(
                  child: const SizedBox.shrink(), // 로딩 상태는 전역에서 처리
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '할일 확인',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _summary_controller,
                    style: const TextStyle(color: Colors.black, fontSize: 16),
                    decoration: InputDecoration(
                      labelText: '할일 내용',
                      labelStyle: TextStyle(color: Colors.grey[700]),
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: border,
                      enabledBorder: border,
                      focusedBorder: border.copyWith(
                        borderSide: const BorderSide(color: Colors.black, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _selected_date,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                              builder: (context, child) => Theme(
                                data: ThemeData.light().copyWith(
                                  colorScheme: const ColorScheme.light(
                                    primary: Colors.black,
                                    onPrimary: Colors.white,
                                    surface: Colors.white,
                                    onSurface: Colors.black,
                                  ),
                                  dialogBackgroundColor: Colors.white,
                                ),
                                child: child!,
                              ),
                            );
                            if (picked != null) setState(() => _selected_date = picked);
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: '날짜',
                              labelStyle: TextStyle(color: Colors.grey[700]),
                              filled: true,
                              fillColor: Colors.grey[100],
                              border: border,
                              enabledBorder: border,
                              focusedBorder: border.copyWith(
                                borderSide: const BorderSide(
                                  color: Colors.black,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: Text(
                              '${_selected_date.year}-${_selected_date.month.toString().padLeft(2, '0')}-${_selected_date.day.toString().padLeft(2, '0')}',
                              style: const TextStyle(color: Colors.black),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: _selected_time,
                              builder: (context, child) => Theme(
                                data: ThemeData.light().copyWith(
                                  colorScheme: const ColorScheme.light(
                                    primary: Colors.black,
                                    onPrimary: Colors.white,
                                    surface: Colors.white,
                                    onSurface: Colors.black,
                                  ),
                                  dialogBackgroundColor: Colors.white,
                                ),
                                child: child!,
                              ),
                            );
                            if (picked != null) setState(() => _selected_time = picked);
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: '시간',
                              labelStyle: TextStyle(color: Colors.grey[700]),
                              filled: true,
                              fillColor: Colors.grey[100],
                              border: border,
                              enabledBorder: border,
                              focusedBorder: border.copyWith(
                                borderSide: const BorderSide(
                                  color: Colors.black,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: Text(
                              _selected_time.format(context),
                              style: const TextStyle(color: Colors.black),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selected_category,
                    dropdownColor: Colors.white,
                    iconEnabledColor: Colors.black,
                    style: const TextStyle(color: Colors.black, fontSize: 16),
                    items: _user_categories
                        .map<DropdownMenuItem<String>>(
                          (cat) => DropdownMenuItem<String>(
                            value: cat['name'],
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: Color(cat['color']),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  cat['name'],
                                  style: const TextStyle(color: Colors.black),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selected_category = v),
                    decoration: InputDecoration(
                      labelText: '카테고리',
                      labelStyle: TextStyle(color: Colors.grey[700]),
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: border,
                      enabledBorder: border,
                      focusedBorder: border.copyWith(
                        borderSide: const BorderSide(color: Colors.black, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.black,
                        ),
                        child: const Text(
                          '취소',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                        onPressed: _selected_category == null
                            ? null
                            : () async {
                                try {
                                  final uid = FirebaseAuth.instance.currentUser?.uid;
                                  if (uid == null) {
                                    // context가 여전히 mounted 상태인지 확인
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: const Text('로그인이 필요합니다'),
                                          backgroundColor: Colors.white.withOpacity(0.5),
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                            side: BorderSide(
                                              color: Colors.grey[200]!,
                                              width: 1,
                                            ),
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                          margin: const EdgeInsets.all(16),
                                        ),
                                      );
                                    }
                                    return;
                                  }

                                  // 날짜와 시간을 결합
                                  final date_time = DateTime(
                                    _selected_date.year,
                                    _selected_date.month,
                                    _selected_date.day,
                                    _selected_time.hour,
                                    _selected_time.minute,
                                  );

                                  // 선택된 카테고리의 ID 찾기
                                  Map<String, dynamic> selected_cat = {
                                    'id': null,
                                    'color': Colors.grey.value,
                                  };
                                  for (final cat in _user_categories) {
                                    if (cat['name'] == _selected_category) {
                                      selected_cat = cat;
                                      break;
                                    }
                                  }

                                  await saveParsedTodo(
                                    title: _summary_controller.text.trim(),
                                    date: date_time.toIso8601String(),
                                    categoryId: selected_cat['id'],
                                    categoryName: _selected_category,
                                    categoryColor: selected_cat['color'],
                                    time: '${_selected_time.hour.toString().padLeft(2, '0')}:${_selected_time.minute.toString().padLeft(2, '0')}',
                                  );

                                  Navigator.of(context).pop();
                                  // context가 여전히 mounted 상태인지 확인
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('할일이 등록되었습니다')),
                                    );
                                  }
                                  
                                  widget.on_success?.call();
                                } catch (e) {
                                  // context가 여전히 mounted 상태인지 확인
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('할일 등록에 실패했습니다: $e'),
                                        backgroundColor: Colors.red[600],
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                }
                              },
                        child: const Text(
                          '등록',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
