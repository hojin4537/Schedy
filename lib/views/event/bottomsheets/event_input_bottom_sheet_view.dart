import 'package:flutter/material.dart';
import '../../../viewmodels/event/event_creation_viewmodel.dart';
import '../../../viewmodels/todo/todo_category_viewmodel.dart';
import '../../../models/category/category_model.dart';
import '../../../widgets/time_tagging_controller.dart';

class EventInputBottomSheetView extends StatefulWidget {
  final Future<void> Function(String, DateTime, String?, Map<String, dynamic>?)
  onSubmit;
  final DateTime selectedDay;

  const EventInputBottomSheetView({
    super.key,
    required this.onSubmit,
    required this.selectedDay,
  });

  @override
  State<EventInputBottomSheetView> createState() =>
      _EventInputBottomSheetViewState();
}

class _EventInputBottomSheetViewState extends State<EventInputBottomSheetView> {
  final TimeTaggingController _controller = TimeTaggingController();
  final EventCreationViewModel _viewModel = EventCreationViewModel();
  final TodoCategoryViewModel _categoryViewModel = TodoCategoryViewModel();
  bool _isSubmitting = false;
  String? _selectedCategoryId;
  List<CategoryModel> _categories = [];

  // Step 1 -> Step 2 인라인 확장 상태
  bool _isStep1Complete = false;
  String _title = '';
  String? _startTime; // HH:MM
  String? _endTime; // HH:MM
  DateTime? _endDate; // 선택된 날짜 기준 기본 동일일

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_onViewModelChanged);
    _loadCategories();
  }

  void _onViewModelChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadCategories() async {
    final categoriesStream = _categoryViewModel.getUserCategoriesStream();
    final categories = await categoriesStream.first;
    setState(() {
      _categories = categories;
      // 기본적으로 '일반' 카테고리 선택
      _selectedCategoryId = categories.firstWhere((cat) => cat.isGeneral).id;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;

    // Step 1: 제목 + 시작시간 인식 단계
    if (!_isStep1Complete) {
      final data = _controller.todoData;
      final text = (data['text'] ?? '').toString().trim();
      final dynamic timeRaw = data['time'];
      final String? time = timeRaw == null ? null : timeRaw.toString(); // HH:MM

      if (text.isEmpty) return;

      setState(() {
        _title = text;
        _startTime = time;
        _endTime = _computeEndTime(time, const Duration(hours: 1));
        _endDate = widget.selectedDay;
        _isStep1Complete = true;
      });
      // Debug: Step1 extraction summary
      // ignore: avoid_print
      print(
        '[EventInput] Step1 complete: title="$_title", startTime="$_startTime", endTime(default)="$_endTime", endDate="$_endDate"',
      );
      return;
    }

    // Step 2: 최종 제출
    setState(() => _isSubmitting = true);
    try {
      final result = {
        'title': _title,
        'startDate': widget.selectedDay.toIso8601String(),
        'endDate': (_endDate ?? widget.selectedDay).toIso8601String(),
        'startTime': _startTime,
        'endTime': _endTime,
      };

      // Debug: Final payload before onSubmit
      // ignore: avoid_print
      print('[EventInput] onSubmit payload: ' + result.toString());

      await widget.onSubmit(
        _title,
        widget.selectedDay,
        _selectedCategoryId,
        result,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('일정 생성에 실패했습니다: $e')));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String? _computeEndTime(String? startHHmm, Duration add) {
    if (startHHmm == null || startHHmm.isEmpty) return null;
    try {
      final parts = startHHmm.split(':');
      final h = int.parse(parts[0]);
      final m = int.parse(parts[1]);
      final base = DateTime(2024, 1, 1, h, m);
      final end = base.add(add);
      final hh = end.hour.toString().padLeft(2, '0');
      final mm = end.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickEndTime() async {
    final initial = _endTime ?? _startTime ?? '15:00';
    final parts = initial.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      ),
    );
    if (picked != null) {
      setState(() {
        _endTime =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? widget.selectedDay,
      firstDate: DateTime(widget.selectedDay.year - 1),
      lastDate: DateTime(widget.selectedDay.year + 2),
    );
    if (picked != null) {
      setState(() {
        _endDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          color: Colors.white,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 카테고리 선택 영역
              if (_categories.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: _categories.map((category) {
                        final isSelected = category.id == _selectedCategoryId;

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedCategoryId = category.id;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.black
                                    : Colors.grey[100],
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.grey[200]!,
                                  width: 1,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              constraints: const BoxConstraints(minHeight: 32),
                              child: Align(
                                alignment: Alignment.center,
                                child: Text(
                                  category.name,
                                  style: TextStyle(
                                    fontFamily: 'Pretendard',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? Colors.white
                                        : (category.name == '일반'
                                              ? Colors.black
                                              : category.color),
                                  ),
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.visible,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
              // 인라인 Step 2: 종료 시간/날짜만 수정 (텍스트필드 위, 카테고리 바로 아래)
              if (_isStep1Complete) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    children: [
                      // 종료 시간
                      GestureDetector(
                        onTap: _pickEndTime,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange[50],
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFFE0B2)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('종료 '),
                              Text(
                                _endTime ?? '-',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.edit,
                                size: 14,
                                color: Colors.orange,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // 종료 날짜
                      GestureDetector(
                        onTap: _pickEndDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFC8E6C9)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('날짜 '),
                              Text(
                                _formatDate(_endDate ?? widget.selectedDay),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.edit_calendar,
                                size: 14,
                                color: Colors.green,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // 텍스트 입력 영역 (기존 패딩 유지)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: TextField(
                          controller: _controller,
                          autofocus: true,
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.done,
                          textAlignVertical: TextAlignVertical.center,
                          style: const TextStyle(
                            fontFamily: 'Pretendard',
                            color: Colors.black,
                            fontSize: 14,
                          ),
                          minLines: 1,
                          maxLines: 1,
                          decoration: InputDecoration(
                            hintText: _isStep1Complete
                                ? '필요 시 종료 시간/날짜를 아래에서 수정하세요'
                                : '예) 오후 2시 회의',
                            hintStyle: const TextStyle(
                              fontFamily: 'Pretendard',
                              fontSize: 14,
                              color: Color(0xFFAEAEB2),
                            ),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            filled: true,
                            fillColor: Color(0xFFF2F2F7),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 36,
                      width: 36,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _handleSubmit,
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          shape: const CircleBorder(),
                          elevation: 0,
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                _isStep1Complete
                                    ? Icons.check
                                    : Icons.arrow_forward,
                                size: 18,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              // (하단) 중복 노출 제거됨
              // 로딩 상태 표시
              if (_viewModel.isLoading) ...[
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'AI가 일정을 분석하고 있습니다...',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
              // 에러 메시지 표시
              if (_viewModel.errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.red[200]!),
                    ),
                    child: Text(
                      _viewModel.errorMessage!,
                      style: TextStyle(color: Colors.red[700], fontSize: 12),
                    ),
                  ),
                ),
              ],
              // 최종 액션 버튼 (Step2 완료 후 노출)
              if (_isStep1Complete) ...[
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            '일정 생성',
                            style: TextStyle(
                              fontFamily: 'Pretendard',
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
  }
}
