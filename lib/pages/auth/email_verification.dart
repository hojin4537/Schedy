import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:schedy/widgets/common/snackbar.dart';
import 'package:schedy/widgets/common/popup.dart';

class EmailVerificationPage extends StatefulWidget {
  final String email;
  final String password;
  final String name;

  const EmailVerificationPage({
    super.key,
    required this.email,
    required this.password,
    required this.name,
  });

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  bool _isLoading = false;
  User? _tempUser; // 임시 사용자 추적

  @override
  void initState() {
    super.initState();
    _sendVerificationEmail();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _sendVerificationEmail() async {
    setState(() {
      _isLoading = true;
    });

    try {
      print('=== 이메일 인증 시작 ===');
      print('이메일: ${widget.email}');
      print('비밀번호 길이: ${widget.password.length}');

      // 현재 사용자 상태 확인
      User? currentUser = FirebaseAuth.instance.currentUser;

      // 현재 사용자가 없거나 다른 계정으로 로그인되어 있으면 재로그인 시도
      if (currentUser == null || currentUser.email != widget.email) {
        try {
          print('기존 계정으로 로그인 시도...');
          await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: widget.email,
            password: widget.password,
          );
          currentUser = FirebaseAuth.instance.currentUser;
          print('로그인 성공: ${currentUser?.email}');
        } catch (e) {
          print('로그인 실패: $e');
          // 로그인 실패 시 새 계정 생성
          print('새 계정 생성 시작...');
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: widget.email,
            password: widget.password,
          );
          currentUser = FirebaseAuth.instance.currentUser;
          print('새 계정 생성 완료: ${currentUser?.email}');
        }
      }

      // 이메일 인증 상태 확인
      await currentUser?.reload();
      currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser?.emailVerified == true) {
        print('이미 인증된 계정입니다.');
        setState(() {
          _isLoading = false;
        });

        // 이미 인증된 경우 회원가입 완료 처리
        try {
          if (currentUser != null) {
            await currentUser.updateDisplayName(widget.name);
            await FirebaseFirestore.instance
                .collection('users')
                .doc(currentUser.uid)
                .set({
                  'name': widget.name,
                  'email': currentUser.email,
                  'emailVerified': true,
                  'verifiedAt': FieldValue.serverTimestamp(),
                  'updatedAt': FieldValue.serverTimestamp(),
                  'createdAt': FieldValue.serverTimestamp(),
                }, SetOptions(merge: true));
          }
        } catch (_) {}

        CommonSnackBar.show(context, '이미 인증이 완료되었습니다!');
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }

      // 임시 사용자 저장
      _tempUser = currentUser;

      // 이메일 인증 링크 발송
      print('이메일 인증 링크 발송 시작...');
      await currentUser?.sendEmailVerification();
      print('이메일 인증 링크 발송 완료');

      setState(() {
        _isLoading = false;
      });

      CommonSnackBar.show(context, '인증 이메일이 발송되었습니다.');
    } on FirebaseAuthException catch (e) {
      print('FirebaseAuthException: ${e.code} - ${e.message}');
      setState(() {
        _isLoading = false;
      });

      String msg = '회원가입에 실패했습니다.';
      if (e.code == 'email-already-in-use') {
        msg = '이미 가입된 이메일입니다.\n다른 이메일을 사용하거나 로그인해주세요.';
      } else if (e.code == 'invalid-email') {
        msg = '이메일 형식이 올바르지 않습니다.';
      } else if (e.code == 'weak-password') {
        msg = '비밀번호는 6자 이상이어야 합니다.';
      } else if (e.code == 'too-many-requests') {
        msg = '요청이 너무 많습니다. 잠시 후 다시 시도해주세요.';
      } else if (e.code == 'network-request-failed') {
        msg = '네트워크 연결을 확인해주세요.';
      } else if (e.code == 'operation-not-allowed') {
        msg = '이메일/비밀번호 로그인이 비활성화되어 있습니다.';
      } else if (e.code == 'wrong-password') {
        msg = '비밀번호가 올바르지 않습니다.';
      }

      _showErrorDialog(context, msg);
    } catch (e) {
      print('일반 오류: $e');
      setState(() {
        _isLoading = false;
      });
      _showErrorDialog(context, '알 수 없는 오류가 발생했습니다.');
    }
  }

  // 임시 계정 삭제 함수
  Future<void> _deleteTempAccount() async {
    try {
      if (_tempUser != null) {
        await _tempUser!.delete();
        _tempUser = null;
      }
    } catch (e) {
      print('임시 계정 삭제 실패: $e');
    }
  }

  void _showErrorDialog(BuildContext context, String message) {
    CommonPopup.showInfo(context, title: '가입할 수 없어요', message: message).then((
      _,
    ) async {
      // 임시 계정 삭제
      await _deleteTempAccount();
      Navigator.of(context).pop(); // 회원가입 페이지로 돌아가기
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            CupertinoIcons.chevron_left,
            size: 24,
            color: Colors.black,
          ),
          onPressed: () async {
            // 뒤로가기 시 임시 계정 삭제
            await _deleteTempAccount();
            Navigator.pop(context);
          },
        ),
        title: const Text(
          '이메일 인증',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w300,
            fontSize: 15,
          ),
        ),
        centerTitle: false,
      ),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isLoading)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                      ),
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
                          // 이메일 인증 상태 확인 (필요 시 재인증 후 재로딩)
                          try {
                            await FirebaseAuth.instance.currentUser?.reload();
                          } catch (_) {}

                          User? user = FirebaseAuth.instance.currentUser;

                          // 현재 유저가 없거나 다른 계정으로 로그인되어 있으면 재로그인 시도
                          if (user == null || user.email != widget.email) {
                            try {
                              await FirebaseAuth.instance
                                  .signInWithEmailAndPassword(
                                    email: widget.email,
                                    password: widget.password,
                                  );
                              await FirebaseAuth.instance.currentUser?.reload();
                              user = FirebaseAuth.instance.currentUser;
                            } catch (_) {}
                          }

                          if (user?.emailVerified == true) {
                            // 닉네임 저장 (Auth displayName + Firestore users/{uid})
                            try {
                              if (user != null) {
                                await user.updateDisplayName(widget.name);
                                await FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(user.uid)
                                    .set({
                                      'name': widget.name,
                                      'email': user.email,
                                      'emailVerified': true,
                                      'verifiedAt':
                                          FieldValue.serverTimestamp(),
                                      'updatedAt': FieldValue.serverTimestamp(),
                                      'createdAt': FieldValue.serverTimestamp(),
                                    }, SetOptions(merge: true));
                              }
                            } catch (_) {}
                            // 인증 성공 - 회원가입 완료
                            CommonSnackBar.show(context, '회원가입이 완료되었습니다!');
                            Navigator.of(
                              context,
                            ).popUntil((route) => route.isFirst);
                          } else {
                            // 아직 인증되지 않음
                            CommonSnackBar.show(context, '이메일 인증을 완료해주세요.');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.zero,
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
                        onPressed: _sendVerificationEmail,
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
