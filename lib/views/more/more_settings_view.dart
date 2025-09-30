import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
// import '../auth/auth_welcome_view.dart';
import '../auth/guest_auth_welcome_view.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/popup_view.dart';

class MyPageSettingPage extends StatefulWidget {
  const MyPageSettingPage({super.key});

  @override
  State<MyPageSettingPage> createState() => _MyPageSettingPageState();
}

class _MyPageSettingPageState extends State<MyPageSettingPage> {
  bool _isPageLoading = true; // 페이지 로딩 상태

  @override
  void initState() {
    super.initState();
    // 간단한 초기화 후 로딩 완료
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _isPageLoading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isGuest = FirebaseAuth.instance.currentUser?.isAnonymous == true;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const CustomAppBar(
        isSubPage: true,
        centerTitle: '환경설정',
        showSearchButton: false,
      ),
      body: _isPageLoading
          ? Container(
              color: Colors.white,
              child: const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                ),
              ),
            )
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            if (isGuest) ...[
                              _buildRow(
                                icon: Icons.login,
                                label: '로그인/회원가입하기',
                                onTap: () {
                                  _showGuestSignUpDialog();
                                },
                              ),
                              _buildDivider(),
                              _buildRow(
                                icon: Icons.mail_outline,
                                label: '문의하기',
                                onTap: _showContactDialog,
                              ),
                            ] else ...[
                              _buildRow(
                                icon: Icons.mail_outline,
                                label: '문의하기',
                                onTap: _showContactDialog,
                              ),
                              _buildDivider(),
                              _buildRow(
                                icon: Icons.person_outline,
                                label: '계정 관리',
                                onTap: _showContactDialog,
                              ),
                              _buildDivider(),
                              _buildRow(
                                icon: Icons.logout,
                                label: '로그아웃',
                                onTap: _showLogoutConfirmDialog,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: Colors.black),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                  fontFamily: 'Pretendard',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 1,
      color: Colors.white.withOpacity(0.20),
    );
  }

  void _showGuestSignUpDialog() {
    CommonPopup.showInfo(
      context,
      title: '회원가입 안내',
      message: '회원가입하시면 사용하신 할일과 일정이 모두 저장됩니다!',
    ).then((_) {
      // 팝업 확인 후 게스트 인증 화면으로 이동
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const GuestAuthWelcomeView()));
    });
  }

  void _showContactDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '문의하기',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '아래 이메일 주소로 문의를 보내주세요:\nrlaghwls03@gmail.com',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    '확인',
                    style: TextStyle(color: Colors.black),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogoutConfirmDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          color: Colors.white,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.logout, color: Colors.black, size: 22),
              const SizedBox(height: 16),
              const Text(
                '로그아웃',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '정말 로그아웃하시겠어요?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.black,
                          side: BorderSide(color: Colors.grey[400]!, width: 1),
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('취소'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.of(dialogContext).pop();
                          await _logout();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('로그아웃'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _logout() async {
    try {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    if (!mounted) return;
    // 루트로 돌아가면 AuthWrapper가 로그인 화면을 표시합니다.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}
