import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_app_bar.dart';

class CategoryEditPage extends StatefulWidget {
  final String docId;
  final String initialName;
  final int initialColorValue;

  const CategoryEditPage({
    super.key,
    required this.docId,
    required this.initialName,
    required this.initialColorValue,
  });

  @override
  State<CategoryEditPage> createState() => _CategoryEditPageState();
}

class _CategoryEditPageState extends State<CategoryEditPage> {
  final TextEditingController _nameController = TextEditingController();
  late Color _selectedColor;

  // 감도 있는 16색 팔레트 (8개씩 한 줄: 세트 느낌)
  // Row 1: Warm (레드~핑크 계열)
  final List<Color> _colorPalette = const [
    Color(0xFF344F1F), // red-500
    Color(0xFFFF4991A), // orange-500
    Color(0xFFF2EAD3), // amber-500
    Color(0xFFF9F5F0), // yellow-500
    // Row 2: Cool (라임~인디고 계열)
    Color(0xFFFFD5D5), // rose-400
    Color(0xFFFDAAAA), // pink-400
    Color(0xFF3A6F43), // fuchsia-500
    Color(0xFF59AC77), // orange-700 (톤다운 포인트)
    // Row 3: Cool (라임~인디고 계열)
    Color(0xFFFFF8E8), // lime-400
    Color(0xFFF08B51), // green-500
    Color(0xFFBB6653), // emerald-500
    Color(0xFFDEE8CE), // teal-500
    // Row 4: Cool (라임~인디고 계열)
    Color(0xFFFF9898), // cyan-500
    Color(0xFFFFAAAA), // sky-400
    Color(0xFFFFD586), // blue-500
    Color(0xFFFFE99A), // indigo-500
  ];

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.initialName;
    _selectedColor = Color(widget.initialColorValue);
    _nameController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        isSubPage: true,
        centerTitle: '카테고리 수정',
        showSearchButton: false,
        actions: [
          TextButton(
            onPressed: _update,
            child: const Text(
              '완료',
              style: TextStyle(
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 섹션: 카테고리 이름
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 0.0,
                  horizontal: 8.0,
                ),
                child: Text(
                  '카테고리 이름',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFAEAEB2),
                    fontFamily: 'Pretendard',
                    height: 1.571,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    child: TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        hintText: '새로운 카테고리 이름',
                        hintStyle: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 0,
                          vertical: 4,
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                        fontFamily: 'Pretendard',
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
              // 섹션: 색상
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 0.0,
                  horizontal: 8.0,
                ),
                child: Text(
                  '색상',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFAEAEB2),
                    fontFamily: 'Pretendard',
                    height: 1.571,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text(
                            '색상을 선택하세요',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 1.8,
                              ),
                          itemCount: _colorPalette.length,
                          itemBuilder: (context, index) {
                            final color = _colorPalette[index];
                            final bool isSelected =
                                color.value == _selectedColor.value;
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedColor = color),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                transform: Matrix4.identity()
                                  ..scale(isSelected ? 1.08 : 1.0),
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(color: _selectedColor),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '선택된 색상',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _update() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('categories')
          .doc(widget.docId)
          .update({
            'name': name,
            'color': _selectedColor.value,
            'updatedAt': FieldValue.serverTimestamp(),
          });
      // context가 여전히 mounted 상태인지 확인
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              '카테고리가 수정되었습니다',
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        );
      }
      Navigator.pop(context);
    } catch (e) {
      // context가 여전히 mounted 상태인지 확인
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '카테고리 수정에 실패했습니다: $e',
              style: const TextStyle(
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        );
      }
    }
  }
}

// Removed legacy centered labels and black tag components (unreferenced after UI unification)
