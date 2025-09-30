import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'category_edit_view.dart';
import '../../../widgets/delete_popup_view.dart';
import '../../widgets/custom_app_bar.dart';

class CategoryManagement extends StatefulWidget {
  const CategoryManagement({super.key});

  @override
  State<CategoryManagement> createState() => _CategoryManagementState();
}

class _CategoryManagementState extends State<CategoryManagement> {
  final TextEditingController _editNameController = TextEditingController();

  @override
  void dispose() {
    _editNameController.dispose();
    super.dispose();
  }

  // Removed: navigation now opens an edit page that performs updates itself

  // Removed: delete handled elsewhere when needed

  // Unused legacy dialog; kept intentionally during extraction -> remove to satisfy linter
  // void _showEditDialog(Map<String, dynamic> category) {}

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Theme(
      data: Theme.of(context).copyWith(
        // Enable Material Symbols usage (if package is available)
        popupMenuTheme: PopupMenuThemeData(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 8,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: const CustomAppBar(
          isSubPage: true,
          centerTitle: '카테고리',
          showSearchButton: false,
        ),
        body: Column(
          children: [
            // 카테고리 목록
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('categories')
                    .where('uid', isEqualTo: uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    print('카테고리 관리 오류: ${snapshot.error}');
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            '오류가 발생했습니다.',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                          SizedBox(height: 8),
                          Text(
                            '잠시 후 다시 시도해주세요.',
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const SizedBox.shrink(); // 로딩 상태는 전역에서 처리
                  }

                  final docs = snapshot.data!.docs;
                  // Build display list with a synthetic '일반' at top
                  const int generalColorValue = 0xFF000000;
                  final List<Map<String, dynamic>> displayCategories = [
                    {
                      'id': null,
                      'name': '일반',
                      'color': generalColorValue,
                      'createdAt': null,
                      'isGeneral': true,
                    },
                  ];
                  for (final d in docs) {
                    final data = d.data() as Map<String, dynamic>;
                    displayCategories.add({
                      'id': d.id,
                      'name': (data['name'] ?? '').toString(),
                      'color': data['color'] ?? Colors.blue.value,
                      'createdAt': data['createdAt'],
                      'isGeneral': false,
                    });
                  }

                  // Sort: 일반 first, then by name ascending
                  final List<Map<String, dynamic>> sorted = [
                    displayCategories.first,
                    ...displayCategories.skip(1).toList()..sort(
                      (a, b) =>
                          (a['name'] as String).compareTo(b['name'] as String),
                    ),
                  ];

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              for (int i = 0; i < sorted.length; i++) ...[
                                _CategoryRow(
                                  name: sorted[i]['name'] as String? ?? '',
                                  colorValue:
                                      sorted[i]['color'] as int? ??
                                      Colors.blue.value,
                                  subtitle: sorted[i]['isGeneral'] == true
                                      ? '기본 카테고리'
                                      : '생성일: '
                                            '${sorted[i]['createdAt'] != null ? _formatDate(sorted[i]['createdAt'].toDate()) : '알 수 없음'}',
                                  isGeneral: sorted[i]['isGeneral'] == true,
                                  onTap: sorted[i]['isGeneral'] == true
                                      ? null
                                      : () => _openEditPage(sorted[i]),
                                  onDelete: sorted[i]['isGeneral'] == true
                                      ? null
                                      : () {
                                          final docId = (sorted[i]['id'] ?? '')
                                              .toString();
                                          final name = (sorted[i]['name'] ?? '')
                                              .toString();
                                          _confirmAndDeleteCategory(
                                            docId,
                                            name,
                                          );
                                        },
                                ),
                                if (i != sorted.length - 1)
                                  Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    height: 1,
                                    color: Colors.white.withOpacity(0.20),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _confirmAndDeleteCategory(String docId, String name) async {
    final confirmed = await DeletePopup.show(
      context,
      title: '카테고리 삭제',
      message: '"$name" 카테고리를 삭제하시겠어요?\n이 작업은 되돌릴 수 없습니다.',
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('categories')
          .doc(docId)
          .delete();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('카테고리를 삭제했습니다.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('삭제 중 문제가 발생했습니다: $e')));
    }
  }

  void _openEditPage(Map<String, dynamic> category) {
    final docId = category['id'] as String;
    final name = (category['name'] ?? '').toString();
    final colorValue = (category['color'] ?? 0xFF9CA3AF) as int;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CategoryEditPage(
          docId: docId,
          initialName: name,
          initialColorValue: colorValue,
        ),
      ),
    );
  }

  // Unused legacy confirm dialog; removed to satisfy linter
}

class _CategoryRow extends StatelessWidget {
  final String name;
  final int colorValue;
  final String subtitle;
  final bool isGeneral;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const _CategoryRow({
    required this.name,
    required this.colorValue,
    required this.subtitle,
    required this.isGeneral,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = Color(colorValue);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                      fontFamily: 'Pretendard',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onDelete,
              icon: Icon(
                CupertinoIcons.delete,
                size: 18,
                color: isGeneral ? Colors.grey : Colors.redAccent,
              ),
              tooltip: isGeneral ? '삭제 불가' : '삭제',
            ),
          ],
        ),
      ),
    );
  }
}

// Bottom sheet implementation moved to lib/widgets/todo/category_bottom_sheet.dart
