import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/main/main_navigation_viewmodel.dart';
import '../todo/todo_view.dart';
import '../event/event_view.dart';
import '../today/today_view.dart';
import '../more/more_view.dart';

/// 메인 화면 View - 탭 네비게이션과 전역 상태만 관리
class MainView extends StatefulWidget {
  const MainView({super.key});

  @override
  State<MainView> createState() => _MainViewState();
}

class _MainViewState extends State<MainView> {
  @override
  void initState() {
    super.initState();
    _initializeThemeTemplates();
  }

  Future<void> _initializeThemeTemplates() async {
    try {
      // 사용자가 로그인된 후 기본 테마 템플릿 초기화
    } catch (e) {
      // 초기화 실패 시 무시
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MainNavigationViewModel(),
      child: const _MainViewContent(),
    );
  }
}

class _MainViewContent extends StatelessWidget {
  const _MainViewContent();

  @override
  Widget build(BuildContext context) {
    return Consumer<MainNavigationViewModel>(
      builder: (context, viewModel, child) {
        final pages = [
          TodoView(
            selectedIndex: viewModel.selected_index,
            onTabChanged: viewModel.on_tab_changed,
          ),
          const EventView(),
          const TodayView(),
          const MyPage(),
        ];

        return Scaffold(
          backgroundColor: Colors.white,
          body: Stack(
            children: [
              PageView(
                controller: viewModel.page_controller,
                physics: const NeverScrollableScrollPhysics(),
                allowImplicitScrolling: false,
                onPageChanged: viewModel.on_page_changed,
                children: pages
                    .map(
                      (page) => AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder:
                            (Widget child, Animation<double> animation) {
                              return FadeTransition(
                                opacity: animation,
                                child: child,
                              );
                            },
                        child: page,
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          bottomNavigationBar: _build_bottom_navigation_bar(context, viewModel),
        );
      },
    );
  }

  Widget _build_bottom_navigation_bar(
    BuildContext context,
    MainNavigationViewModel viewModel,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!, width: 0.5)),
      ),
      child: Container(
        height: 86,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 21),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _build_nav_item(
                svg_asset: 'assets/icons/ep_home-filled.svg',
                label: '할일',
                is_active: viewModel.selected_index == 0,
                on_tap: () => viewModel.on_tab_changed(0),
              ),
            ),
            Expanded(
              child: _build_nav_item(
                svg_asset: 'assets/icons/ep_menu.svg',
                label: '캘린더',
                is_active: viewModel.selected_index == 1,
                on_tap: () => viewModel.on_tab_changed(1),
              ),
            ),
            Expanded(
              child: _build_nav_item(
                svg_asset: 'assets/icons/navigation_today_icon.svg',
                label: '투데이',
                is_active: viewModel.selected_index == 2,
                on_tap: () => viewModel.on_tab_changed(2),
              ),
            ),
            Expanded(
              child: _build_nav_item(
                svg_asset: 'assets/menu_tab_icon.svg',
                label: '더보기',
                is_active: viewModel.selected_index == 3,
                on_tap: () => viewModel.on_tab_changed(3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _build_nav_item({
    IconData? icon,
    required String label,
    bool is_active = false,
    VoidCallback? on_tap,
    String? svg_asset,
  }) {
    return InkWell(
      onTap: on_tap,
      splashFactory: InkSparkle.splashFactory,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          svg_asset != null
              ? SvgPicture.asset(
                  svg_asset,
                  width: 26,
                  height: 26,
                  colorFilter: ColorFilter.mode(
                    is_active ? Colors.black : Colors.grey[500]!,
                    BlendMode.srcIn,
                  ),
                )
              : icon != null
              ? Icon(
                  icon,
                  color: is_active ? Colors.black : Colors.grey[600],
                  size: 26,
                )
              : const SizedBox(width: 22, height: 22),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: is_active ? Colors.black : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
