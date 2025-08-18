import 'package:flutter/material.dart';

class SplashPreviewPage extends StatelessWidget {
  const SplashPreviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: const Center(
        child: Text(
          'S',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'FiraSans',
            fontSize: 180,
            fontWeight: FontWeight.w500,
            color: Colors.black,
          ),
        ),
      ),
    );
  }
}
