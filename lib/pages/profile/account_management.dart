import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:schedy/widgets/common/delete_popup.dart';

class AccountManagementPage extends StatelessWidget {
  const AccountManagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          '계정 관리',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w500,
            fontSize: 15,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 비밀번호 변경 카드형 버튼
              SizedBox(
                width: double.infinity,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _handleChangePassword(context),
                    child: Container(
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        border: Border.all(color: const Color(0xFFF2F2F2)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            CupertinoIcons.lock,
                            size: 18,
                            color: Colors.black,
                          ),
                          SizedBox(width: 8),
                          Text(
                            '비밀번호 변경',
                            style: TextStyle(
                              color: Colors.black,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // 계정 삭제하기 카드형 버튼 (빨간 글씨)
              SizedBox(
                width: double.infinity,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _handleDeleteAccount(context),
                    child: Container(
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        border: Border.all(color: const Color(0xFFF2F2F2)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            CupertinoIcons.delete,
                            size: 18,
                            color: Colors.red,
                          ),
                          SizedBox(width: 8),
                          Text(
                            '계정 삭제하기',
                            style: TextStyle(
                              color: Colors.red,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleChangePassword(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final bool hasPasswordProvider = user.providerData.any(
      (p) => p.providerId == 'password',
    );
    if (!hasPasswordProvider || (user.email == null)) {
      await _showInfoDialog(
        context,
        title: '변경 불가',
        message: '이메일/비밀번호로 가입된 계정에서만 앱 내에서 비밀번호를 변경할 수 있어요.',
      );
      return;
    }

    final Map<String, String>? input = await _promptForPasswordChange(context);
    if (input == null) return;

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: input['current']!,
      );
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      String message = '비밀번호 확인에 실패했어요. 잠시 후 다시 시도해주세요.';
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = '현재 비밀번호가 올바르지 않습니다.';
      } else if (e.code == 'user-mismatch' || e.code == 'user-not-found') {
        message = '계정 정보를 다시 확인해주세요.';
      } else if (e.code == 'too-many-requests') {
        message = '요청이 너무 많습니다. 잠시 후 다시 시도해주세요.';
      }
      await _showInfoDialog(context, title: '오류', message: message);
      return;
    }

    _showLoading(context);
    try {
      await user.updatePassword(input['new']!);
    } on FirebaseAuthException catch (e) {
      String message = '비밀번호 변경에 실패했어요. 잠시 후 다시 시도해주세요.';
      if (e.code == 'weak-password') {
        message = '비밀번호가 안전하지 않아요. 8~20자, 영문+숫자 조합으로 설정해주세요.';
      } else if (e.code == 'requires-recent-login') {
        message = '보안을 위해 다시 로그인해야 합니다. 로그아웃 후 다시 로그인하고 다시 시도해주세요.';
      } else if (e.code == 'too-many-requests') {
        message = '요청이 너무 많습니다. 잠시 후 다시 시도해주세요.';
      }
      await _showInfoDialog(context, title: '오류', message: message);
      return;
    } finally {
      Navigator.of(context, rootNavigator: true).pop();
    }

    await _showInfoDialog(context, title: '완료', message: '비밀번호가 변경되었습니다.');
  }

  Future<void> _handleDeleteAccount(BuildContext context) async {
    final bool? confirmed = await DeletePopup.show(
      context,
      title: '계정 삭제',
      message: '계정을 삭제하면 모든 데이터가 영구적으로 삭제되며 복구할 수 없습니다.\n정말 삭제하시겠어요?',
      cancelText: '취소',
      confirmText: '삭제',
    );
    if (confirmed != true) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final bool hasPasswordProvider = user.providerData.any(
      (p) => p.providerId == 'password',
    );
    if (!hasPasswordProvider || (user.email == null)) {
      await _showInfoDialog(
        context,
        title: '삭제 불가',
        message:
            '이메일/비밀번호로 가입된 계정에서만 앱 내에서 삭제할 수 있습니다.\n연동 로그인 사용자라면 웹이나 고객 지원을 통해 진행해주세요.',
      );
      return;
    }

    final String? password = await _promptForPassword(context);
    if (password == null || password.isEmpty) return;

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      // 최종 확인 단계: 실제 삭제 전에 한 번 더 확인
      final bool? finalConfirm = await DeletePopup.show(
        context,
        title: '최종 확인',
        message: '계정이 삭제됩니다. 계속하시겠어요?',
        cancelText: '취소',
        confirmText: '확인',
      );
      if (finalConfirm != true) return;
      _showLoading(context);
      try {
        // 1) 파이어스토어 데이터 삭제
        await _deleteAllUserData(user.uid);
        // 2) 계정 삭제
        await user.delete();
      } finally {
        Navigator.of(context, rootNavigator: true).pop();
      }
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      String message = '계정 삭제에 실패했어요. 잠시 후 다시 시도해주세요.';
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = '비밀번호가 올바르지 않습니다.';
      } else if (e.code == 'user-mismatch' || e.code == 'user-not-found') {
        message = '계정 정보를 다시 확인해주세요.';
      } else if (e.code == 'requires-recent-login') {
        message = '보안을 위해 다시 로그인해야 합니다. 로그아웃 후 다시 로그인하고 시도해주세요.';
      }
      await _showInfoDialog(context, title: '오류', message: message);
    } catch (_) {
      await _showInfoDialog(
        context,
        title: '오류',
        message: '계정 삭제 중 문제가 발생했습니다.',
      );
    }
  }

  Future<void> _deleteAllUserData(String uid) async {
    // 대용량 안전 삭제: 컬렉션별로 uid 인덱스로 쿼리 후 500개 배치씩 삭제
    Future<void> deleteByQuery(String collectionName) async {
      const int pageSize = 500;
      while (true) {
        final query = await FirebaseFirestore.instance
            .collection(collectionName)
            .where('uid', isEqualTo: uid)
            .limit(pageSize)
            .get();
        if (query.docs.isEmpty) break;
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in query.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        if (query.docs.length < pageSize) break;
      }
    }

    // 1) 사용자 생성 데이터 컬렉션 삭제
    await deleteByQuery('todos');
    await deleteByQuery('plans');
    await deleteByQuery('categories');
    await deleteByQuery('routines');

    // 2) 사용자 프로필 문서 삭제
    final userDoc = FirebaseFirestore.instance.collection('users').doc(uid);
    try {
      await userDoc.delete();
    } catch (_) {
      // 이미 없을 수 있음
    }
  }

  Future<String?> _promptForPassword(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool obscure = true;
        return Dialog(
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            color: Colors.white,
            child: StatefulBuilder(
              builder: (context, setStateSB) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      CupertinoIcons.lock,
                      color: Colors.black,
                      size: 22,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '비밀번호 확인',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '계정을 삭제하려면 비밀번호를 다시 입력하세요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.black),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: controller,
                      obscureText: obscure,
                      style: const TextStyle(
                        fontWeight: FontWeight.w400,
                        color: Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: '비밀번호를 입력하세요',
                        hintStyle: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                        border: const OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscure ? Icons.visibility_off : Icons.visibility,
                            color: Colors.grey[600],
                            size: 20,
                          ),
                          onPressed: () {
                            setStateSB(() {
                              obscure = !obscure;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(null),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.black,
                                side: BorderSide(
                                  color: Colors.grey[400]!,
                                  width: 1,
                                ),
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
                              onPressed: () => Navigator.of(
                                dialogContext,
                              ).pop(controller.text.trim()),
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
                              child: const Text('확인'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
    return result;
  }

  Future<Map<String, String>?> _promptForPasswordChange(
    BuildContext context,
  ) async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    final result = await showDialog<Map<String, String>?>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool obscureCurrent = true;
        bool obscureNew = true;
        bool obscureConfirm = true;
        String? errorText;
        return Dialog(
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            color: Colors.white,
            child: StatefulBuilder(
              builder: (context, setStateSB) {
                void submit() {
                  final current = currentController.text.trim();
                  final next = newController.text.trim();
                  final confirm = confirmController.text.trim();
                  String? localError;
                  if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
                    localError = '모든 항목을 입력해주세요.';
                  } else if (next.length < 8) {
                    localError = '비밀번호는 8자 이상이어야 합니다';
                  } else if (next.length > 20) {
                    localError = '비밀번호는 20자 이하여야 합니다';
                  } else if (!RegExp(r'[a-zA-Z]').hasMatch(next)) {
                    localError = '영문자를 포함해야 합니다';
                  } else if (!RegExp(r'[0-9]').hasMatch(next)) {
                    localError = '숫자를 포함해야 합니다';
                  } else if (next != confirm) {
                    localError = '비밀번호가 일치하지 않습니다';
                  } else if (current == next) {
                    localError = '현재 비밀번호와 다른 새 비밀번호를 사용해주세요.';
                  }
                  if (localError != null) {
                    setStateSB(() => errorText = localError);
                    return;
                  }
                  Navigator.of(
                    dialogContext,
                  ).pop({'current': current, 'new': next});
                }

                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        CupertinoIcons.lock_rotation,
                        color: Colors.black,
                        size: 22,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '비밀번호 변경',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '현재 비밀번호를 확인하고 새 비밀번호로 변경합니다.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                      ),
                      const SizedBox(height: 16),
                      // 현재 비밀번호
                      TextField(
                        controller: currentController,
                        obscureText: obscureCurrent,
                        style: const TextStyle(
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                        decoration: InputDecoration(
                          hintText: '현재 비밀번호',
                          hintStyle: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 13,
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.zero,
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureCurrent
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.grey[600],
                              size: 20,
                            ),
                            onPressed: () {
                              setStateSB(() {
                                obscureCurrent = !obscureCurrent;
                              });
                            },
                          ),
                        ),
                        onSubmitted: (_) => submit(),
                      ),
                      const SizedBox(height: 12),
                      // 새 비밀번호
                      TextField(
                        controller: newController,
                        obscureText: obscureNew,
                        style: const TextStyle(
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                        decoration: InputDecoration(
                          hintText: '8자~20자 영문+숫자 조합',
                          hintStyle: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 13,
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.zero,
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureNew
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.grey[600],
                              size: 20,
                            ),
                            onPressed: () {
                              setStateSB(() {
                                obscureNew = !obscureNew;
                              });
                            },
                          ),
                        ),
                        onSubmitted: (_) => submit(),
                      ),
                      const SizedBox(height: 12),
                      // 새 비밀번호 확인
                      TextField(
                        controller: confirmController,
                        obscureText: obscureConfirm,
                        style: const TextStyle(
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                        decoration: InputDecoration(
                          hintText: '새 비밀번호 확인',
                          hintStyle: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 13,
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.zero,
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureConfirm
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.grey[600],
                              size: 20,
                            ),
                            onPressed: () {
                              setStateSB(() {
                                obscureConfirm = !obscureConfirm;
                              });
                            },
                          ),
                        ),
                        onSubmitted: (_) => submit(),
                      ),
                      if (errorText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          errorText!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: OutlinedButton(
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(null),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.black,
                                  side: BorderSide(
                                    color: Colors.grey[400]!,
                                    width: 1,
                                  ),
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
                                onPressed: submit,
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
                                child: const Text('변경'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
    return result;
  }

  Future<void> _showInfoDialog(
    BuildContext context, {
    required String title,
    required String message,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(CupertinoIcons.info, color: Colors.black, size: 22),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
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
                    child: const Text('확인'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showLoading(BuildContext context) async {
    // Do not await so we can continue work while the dialog is shown
    // The caller is responsible for popping this dialog.
    // ignore: discarded_futures
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
        ),
      ),
    );
  }
}
