import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:ui';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? actionIconPath;
  final VoidCallback? onActionTap;
  final String? actionRoute;
  final Widget? actionWidget;
  final double height;
  final VoidCallback? onLeadingTap;
  final List<Widget>? actions;
  final bool showSearchButton;
  final VoidCallback? onSearchTap;
  final bool isSubPage;
  final String? centerTitle;
  final Color? logoColor;

  const CustomAppBar({
    super.key,
    this.actionIconPath,
    this.onActionTap,
    this.actionRoute,
    this.actionWidget,
    this.height = 48,
    this.onLeadingTap,
    this.actions,
    this.showSearchButton = true,
    this.onSearchTap,
    this.isSubPage = false,
    this.centerTitle,
    this.logoColor,
  });

  @override
  Widget build(BuildContext context) {
    return PreferredSize(
      preferredSize: Size.fromHeight(height),
      child: Container(
        decoration: const BoxDecoration(color: Colors.white),
        child: SafeArea(
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Stack(
              children: [
                // Left - Leading (Back button for sub pages, Logo for main pages)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: isSubPage
                        ? GestureDetector(
                            onTap:
                                onLeadingTap ??
                                () {
                                  try {
                                    if (Navigator.of(context).canPop()) {
                                      Navigator.of(context).pop();
                                    }
                                  } catch (e) {
                                    print('Navigation error: $e');
                                  }
                                },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: SvgPicture.asset(
                                'assets/lucide_arrow-left.svg',
                                width: 20,
                                height: 20,
                                colorFilter: const ColorFilter.mode(
                                  Colors.black,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          )
                        : GestureDetector(
                            onTap: onLeadingTap,
                            child: Container(
                              padding: const EdgeInsets.all(0),
                              decoration: const BoxDecoration(
                                color: Colors.transparent,
                              ),
                              child: Image.asset(
                                'assets/appicon/leading_logo_icon.png',
                                width: 76,
                                height: 22,
                              ),
                            ),
                          ),
                  ),
                ),
                // Center Title
                if (centerTitle != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: Text(
                        centerTitle!,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                // Right - Action(s)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Row(
                      children: [
                        // 검색 버튼 (showSearchButton이 true일 때)
                        if (showSearchButton && onSearchTap != null) ...[
                          GestureDetector(
                            onTap: () {
                              try {
                                onSearchTap!();
                              } catch (e) {
                                print('Search tap error: $e');
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              child: SvgPicture.asset(
                                'assets/icons/search.svg',
                                width: 22,
                                height: 22,
                                colorFilter: const ColorFilter.mode(
                                  Colors.black,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        // 기존 액션들
                        if (actionWidget != null)
                          actionWidget!
                        else if (actions != null && actions!.isNotEmpty)
                          ...actions!
                        else if (actionIconPath != null)
                          GestureDetector(
                            onTap: () {
                              if (onActionTap != null) {
                                onActionTap!();
                              } else if (actionRoute != null) {
                                Navigator.pushNamed(context, actionRoute!);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(0),
                              decoration: const BoxDecoration(
                                color: Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: SvgPicture.asset(
                                actionIconPath!,
                                width: 20,
                                height: 20,
                                colorFilter: const ColorFilter.mode(
                                  Colors.black,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(height);
}
