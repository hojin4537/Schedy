// lib/pages/mypage.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:ui';

import 'mypage_setting.dart';
import 'mypage_profile_edit.dart';

class MyPage extends StatefulWidget {
  const MyPage({super.key});

  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  String? _photoBase64;

  @override
  void initState() {
    super.initState();
    _loadProfilePhoto();
  }

  Future<void> _loadProfilePhoto() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        setState(() {
          _photoBase64 = data['photoBase64'] as String?;
        });
      }
    } catch (_) {}
  }

  Future<_Counts> _fetchCounts() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const _Counts(0, 0, 0);

    // todos
    final todosSnap = await FirebaseFirestore.instance
        .collection('todos')
        .where('uid', isEqualTo: uid)
        .get();
    final totalTodos = todosSnap.docs.length;
    final completedTodos = todosSnap.docs.where((d) {
      final data = d.data();
      return (data['isDone'] == true) || (data['completed'] == true);
    }).length;

    // events (plans)
    final plansSnap = await FirebaseFirestore.instance
        .collection('plans')
        .where('uid', isEqualTo: uid)
        .get();
    final events = plansSnap.docs.length;

    return _Counts(totalTodos, completedTodos, events);
  }

  Widget _buildAvatar(User? user) {
    final String displayInitial = (user?.displayName?.isNotEmpty == true)
        ? user!.displayName!.characters.first.toUpperCase()
        : 'S';
    final String? photoUrl = user?.photoURL;

    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.grey[100],
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: ClipOval(
        child: (_photoBase64 != null && _photoBase64!.isNotEmpty)
            ? Image.memory(
                base64Decode(_photoBase64!),
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Text(
                      displayInitial,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 24,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  );
                },
              )
            : (photoUrl != null && photoUrl.isNotEmpty)
            ? Image.network(
                photoUrl,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Text(
                      displayInitial,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 24,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  );
                },
              )
            : Center(
                child: Text(
                  displayInitial,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 24,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Column(
            children: [
              // 프로필 섹션 (카드형)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  border: Border.all(color: Colors.grey[100]!),
                ),
                child: Column(
                  children: [
                    // 상단: 아바타 + 이름/이메일 + 설정 버튼
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () async {
                                final changed = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const MyPageProfileEditPage(),
                                  ),
                                );
                                if (changed == true && mounted) {
                                  await _loadProfilePhoto();
                                }
                              },
                              child: _buildAvatar(user),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.displayName ?? 'Schedge User',
                                  style: const TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w300,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  user?.email ?? 'user@schedge.app',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.black,
                                    fontWeight: FontWeight.w300,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // 구분선
                    Container(
                      width: double.infinity,
                      height: 1,
                      color: Colors.grey[200],
                    ),
                    const SizedBox(height: 16),
                    // 통계 영역
                    FutureBuilder<_Counts>(
                      future: _fetchCounts(),
                      builder: (context, snapshot) {
                        final counts = snapshot.data;
                        final loading = !snapshot.hasData;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _StatItem(
                              label: '완료됨',
                              value: loading
                                  ? '—'
                                  : '${counts!.completedTodos}',
                            ),
                            const SizedBox(width: 32),
                            _StatItem(
                              label: '총 할일',
                              value: loading ? '—' : '${counts!.totalTodos}',
                            ),
                            const SizedBox(width: 32),
                            _StatItem(
                              label: '일정',
                              value: loading ? '—' : '${counts!.events}',
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: Size.fromHeight(60),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9),
              border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
            ),
            child: SafeArea(
              child: Container(
                height: 60,
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Left - Brand Logo
                    Text(
                      'Schedy',
                      style: TextStyle(
                        fontFamily: 'FiraSans',
                        color: Colors.black,
                        fontWeight: FontWeight.w500,
                        fontSize: 18,
                        letterSpacing: 1.5,
                      ),
                    ),
                    // Right - Settings
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const MyPageSettingPage(),
                          ),
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.settings,
                          size: 20,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 닉네임 편집은 설정 페이지로 이동하여 처리합니다 (로컬 다이얼로그 제거)
}

class _Counts {
  final int totalTodos;
  final int completedTodos;
  final int events;
  const _Counts(this.totalTodos, this.completedTodos, this.events);
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w400,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            letterSpacing: 1.2,
            color: Colors.grey,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
