// lib/pages/mypage.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'more_settings_view.dart';
import '../../widgets/custom_app_bar.dart';
import '../search/search_view.dart';

class MyPage extends StatefulWidget {
  const MyPage({super.key});

  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  @override
  void initState() {
    super.initState();
  }

  Widget _buildAvatar(User? user) {
    String displayInitial = 'S'; // 기본값

    try {
      if (user?.displayName?.isNotEmpty == true) {
        displayInitial = user!.displayName!.characters.first.toUpperCase();
      }
    } catch (e) {
      print('Avatar 생성 중 오류: $e');
      displayInitial = 'S'; // 오류 발생 시 기본값 사용
    }

    return Container(
      width: 56,
      height: 56,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFAEAEB2), // System_Gray2
      ),
      child: Center(
        child: Text(
          displayInitial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            fontFamily: 'Pretendard',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (e) {
      print('Firebase Auth 오류: $e');
      user = null;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        onSearchTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SearchView()),
          );
        },
        actionWidget: GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const MyPageSettingPage(),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(0),
            decoration: const BoxDecoration(
              color: Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              'assets/settings_icon.svg',
              width: 24,
              height: 24,
              colorFilter: const ColorFilter.mode(
                Colors.black,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
          child: Column(
            children: [
              // 프로필 섹션 - 피그마 디자인에 맞게
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(19),
                decoration: BoxDecoration(
                  // remove gray fill per request
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    // 프로필 이미지
                    _buildAvatar(user),
                    const SizedBox(width: 19),
                    // 프로필 정보
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.isAnonymous == true
                                ? 'GUEST'
                                : (user?.displayName ?? '김호진'),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                              fontFamily: 'Pretendard',
                            ),
                          ),
                          const SizedBox(height: 6),
                          // 게스트 사용자가 아닐 때만 이메일 표시
                          if (user != null && !user.isAnonymous)
                            Text(
                              user.email ?? '',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFAEAEB2), // System_Gray2
                                fontFamily: 'Pretendard',
                              ),
                            ),
                        ],
                      ),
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

  // 닉네임 편집은 설정 페이지로 이동하여 처리합니다 (로컬 다이얼로그 제거)
}
