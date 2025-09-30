import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../widgets/snackbar_view.dart';
import '../../widgets/custom_app_bar.dart';

class CategorySettingsPage extends StatefulWidget {
  const CategorySettingsPage({super.key});

  @override
  State<CategorySettingsPage> createState() => _CategorySettingsPageState();
}

class _CategorySettingsPageState extends State<CategorySettingsPage> {
  // New category inputs
  final TextEditingController _nameController = TextEditingController();
  Color? _selectedColor; // 초기에는 선택 없음

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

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
    _nameController.addListener(() {
      // Rebuild to update the enabled state/style of the add button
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
        centerTitle: '카테고리',
        showSearchButton: false,
        actions: [
          Builder(
            builder: (context) {
              final bool enabled = _nameController.text.trim().isNotEmpty;
              return TextButton(
                onPressed: enabled
                    ? () async {
                        final ok = await _addCategory();
                        if (!mounted) return;
                        if (ok) Navigator.of(context).maybePop();
                      }
                    : null,
                child: Text(
                  '완료',
                  style: TextStyle(
                    color: enabled
                        ? Colors.black
                        : Colors.black.withOpacity(0.3),
                    fontSize: 14,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              );
            },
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
                                _selectedColor != null &&
                                color.value == _selectedColor!.value;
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
                            if (_selectedColor != null)
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: _selectedColor!,
                                ),
                              )
                            else
                              const SizedBox(height: 24),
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

              // 등록된 카테고리 섹션 제거 (요청 사항)
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _addCategory() async {
    if (_uid == null) return false;
    final name = _nameController.text.trim();
    if (name.isEmpty || _selectedColor == null) {
      _toast(name.isEmpty ? '카테고리 이름을 입력하세요' : '색상을 선택하세요');
      return false;
    }

    try {
      // 1) 기존 카테고리 로드 (동일 사용자)
      final snap = await FirebaseFirestore.instance
          .collection('categories')
          .where('uid', isEqualTo: _uid)
          .get();

      final String lowerNewName = name.toLowerCase();
      bool nameExists = lowerNewName == '일반'; // 예약어 보호
      bool colorExists = false;

      for (final doc in snap.docs) {
        final data = doc.data();
        final existingName = (data['name'] ?? '').toString().toLowerCase();
        final dynamic colorValue = data['color'];

        if (existingName == lowerNewName) {
          nameExists = true;
        }

        int? existingColorInt;
        if (colorValue is int) {
          existingColorInt = colorValue;
        } else if (colorValue is String) {
          try {
            final v = colorValue.trim();
            if (v.startsWith('#')) {
              existingColorInt = int.parse(v.substring(1), radix: 16);
            } else {
              existingColorInt = int.parse(v);
            }
          } catch (_) {}
        }

        if (existingColorInt != null &&
            existingColorInt == _selectedColor!.value) {
          colorExists = true;
        }
      }

      if (nameExists || colorExists) {
        String message;
        if (nameExists && colorExists) {
          message = '이미 동일한 이름과 색상이 존재합니다';
        } else if (nameExists) {
          message = '이미 동일한 이름의 카테고리가 있습니다';
        } else {
          message = '이미 동일한 색상의 카테고리가 있습니다';
        }
        _toast(message);
        return false;
      }

      // 2) 생성
      await FirebaseFirestore.instance.collection('categories').add({
        'uid': _uid,
        'name': name,
        'color': _selectedColor!.value,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _nameController.clear();
      setState(() {
        _selectedColor = null;
      });
      _toast('카테고리가 등록되었습니다');
      return true;
    } catch (e) {
      _toast('카테고리 등록 중 오류가 발생했습니다');
      return false;
    }
  }

  void _toast(String message) {
    CommonSnackBar.show(
      context,
      message,
      borderWidth: 0.5,
      borderColor: Colors.grey[300],
      backgroundOpacity: 0.5,
      duration: const Duration(seconds: 2),
    );
  }
}

// _CenteredLabel 제거: 통일된 섹션 타이틀 스타일 사용
