import 'package:flutter/material.dart';
import '../providers/app_state.dart';

class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState(),
      builder: (ctx, _) {
        final online = AppState().isOnline;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 4),
          color: online ? Colors.green : Colors.red.shade700,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(online ? Icons.wifi : Icons.wifi_off,
              size: 14, color: Colors.white),
            const SizedBox(width: 6),
            Text(online ? 'Online' : 'Offline',
              style: const TextStyle(color: Colors.white, fontSize: 12,
                fontWeight: FontWeight.w600)),
          ]),
        );
      },
    );
  }
}
