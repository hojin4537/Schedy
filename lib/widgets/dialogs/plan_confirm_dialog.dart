import 'package:flutter/material.dart';
import '../../services/firebase_services.dart';

/// 일정 확인 및 수정 다이얼로그 컴포넌트
class PlanConfirmDialog extends StatefulWidget {
  final Map<String, dynamic> parsed_result;
  final VoidCallback? on_success;

  const PlanConfirmDialog({
    super.key,
    required this.parsed_result,
    this.on_success,
  });

  @override
  State<PlanConfirmDialog> createState() => _PlanConfirmDialogState();
}

class _PlanConfirmDialogState extends State<PlanConfirmDialog> {
  late TextEditingController _title_controller;
  late DateTime _start_date;
  late DateTime _end_date;
  late TimeOfDay _start_time;
  late TimeOfDay _end_time;
  Color _selected_color = Colors.amber;

  @override
  void initState() {
    super.initState();
    _title_controller = TextEditingController(text: widget.parsed_result['title'] ?? '');

    // 시작일과 종료일 설정
    _start_date = DateTime.tryParse(widget.parsed_result['start'] ?? '') ?? DateTime.now();
    _end_date = DateTime.tryParse(widget.parsed_result['end'] ?? '') ?? _start_date;

    // 시작 시간과 종료 시간 설정
    final start_time_str = widget.parsed_result['startTime'] ?? '00:00';
    final end_time_str = widget.parsed_result['endTime'] ?? '00:00';

    final start_parts = start_time_str.split(':');
    _start_time = TimeOfDay(
      hour: int.parse(start_parts[0]),
      minute: int.parse(start_parts[1]),
    );

    final end_parts = end_time_str.split(':');
    _end_time = TimeOfDay(
      hour: int.parse(end_parts[0]),
      minute: int.parse(end_parts[1]),
    );
  }

  @override
  void dispose() {
    _title_controller.dispose();
    super.dispose();
  }

  Future<void> _select_start_time() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _start_time,
    );
    if (picked != null && picked != _start_time) {
      setState(() {
        _start_time = picked;
      });
    }
  }

  Future<void> _select_end_time() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _end_time,
    );
    if (picked != null && picked != _end_time) {
      setState(() {
        _end_time = picked;
      });
    }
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
            const Text(
              '일정으로 등록할까요?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: "GothicA1",
              ),
            ),
            if (widget.parsed_result['repeat'] != null) ...[
              const SizedBox(height: 8),
              Text(
                widget.parsed_result['end'] != null
                    ? '반복 일정은 지정된 종료일까지 반복되며, 언제든지 중지하거나 삭제할 수 있습니다.'
                    : '반복 일정은 무한히 반복되며, 언제든지 중지하거나 삭제할 수 있습니다.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 20),

            // 반복 일정 정보 표시 (반복인 경우에만)
            if (widget.parsed_result['repeat'] != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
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
                        const SizedBox(width: 8),
                        Text(
                          '${widget.parsed_result['repeat']} 반복',
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '시작일: ${widget.parsed_result['start']}',
                      style: TextStyle(color: Colors.blue[700], fontSize: 12),
                    ),
                    Text(
                      widget.parsed_result['end'] != null
                          ? '종료일: ${widget.parsed_result['end']}'
                          : '종료일: 지정 없음 (무한 반복)',
                      style: TextStyle(color: Colors.blue[700], fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 제목 입력
            TextField(
              controller: _title_controller,
              decoration: InputDecoration(
                labelText: '일정 제목',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.black, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 시작일 선택
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _start_date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                );
                if (picked != null) setState(() => _start_date = picked);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: '시작일',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.black, width: 2),
                  ),
                ),
                child: Text(
                  '${_start_date.year}-${_start_date.month.toString().padLeft(2, '0')}-${_start_date.day.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 종료일 선택
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _end_date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                );
                if (picked != null) setState(() => _end_date = picked);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: '종료일',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.black, width: 2),
                  ),
                ),
                child: Text(
                  widget.parsed_result['end'] != null
                      ? '${_end_date.year}-${_end_date.month.toString().padLeft(2, '0')}-${_end_date.day.toString().padLeft(2, '0')}'
                      : '지정 없음 (무한 반복)',
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 시작 시간 선택
            InkWell(
              onTap: _select_start_time,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: '시작 시간',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.black, width: 2),
                  ),
                ),
                child: Text(
                  '${_start_time.hour.toString().padLeft(2, '0')}:${_start_time.minute.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 종료 시간 선택
            InkWell(
              onTap: _select_end_time,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: '종료 시간',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.black, width: 2),
                  ),
                ),
                child: Text(
                  '${_end_time.hour.toString().padLeft(2, '0')}:${_end_time.minute.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 색상 선택
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '색상',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    Colors.amber,
                    Colors.red,
                    Colors.blue,
                    Colors.green,
                    Colors.purple,
                    Colors.orange,
                    Colors.pink,
                    Colors.teal,
                  ].map((color) {
                    final is_selected = _selected_color == color;
                    return GestureDetector(
                      onTap: () => setState(() => _selected_color = color),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: is_selected ? Colors.black : Colors.grey[300]!,
                            width: is_selected ? 3 : 1,
                          ),
                        ),
                        child: is_selected
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 20,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    '취소',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      // 시작일과 시작 시간 결합
                      final start_date_time = DateTime(
                        _start_date.year,
                        _start_date.month,
                        _start_date.day,
                        _start_time.hour,
                        _start_time.minute,
                      );

                      // 종료일과 종료 시간 결합
                      final end_date_time = DateTime(
                        _end_date.year,
                        _end_date.month,
                        _end_date.day,
                        _end_time.hour,
                        _end_time.minute,
                      );

                      await savePlan(
                        title: _title_controller.text.trim(),
                        memo: null, // 자연어 입력 시 메모는 null
                        start: start_date_time,
                        end: widget.parsed_result['end'] != null ? end_date_time : null,
                        color: _selected_color.value,
                        repeat: widget.parsed_result['repeat'],
                        categoryId: widget.parsed_result['categoryId'],
                        categoryName: widget.parsed_result['categoryName'],
                        categoryColor: widget.parsed_result['categoryColor'],
                      );

                      Navigator.of(context).pop();

                      // 성공 메시지 표시
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text(
                              '일정이 등록되었습니다. 캘린더에서 확인해보세요!',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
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
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      }
                      
                      widget.on_success?.call();
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('일정 등록에 실패했습니다: $e'),
                            backgroundColor: Colors.red[600],
                            duration: const Duration(seconds: 2),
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
                  child: const Text('확인'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
