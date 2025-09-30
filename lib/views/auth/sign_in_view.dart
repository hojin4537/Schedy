import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:schedy/viewmodels/auth/sign_in_viewmodel.dart';
import 'package:schedy/widgets/snackbar_view.dart';
import 'package:schedy/widgets/popup_view.dart';
import 'package:schedy/widgets/custom_app_bar.dart';
import 'sign_up_view.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  late final SignInViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = SignInViewModel();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _showErrorDialog(BuildContext context, String message) {
    CommonPopup.showInfo(context, title: '로그인 실패', message: message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(isSubPage: true, centerTitle: '로그인'),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  '다시 만나서 반가워요',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Schedy에 로그인해주세요',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(height: 1, color: Colors.transparent),
            const SizedBox(height: 8),
            const SizedBox(height: 4),
            Text(
              '이메일',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 12,
                color: Colors.black,
              ),
            ),
            SizedBox(height: 4),
            TextField(
              controller: _viewModel.emailController,
              style: TextStyle(
                fontWeight: FontWeight.w400,
                color: Colors.black,
              ),
              decoration: InputDecoration(
                hintText: '이메일을 입력하세요',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            SizedBox(height: 24),
            Text(
              '비밀번호',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 12,
                color: Colors.black,
              ),
            ),
            SizedBox(height: 4),
            TextField(
              controller: _viewModel.passwordController,
              style: TextStyle(
                fontWeight: FontWeight.w400,
                color: Colors.black,
              ),
              obscureText: _viewModel.obscurePassword,
              decoration: InputDecoration(
                hintText: '비밀번호를 입력하세요',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _viewModel.obscurePassword
                        ? CupertinoIcons.eye_slash
                        : CupertinoIcons.eye,
                    color: Colors.grey[600],
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      _viewModel.togglePasswordVisibility();
                    });
                  },
                ),
              ),
            ),
            SizedBox(height: 50),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              onPressed: () async {
                final email = _viewModel.emailController.text.trim();
                final password = _viewModel.passwordController.text;

                if (email.isEmpty || password.isEmpty) {
                  CommonSnackBar.show(context, '이메일과 비밀번호를 입력하세요.');
                  return;
                }

                final result = await _viewModel.signIn();

                if (_viewModel.errorMessage != null) {
                  _showErrorDialog(context, _viewModel.errorMessage!);
                  return;
                }

                if (result != null && mounted) {
                  CommonSnackBar.show(context, '로그인 성공!');
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('로그인'),
                  const SizedBox(height: 2),
                  Text(
                    'SIGN IN',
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
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '계정이 없으신가요? ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: Colors.grey[600],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SignUpScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    '회원가입',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
