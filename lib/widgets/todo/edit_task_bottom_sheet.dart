import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firebase_services.dart';

class EditTaskBottomSheet extends StatefulWidget {
  final Map<String, dynamic> todo;
  final String docId;

  const EditTaskBottomSheet({
    super.key,
    required this.todo,
    required this.docId,
  });

  @override
  State<EditTaskBottomSheet> createState() => _EditTaskBottomSheetState();
}

class _EditTaskBottomSheetState extends State<EditTaskBottomSheet>
    with SingleTickerProviderStateMixin {
  late TextEditingController _titleController;
  List<Map<String, dynamic>> _categories = [];
  String? _selectedCategoryId;
  bool _isLoading = true;
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.todo['text'] ?? '');
    _selectedCategoryId = widget.todo['categoryId'];
    _titleController.addListener(() {
      setState(() {}); // Rebuild when text changes
    });

    // Animation setup
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0.0, 1.0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );

    _loadCategories();

    // Start animation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await getUserCategories();
      setState(() {
        _categories = categories;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveChanges() async {
    if (_titleController.text.trim().isEmpty) return;

    try {
      // 선택된 카테고리 정보 가져오기
      String? categoryName;
      int? categoryColor;

      if (_selectedCategoryId == null) {
        // 일반 카테고리
        categoryName = '일반';
        categoryColor = 4288585374;
      } else {
        // Firebase 카테고리
        try {
          final selectedCategory = _categories.firstWhere(
            (cat) => cat['id'] == _selectedCategoryId,
          );
          categoryName = selectedCategory['name'] as String;
          categoryColor = selectedCategory['color'] as int;
        } catch (e) {
          // 카테고리를 찾을 수 없는 경우 일반 카테고리로 설정
          categoryName = '일반';
          categoryColor = 4288585374;
        }
      }

      final updates = {
        'text': _titleController.text.trim(),
        'categoryId': _selectedCategoryId,
        'categoryName': categoryName,
        'categoryColor': categoryColor,
      };

      // 루틴 할일인 경우 관련된 모든 루틴 할일 수정
      if (widget.todo['isRoutine'] == true &&
          widget.todo['routineId'] != null) {
        final querySnapshot = await FirebaseFirestore.instance
            .collection('todos')
            .where('routineId', isEqualTo: widget.todo['routineId'])
            .get();

        for (var doc in querySnapshot.docs) {
          await doc.reference.update(updates);
        }

        // 루틴 메타데이터도 수정
        await FirebaseFirestore.instance
            .collection('routines')
            .doc(widget.todo['routineId'])
            .update({'title': _titleController.text.trim()});
      } else {
        // 일반 할일인 경우 해당 할일만 수정
        await FirebaseFirestore.instance
            .collection('todos')
            .doc(widget.docId)
            .update(updates);
      }

      // 수정 바텀시트 닫기
      Navigator.pop(context);
      // 할일 상세 바텀시트도 닫기 (todo_view.dart로 돌아가기)
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('수정 중 오류가 발생했습니다: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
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
                    'EDIT TASK',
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

            // Title
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '할일 수정하기',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w300,
                    color: Colors.grey[900],
                  ),
                ),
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
                  // Task name input
                  Text(
                    '할일 내용',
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
                      controller: _titleController,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w300,
                        color: Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: '할 일을 입력하세요',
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

                  // Category selection
                  Text(
                    '카테고리',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[500],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else
                    _buildCategorySelection(),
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
                          onTap: _titleController.text.trim().isEmpty
                              ? null
                              : _saveChanges,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            decoration: BoxDecoration(
                              color: _titleController.text.trim().isEmpty
                                  ? Colors.grey[100]
                                  : Colors.black,
                            ),
                            child: Text(
                              '저장',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _titleController.text.trim().isEmpty
                                    ? Colors.grey[400]
                                    : Colors.white,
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

  Widget _buildCategorySelection() {
    // 일반 카테고리(null ID)를 항상 첫 번째로 배치
    // Firebase 카테고리 중에서 '일반'이 아닌 것들만 추가
    final allCategories = [
      {'id': null, 'name': '일반', 'color': 4288585374},
      ..._categories.where((cat) => cat['name'] != '일반'),
    ];

    if (allCategories.isEmpty) {
      return const SizedBox.shrink();
    }

    return Row(
      children: allCategories.asMap().entries.map((entry) {
        final index = entry.key;
        final category = entry.value;
        final isSelected = _selectedCategoryId == category['id'];
        final color = Color(category['color'] as int);

        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedCategoryId = category['id'];
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(
                right: index < allCategories.length - 1 ? 12 : 0,
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? color : Colors.white,
                border: Border.all(
                  color: isSelected ? Colors.transparent : Colors.grey[200]!,
                  width: isSelected ? 0 : 1,
                ),
              ),
              child: Text(
                (category['name'] as String).toUpperCase(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey[600],
                  fontSize: 10,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
