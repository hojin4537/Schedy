import 'package:flutter/material.dart';
import '../../widgets/time_tagging_controller.dart';
import '../../viewmodels/todo/todo_viewmodel.dart';

class TodoInputBottomSheetView extends StatefulWidget {
  final Future<void> Function(String, String?, DateTime, String?) onSubmit;
  final DateTime selectedDay;
  final String? selectedCategoryId;

  const TodoInputBottomSheetView({
    super.key,
    required this.onSubmit,
    required this.selectedDay,
    this.selectedCategoryId,
  });

  @override
  State<TodoInputBottomSheetView> createState() =>
      _TodoInputBottomSheetViewState();
}

class _TodoInputBottomSheetViewState extends State<TodoInputBottomSheetView> {
  final TimeTaggingController _controller = TimeTaggingController();
  final TodoViewModel _todoViewModel = TodoViewModel();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _controller.dispose();
    _todoViewModel.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final todoData = _controller.todoData;
    final text = todoData['text'] ?? '';
    final time = todoData['time'];

    if (text.isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      await widget.onSubmit(
        text,
        widget.selectedCategoryId,
        widget.selectedDay,
        time,
      );
    } catch (e) {
      await widget.onSubmit(
        text,
        widget.selectedCategoryId,
        widget.selectedDay,
        null,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          color: Colors.white,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 텍스트 입력 영역
              Row(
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
                          hintText: '예) 오후 3시 과제 제출',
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
            ],
          ),
        ),
      ),
    );
  }
}
