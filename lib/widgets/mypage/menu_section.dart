import 'package:flutter/material.dart';
import 'menu_item.dart';

class MenuSection extends StatelessWidget {
  final List<MenuSectionItem> items;

  const MenuSection({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      child: Column(
        children: items
            .map(
              (item) => MenuItem(
                title: item.title,
                subtitle: item.subtitle,
                onTap: item.onTap,
                isLogout: item.isLogout,
              ),
            )
            .toList(),
      ),
    );
  }
}

class MenuSectionItem {
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isLogout;

  const MenuSectionItem({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isLogout = false,
  });
}
