import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:schedy/widgets/snackbar_view.dart';
import 'package:schedy/widgets/custom_app_bar.dart';
import 'package:schedy/viewmodels/auth/email_verification_viewmodel.dart';

class EmailVerificationPage extends StatefulWidget {
  final String email;
  final String password;
  final String name;
  final bool linkGuest;

  const EmailVerificationPage({
    super.key,
    required this.email,
    required this.password,
    required this.name,
    this.linkGuest = false,
  });

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  late final EmailVerificationViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = EmailVerificationViewModel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _viewModel.sendVerificationEmail(
        email: widget.email,
        password: widget.password,
        name: widget.name,
        linkGuest: widget.linkGuest,
      );
      setState(() {});
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  // ViewModel 사용으로 교체됨

  // 임시 계정 삭제: ViewModel이 관리 (필요 시 확장)

  // 오류 다이얼로그는 현재 흐름상 사용되지 않습니다.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        isSubPage: true,
        centerTitle: '이메일 인증',
        onLeadingTap: () async {
          Navigator.pop(context);
        },
      ),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_viewModel.isLoading)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox.shrink(),
                      SizedBox(height: 20),
                      Text(
                        '인증 이메일을 발송하고 있습니다...',
                        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: Column(
                  children: [
                    // 카드 위 설명 문구
                    Text(
                      '${widget.email}\n으로 인증 이메일을 발송했습니다.',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 20),
                    // 도움말 + 안내를 합친 카드: 타이틀만 중앙, 나머지 좌측
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              border: Border.all(color: Colors.grey[200]!),
                              borderRadius: BorderRadius.zero,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Center(
                                  child: Text(
                                    '도움말',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.black,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  '발송된 이메일의 링크를 클릭한 후\n아래 버튼을 눌러주세요',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[600],
                                    height: 1.6,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  '이메일이 도착하지 않았다면\n스팸 폴더를 확인해주세요',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[600],
                                    height: 1.5,
                                    fontWeight: FontWeight.w300,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '· Gmail의 경우 프로모션 탭 확인',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '· 이메일 주소가 정확한지 확인',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '· 몇 분 후에 다시 시도',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 50),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final verified = await _viewModel
                              .checkEmailVerification();
                          if (!mounted) return;
                          if (verified) {
                            CommonSnackBar.show(context, '회원가입이 완료되었습니다!');
                            Navigator.of(
                              context,
                            ).popUntil((route) => route.isFirst);
                          } else {
                            CommonSnackBar.show(context, '이메일 인증을 완료해주세요.');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('인증 확인'),
                            const SizedBox(height: 2),
                            Text(
                              'VERIFY EMAIL',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[300],
                                letterSpacing: 0.8,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    Center(
                      child: TextButton(
                        onPressed: () {
                          _viewModel.resendVerificationEmail();
                          CommonSnackBar.show(context, '인증 이메일이 발송되었습니다.');
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 0),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          '인증 이메일 다시 받기',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
