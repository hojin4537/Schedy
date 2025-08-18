import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../pages/todo/todoSettings.dart';

// 홈 앱바 위젯
PreferredSizeWidget homeAppBar({
  required BuildContext context,
  required int selectedIndex,
  required void Function(int) onTabChanged,
  required int prevIndex,
  required void Function(int) setPrevIndex,
}) {
  return AppBar(
    backgroundColor: Colors.grey[100]?.withOpacity(0.8),
    foregroundColor: Colors.black,
    toolbarHeight: 35,
    elevation: 0,
    scrolledUnderElevation: 0,
    surfaceTintColor: Colors.transparent,
    shadowColor: Colors.transparent,
    leading: Padding(
      padding: EdgeInsets.only(left: 16),
      child: Image.asset('assets/Schedge_icon2.png', width: 32, height: 32),
    ),
    actions: [
      Builder(
        builder: (context) => InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const TodoSettingsPage()),
            );
          },
          child: Padding(
            padding: EdgeInsets.only(right: 16),
            child: SvgPicture.asset(
              "assets/icons/more_horiz.svg",
              width: 28,
              height: 28,
              color: Colors.black,
            ),
          ),
        ),
      ),
    ],
  );
}
