import 'package:flutter/material.dart';
import '../../../viewmodels/event/event_creation_viewmodel.dart';
import '../../../viewmodels/todo/todo_category_viewmodel.dart';
import '../../../models/category/category_model.dart';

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
  final TextEditingController _controller = TextEditingController();
  final EventCreationViewModel _viewModel = EventCreationViewModel();
  final TodoCategoryViewModel _categoryViewModel = TodoCategoryViewModel();
  bool _isSubmitting = false;
  String? _selectedCategoryId;
  List<CategoryModel> _categories = [];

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
    final text = _controller.text.trim();
    if (text.isEmpty || _isSubmitting) return;

    print('=== EventInputBottomSheetView _handleSubmit ===');
    print(
      '텍스트: $text, 날짜: ${widget.selectedDay} (타입: ${widget.selectedDay.runtimeType})',
    );
    print('선택된 카테고리 ID: $_selectedCategoryId');

    setState(() => _isSubmitting = true);

    try {
      // 자연어 파싱 시도
      print('자연어 파싱 시작...');
      final parseSuccess = await _viewModel.parseEventText(text);
      print('파싱 결과: $parseSuccess');

      if (parseSuccess && _viewModel.parsedResult != null) {
        // 파싱된 결과로 일정 생성
        final result = _viewModel.parsedResult!;
        final title = result['title'] ?? text;
        print('파싱된 결과 사용 - title: $title');
        print('전달할 카테고리 ID: $_selectedCategoryId');

        await widget.onSubmit(
          title,
          widget.selectedDay,
          _selectedCategoryId,
          result,
        );
      } else {
        // 파싱 실패 시 기본 텍스트로 일정 생성
        print('파싱 실패, 기본 텍스트 사용');
        print('전달할 카테고리 ID: $_selectedCategoryId');

        await widget.onSubmit(
          text,
          widget.selectedDay,
          _selectedCategoryId,
          null,
        );
      }
    } catch (e) {
      print('_handleSubmit 오류: $e (타입: ${e.runtimeType})');
      // 에러 처리
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('일정 생성에 실패했습니다: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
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
                            hintText: 'AI로 일정을 생성하세요..',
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
                            : const Icon(Icons.arrow_upward, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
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
            ],
          ),
        ),
      ),
    );
  }
}
