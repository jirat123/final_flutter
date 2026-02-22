import 'package:flutter/material.dart';
import '../providers/app_state.dart';

class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState(),
      builder: (ctx, _) {
        final s = AppState();
        if (!s.isGlobalLoading) return const SizedBox.shrink();
        return Container(
          color: Colors.black38,
          child: Center(
            child: Card(
              elevation: 8,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircularProgressIndicator(),
                  if (s.globalLoadingText.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(s.globalLoadingText,
                      style: const TextStyle(fontSize: 14)),
                  ],
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}
