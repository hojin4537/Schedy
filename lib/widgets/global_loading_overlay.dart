import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/common/loading_state_model.dart';

class GlobalLoadingOverlay extends StatelessWidget {
  final Widget child;

  const GlobalLoadingOverlay({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<LoadingStateModel>(
      builder: (context, loadingState, child) {
        return Stack(
          children: [
            child!,
            if (loadingState.isLoading)
              Container(
                color: Colors.white,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                      ),
                      if (loadingState.loadingMessage != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          loadingState.loadingMessage!,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: Colors.black87,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
      child: child,
    );
  }
}
