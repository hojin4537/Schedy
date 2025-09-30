import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class GuestService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 게스트 로그인
  Future<User?> signInAnonymously() async {
    try {
      final userCredential = await _auth.signInAnonymously();
      final user = userCredential.user;

      if (user != null) {
        // 게스트 사용자 기본 정보 설정
        await _updateGuestUserProfile(user);
      }

      return user;
    } catch (e) {
      print('게스트 로그인 오류: $e');

      // 구체적인 오류 메시지 제공
      if (e.toString().contains('admin-restricted-operation')) {
        print('Firebase Anonymous Auth가 비활성화되어 있습니다.');
        print(
          'Firebase Console → Authentication → Sign-in method → Anonymous → Enable 해주세요.',
        );
      }

      return null;
    }
  }

  // 게스트 사용자 프로필 정보 업데이트
  Future<void> _updateGuestUserProfile(User user) async {
    try {
      // 게스트 사용자의 기본 정보 설정
      await user.updateDisplayName('Schedy 게스트');

      // Firestore에 게스트 정보 저장 (표시용 이메일 포함)
      await _saveGuestProfileToFirestore(user);
    } catch (e) {
      print('게스트 프로필 업데이트 오류: $e');
    }
  }

  // Firestore에 게스트 프로필 정보 저장
  Future<void> _saveGuestProfileToFirestore(User user) async {
    try {
      final firestore = FirebaseFirestore.instance;
      await firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'displayName': 'Schedy 게스트',
        // Anonymous Auth는 인증 이메일을 설정할 수 없으므로 Firestore에 표시용 이메일 저장
        'email': 'guest@schedy.app',
        'isGuest': true,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      print('게스트 사용자 정보가 Firestore에 저장되었습니다.');
    } catch (e) {
      print('Firestore 저장 오류: $e');
    }
  }

  // 현재 게스트 사용자 확인
  bool isGuestUser() {
    final user = _auth.currentUser;
    return user != null && user.isAnonymous;
  }

  // 게스트 계정 삭제 (게스트 모드 종료 시)
  Future<void> deleteGuestAccount() async {
    try {
      final user = _auth.currentUser;
      if (user != null && user.isAnonymous) {
        await user.delete();
      }
    } catch (e) {
      print('게스트 계정 삭제 오류: $e');
    }
  }

  // 로컬 게스트 모드 (Firebase Anonymous Auth 실패 시 대안)
  Future<bool> startLocalGuestMode() async {
    try {
      // 로컬에 게스트 상태 저장 (필요 시 구현)
      return true;
    } catch (e) {
      print('로컬 게스트 모드 시작 오류: $e');
      return false;
    }
  }
}
