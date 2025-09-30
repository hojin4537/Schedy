import 'package:flutter/material.dart';
import '../../../viewmodels/settings/todo_settings_viewmodel.dart';
import '../../widgets/custom_app_bar.dart';

class TodoSettingsPage extends StatefulWidget {
  const TodoSettingsPage({super.key});

  @override
  State<TodoSettingsPage> createState() => _TodoSettingsPageState();
}

class _TodoSettingsPageState extends State<TodoSettingsPage> {
  late final TodoSettingsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = TodoSettingsViewModel();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const CustomAppBar(
        isSubPage: true,
        centerTitle: '할일 설정',
        showSearchButton: false,
      ),
      body: SingleChildScrollView(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, child) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [..._buildSettingsSections()],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildSettingsSections() {
    final sections = <Widget>[];

    for (final section in _viewModel.settingsSections) {
      // 섹션 제목 - 피그마에서 첫 번째는 top: 122px, 두 번째는 top: 272px
      sections.add(
        Padding(
          padding: const EdgeInsets.only(left: 16, top: 32),
          child: _SectionTitle(section['title'] as String),
        ),
      );

      final items = section['items'] as List<dynamic>;

      // 글래스모피즘 그룹 컨테이너로 묶어서 표시 (각 섹션당 1개)
      sections.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.grey[100],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < items.length; i++) ...[
                    _SettingsItem(
                      title:
                          (items[i] as Map<String, dynamic>)['title'] as String,
                      subtitle:
                          (items[i] as Map<String, dynamic>)['subtitle']
                              as String,
                      iconAsset:
                          (items[i] as Map<String, dynamic>)['iconAsset']
                              as String?,
                      onTap: () => _viewModel.handleSettingsItemTap(
                        context,
                        (items[i] as Map<String, dynamic>)['route'] as String,
                      ),
                    ),
                    if (i != items.length - 1)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        height: 1,
                        color: Colors.white.withOpacity(0.20),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return sections;
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Color(0xFFAEAEB2), // System_Gray2 from Figma
        fontFamily: 'Pretendard',
        height: 1.571, // 22px line height for 14px font
      ),
    );
  }
}

class _SettingsItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? iconAsset;

  const _SettingsItem({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconAsset,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        child: Row(
          children: [
            if (iconAsset != null) ...[
              Image.asset(iconAsset!, width: 36, height: 36),
              const SizedBox(width: 6),
            ],
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
                fontFamily: 'Pretendard',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// _GlassGroup 제거 (인라인 처리)
