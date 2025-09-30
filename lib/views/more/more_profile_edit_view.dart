import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class MyPageProfileEditPage extends StatefulWidget {
  const MyPageProfileEditPage({super.key});

  @override
  State<MyPageProfileEditPage> createState() => _MyPageProfileEditPageState();
}

class _MyPageProfileEditPageState extends State<MyPageProfileEditPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  bool _isSaving = false;
  String? _originalName;
  String? _originalEmail;
  String? _photoBase64; // preview photo as base64 stored in Firestore
  String? _originalPhotoBase64;
  bool _isUploadingPhoto = false;

  // Debug helper and temporary comments removed for production build

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _nameController.text = user?.displayName ?? 'Schedy 게스트';
    _emailController.text = user?.email ?? 'user@schedy.app';
    _originalName = _nameController.text;
    _originalEmail = _emailController.text;
    _photoBase64 = null;
    _originalPhotoBase64 = null;
    _loadUserProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadUserProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        if ((data['displayName'] as String?)?.isNotEmpty == true) {
          _nameController.text = data['displayName'];
          _originalName = data['displayName'];
        }
        final savedPhoto = data['photoBase64'] as String?;
        if (savedPhoto != null && savedPhoto.isNotEmpty) {
          setState(() {
            _photoBase64 = savedPhoto;
            _originalPhotoBase64 = savedPhoto;
          });
        }
      }
    } catch (e) {}
  }

  Future<void> _saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final String name = _nameController.text.trim();
    final String email = _emailController.text.trim();

    try {
      if (mounted) setState(() => _isSaving = true);

      final List<Future<void>> pending = [];
      if (name.isNotEmpty && name != user.displayName) {
        pending.add(user.updateDisplayName(name));
      }

      final bool shouldWriteFirestore =
          (name != (_originalName ?? '')) ||
          (email != (_originalEmail ?? '')) ||
          (_photoBase64 != (_originalPhotoBase64 ?? ''));
      if (shouldWriteFirestore) {
        pending.add(
          FirebaseFirestore.instance.collection('users').doc(user.uid).set({
            'displayName': name.isNotEmpty
                ? name
                : (user.displayName ?? 'Schedy User'),
            'email': email,
            if (_photoBase64 != null) 'photoBase64': _photoBase64,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true)),
        );
      }

      await Future.wait(pending);

      if (!mounted) return;
      // context가 여전히 mounted 상태인지 확인
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              '프로필이 업데이트되었습니다',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w300,
              ),
            ),
            backgroundColor: Colors.white,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: Colors.grey[200]!),
            ),
            elevation: 0,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        );
      }
      _originalName = name;
      _originalEmail = email;
      _originalPhotoBase64 = _photoBase64;
      Navigator.of(context).pop(true);
    } on FirebaseException catch (e) {
      // context가 여전히 mounted 상태인지 확인
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('저장 실패: ' + e.code),
            backgroundColor: Colors.red[600],
          ),
        );
      }
    } catch (e) {
      // context가 여전히 mounted 상태인지 확인
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              '프로필 저장에 실패했습니다.',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red[600],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _onChangePhoto() async {
    if (_isUploadingPhoto) return;
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 32,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '프로필 이미지',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Navigator.pop(context, ImageSource.gallery),
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.photo_library,
                              color: Colors.black,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              '앨범에서 선택',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.chevron_right,
                              color: Colors.grey[400],
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Navigator.pop(context, ImageSource.camera),
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.photo_camera,
                              color: Colors.black,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              '카메라로 촬영',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.chevron_right,
                              color: Colors.grey[400],
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(foregroundColor: Colors.black),
                    child: const Text('닫기'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (source == null) {
      return;
    }

    try {
      setState(() => _isUploadingPhoto = true);
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
      );
      if (picked == null) {
        setState(() => _isUploadingPhoto = false);
        return;
      }

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        setState(() => _isUploadingPhoto = false);
        return;
      }

      final file = File(picked.path);
      final bytes = await file.readAsBytes();
      final b64 = base64Encode(bytes);
      setState(() {
        _photoBase64 = b64;
        _isUploadingPhoto = false;
      });
    } on FirebaseException catch (e) {
      setState(() => _isUploadingPhoto = false);
      // context가 여전히 mounted 상태인지 확인
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('업로드 실패: ' + e.code),
            backgroundColor: Colors.red[600],
          ),
        );
      }
    } catch (e) {
      setState(() => _isUploadingPhoto = false);
      // context가 여전히 mounted 상태인지 확인
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              '사진 업로드에 실패했습니다.',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red[600],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final String initial = (user?.displayName?.isNotEmpty == true)
        ? user!.displayName!.characters.first.toUpperCase()
        : 'S';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context, false),
          icon: const Icon(Icons.chevron_left, size: 24, color: Colors.black),
        ),
        title: const Text(
          '프로필 편집',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w300,
            fontSize: 15,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveProfile,
            child: const Text('완료', style: TextStyle(color: Colors.black)),
            style: TextButton.styleFrom(foregroundColor: Colors.black),
          ),
        ],
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _CenteredLabel(text: 'PROFILE IMAGE', lineWidth: 48),
            const SizedBox(height: 16),
            Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey[100],
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: ClipOval(
                      child: (_photoBase64 != null && _photoBase64!.isNotEmpty)
                          ? Image.memory(
                              base64Decode(_photoBase64!),
                              width: 96,
                              height: 96,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) => Center(
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w300,
                                  ),
                                ),
                              ),
                            )
                          : Center(
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ),
                    ),
                  ),
                  Positioned(
                    bottom: -4,
                    right: -4,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      elevation: 0,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _isUploadingPhoto ? null : _onChangePhoto,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: _isUploadingPhoto
                              ? const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.black,
                                    ),
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
            const _CenteredLabel(text: 'BASIC INFO', lineWidth: 64),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                border: Border.all(color: Colors.grey[100]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '닉네임',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black,
                      fontWeight: FontWeight.w300,
                    ),
                    decoration: InputDecoration(
                      hintText: '닉네임을 입력하세요',
                      hintStyle: TextStyle(color: Colors.grey[400]),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                border: Border.all(color: Colors.grey[100]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '이메일',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _emailController,
                    enabled: false,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black,
                      fontWeight: FontWeight.w300,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _CenteredLabel extends StatelessWidget {
  final String text;
  final double lineWidth;
  const _CenteredLabel({required this.text, required this.lineWidth});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 6),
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
        const SizedBox(height: 6),
        Center(
          child: Container(width: lineWidth, height: 2, color: Colors.black),
        ),
      ],
    );
  }
}
