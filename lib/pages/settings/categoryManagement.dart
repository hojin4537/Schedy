import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'categoryEdit.dart';
import '../../widgets/common/delete_popup.dart';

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
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text(
            '카테고리',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w500,
              fontSize: 15,
            ),
          ),
          centerTitle: false,
          leading: IconButton(
            icon: const Icon(CupertinoIcons.back),
            iconSize: 20,
            onPressed: () => Navigator.pop(context),
          ),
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
                    return Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data!.docs;
                  // Build display list with a synthetic '일반' at top
                  const int generalColorValue = 4288585374;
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

                  return ListView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: displayCategories.length,
                    itemBuilder: (context, index) {
                      final category = displayCategories[index];
                      final bool isGeneral = category['isGeneral'] == true;
                      final color = Color(
                        category['color'] ?? Colors.blue.value,
                      );

                      return Container(
                        margin: EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.grey[200]!),
                        ),
                        child: GestureDetector(
                          onTap: isGeneral
                              ? null
                              : () => _openEditPage(category),
                          child: ListTile(
                            contentPadding: const EdgeInsets.only(
                              left: 16,
                              right: 8,
                            ),
                            leading: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            title: Text(
                              category['name'] ?? '',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                            subtitle: isGeneral
                                ? Text(
                                    '기본 카테고리',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  )
                                : Text(
                                    '생성일: ${category['createdAt'] != null ? _formatDate(category['createdAt'].toDate()) : '알 수 없음'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                            trailing: IconButton(
                              icon: const Icon(CupertinoIcons.delete),
                              iconSize: 18,
                              color: isGeneral ? Colors.grey : Colors.redAccent,
                              tooltip: isGeneral ? '삭제 불가' : '삭제',
                              onPressed: isGeneral
                                  ? null
                                  : () {
                                      final docId = (category['id'] ?? '')
                                          .toString();
                                      final name = (category['name'] ?? '')
                                          .toString();
                                      _confirmAndDeleteCategory(docId, name);
                                    },
                            ),
                          ),
                        ),
                      );
                    },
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

// Bottom sheet implementation moved to lib/widgets/todo/category_bottom_sheet.dart
