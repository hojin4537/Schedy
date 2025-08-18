import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TodoCategoriesSection extends StatelessWidget {
  final String? selectedCategoryId;
  final Color? selectedCategoryColor;
  final Function(String, Color) onCategorySelected;
  final Color Function(dynamic) getColorFromString;
  final bool showHeader;

  const TodoCategoriesSection({
    Key? key,
    required this.selectedCategoryId,
    required this.selectedCategoryColor,
    required this.onCategorySelected,
    required this.getColorFromString,
    this.showHeader = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (showHeader) ...[
          Column(
            children: [
              Text(
                'CATEGORIES',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 1.2,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 6),
              Container(width: 48, height: 2, color: Colors.black),
            ],
          ),
          SizedBox(height: 20),
        ],
        // Category Buttons - Live updates from Firebase
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('categories')
              .where('uid', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
              .snapshots(),
          builder: (context, snapshot) {
            List<Map<String, dynamic>> categories = [
              {'id': null, 'name': '일반', 'color': const Color(4288585374)},
            ];

            if (snapshot.hasError) {
              return const SizedBox.shrink();
            }

            if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
              final firebaseCategories = snapshot.data!.docs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return {
                  'id': doc.id,
                  'name': data['name'] ?? '',
                  'color': getColorFromString(data['color'] ?? 'grey'),
                };
              }).toList();

              final hasGeneralCategory = firebaseCategories.any(
                (cat) => cat['name'] == '일반',
              );

              if (!hasGeneralCategory) {
                categories.addAll(firebaseCategories);
              } else {
                categories = firebaseCategories;
                categories.sort((a, b) {
                  if (a['name'] == '일반') return -1;
                  if (b['name'] == '일반') return 1;
                  return 0;
                });
              }
            }

            return Align(
              alignment: Alignment.center,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                runAlignment: WrapAlignment.center,
                children: categories
                    .map(
                      (category) => _buildCategoryButton(
                        category['name'],
                        category['color'],
                        (category['name'] == '일반' &&
                                selectedCategoryId == null) ||
                            (category['id'] != null &&
                                selectedCategoryId == category['id']),
                      ),
                    )
                    .toList(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCategoryButton(String title, Color color, bool isSelected) {
    // Ensure consistent padding/size regardless of selection state
    final Color selectedFillColor = title == '일반'
        ? const Color(4288585374)
        : (selectedCategoryColor ?? color);
    final Color fillColor = isSelected ? selectedFillColor : Colors.white;
    // Keep a constant 1px border to avoid size shifting; match bg when selected
    final Color outlineColor = isSelected
        ? selectedFillColor
        : Colors.grey[200]!;

    return GestureDetector(
      onTap: () {
        if (title == '일반') {
          onCategorySelected('일반', Color(4288585374));
        } else {
          // Firebase에서 해당 카테고리 찾기
          FirebaseFirestore.instance
              .collection('categories')
              .where('uid', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
              .where('name', isEqualTo: title)
              .get()
              .then((snapshot) {
                if (snapshot.docs.isNotEmpty) {
                  final data = snapshot.docs.first.data();
                  final categoryId = snapshot.docs.first.id;
                  onCategorySelected(
                    categoryId,
                    getColorFromString(data['color']),
                  );
                } else {
                  onCategorySelected('temp_$title', color);
                }
              })
              .catchError((error) {
                onCategorySelected('temp_$title', color);
              });
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        constraints: BoxConstraints(minWidth: 60),
        decoration: BoxDecoration(
          color: fillColor,
          border: Border.all(color: outlineColor, width: 1),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w400,
            letterSpacing: 1.2,
            color: isSelected ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }
}
