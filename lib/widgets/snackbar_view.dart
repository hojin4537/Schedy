import 'package:flutter/material.dart';

class CommonSnackBar {
  static SnackBar build(
    String message, {
    double borderWidth = 1.0,
    Color? borderColor,
    double backgroundOpacity = 0.5,
    Duration duration = const Duration(seconds: 2),
  }) {
    return SnackBar(
      content: Text(
        message,
        style: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
      ),
      backgroundColor: Colors.white.withOpacity(backgroundOpacity),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(
          color: borderColor ?? Colors.grey[300]!,
          width: borderWidth,
        ),
      ),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      duration: duration,
    );
  }

  static void show(
    BuildContext context,
    String message, {

    double borderWidth = 1.0,
    Color? borderColor,
    double backgroundOpacity = 0.5,
    Duration duration = const Duration(seconds: 2),
  }) {
    // context가 여전히 mounted 상태인지 확인
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        build(
          message,
          borderWidth: borderWidth,
          borderColor: borderColor,
          backgroundOpacity: backgroundOpacity,
          duration: duration,
        ),
      );
    }
  }
}
