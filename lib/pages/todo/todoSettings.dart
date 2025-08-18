import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../routine/routineRegistration.dart';
import '../settings/categorySettings.dart';
import '../routine/routineManagement.dart';
import '../settings/categoryManagement.dart';

class TodoSettingsPage extends StatefulWidget {
  const TodoSettingsPage({super.key});

  @override
  State<TodoSettingsPage> createState() => _TodoSettingsPageState();
}

class _TodoSettingsPageState extends State<TodoSettingsPage> {
  final uid = FirebaseAuth.instance.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.chevron_left, size: 24, color: Colors.black),
        ),
        title: const Text(
          '할일 설정',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w300,
            fontSize: 15,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SectionTitle('ROUTINE'),
            const SizedBox(height: 12),
            _SettingsItem(
              title: '루틴 등록',
              subtitle: '반복되는 할일을 등록합니다',
              onTap: () => _showRoutineDialog(context),
            ),
            const SizedBox(height: 16),
            _SettingsItem(
              title: '루틴 관리',
              subtitle: '등록된 루틴을 관리합니다',
              onTap: () => _showRoutineManagement(context),
            ),

            const SizedBox(height: 48),
            const _SectionTitle('CATEGORY'),
            const SizedBox(height: 32),
            _SettingsItem(
              title: '카테고리 등록',
              subtitle: '할일 카테고리를 등록합니다',
              onTap: () => _showCategoryDialog(context),
            ),
            const SizedBox(height: 16),
            _SettingsItem(
              title: '카테고리 관리',
              subtitle: '등록된 카테고리를 관리합니다',
              onTap: () => _showCategoryManagement(context),
            ),

            const SizedBox(height: 48),
            const SizedBox(height: 32),
            // Minimalist Footer
            Center(
              child: Container(width: 16, height: 1, color: Colors.grey[200]),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  void _showRoutineDialog(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RoutineRegistrationPage()),
    );
  }

  void _showRoutineManagement(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RoutineManagementPage()),
    );
  }

  void _showCategoryDialog(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CategorySettingsPage()),
    );
  }

  void _showCategoryManagement(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CategoryManagement()),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w400,
            letterSpacing: 1.2,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 4),
        Container(width: 48, height: 2, color: Colors.black),
      ],
    );
  }
}

class _SettingsItem extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsItem({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
