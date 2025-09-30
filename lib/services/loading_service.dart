import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/common/loading_state_model.dart';

class LoadingService {
  static void showLoading(BuildContext context, [String? message]) {
    final loadingState = Provider.of<LoadingStateModel>(context, listen: false);
    loadingState.showLoading(message);
  }

  static void hideLoading(BuildContext context) {
    final loadingState = Provider.of<LoadingStateModel>(context, listen: false);
    loadingState.hideLoading();
  }

  static void updateLoadingMessage(BuildContext context, String message) {
    final loadingState = Provider.of<LoadingStateModel>(context, listen: false);
    loadingState.updateLoadingMessage(message);
  }

  // 비동기 작업을 자동으로 로딩 상태로 감싸는 헬퍼
  static Future<T> withLoading<T>(
    BuildContext context,
    Future<T> Function() asyncFunction, {
    String? loadingMessage,
    String? successMessage,
  }) async {
    try {
      showLoading(context, loadingMessage);
      final result = await asyncFunction();
      hideLoading(context);
      return result;
    } catch (e) {
      hideLoading(context);
      rethrow;
    }
  }

  // 페이지 초기화 시 로딩 표시
  static void showPageLoading(BuildContext context, String message) {
    showLoading(context, message);
  }

  // 페이지 초기화 완료 시 로딩 숨기기
  static void hidePageLoading(BuildContext context) {
    hideLoading(context);
  }
}
