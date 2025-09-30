import 'package:flutter/material.dart';

/// 재사용 가능한 자연어 입력 다이얼로그 컴포넌트
class NaturalLanguageInputDialog extends StatefulWidget {
  final String title;
  final String hint_text;
  final String confirm_button_text;
  final Function(String) on_confirm;
  final VoidCallback? on_cancel;
  final bool is_loading;

  const NaturalLanguageInputDialog({
    super.key,
    required this.title,
    required this.hint_text,
    required this.confirm_button_text,
    required this.on_confirm,
    this.on_cancel,
    this.is_loading = false,
  });

  @override
  State<NaturalLanguageInputDialog> createState() => _NaturalLanguageInputDialogState();
}

class _NaturalLanguageInputDialogState extends State<NaturalLanguageInputDialog> {
  late TextEditingController _text_controller;

  @override
  void initState() {
    super.initState();
    _text_controller = TextEditingController();
  }

  @override
  void dispose() {
    _text_controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
              widget.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black,
                fontFamily: "GothicA1",
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _text_controller,
              style: const TextStyle(
                fontFamily: "GothicA1",
                fontSize: 16,
              ),
              decoration: InputDecoration(
                hintText: widget.hint_text,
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
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: widget.on_cancel ?? () => Navigator.of(context).pop(),
                  child: Text(
                    '닫기',
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontFamily: "GothicA1",
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: widget.is_loading
                      ? null
                      : () {
                          final text = _text_controller.text.trim();
                          if (text.isNotEmpty) {
                            widget.on_confirm(text);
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
                  child: widget.is_loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(widget.confirm_button_text),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
