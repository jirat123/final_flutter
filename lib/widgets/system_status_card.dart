import 'package:flutter/material.dart';
import '../providers/app_state.dart';

class SystemStatusCard extends StatelessWidget {
  const SystemStatusCard({super.key});

  ({String label, Color color, bool spinning}) _cloudStatus(AppState s) {
    if (s.isSyncing) {
      return (label: 'Syncing...', color: Colors.blue, spinning: true);
    }
    if (!s.isOnline) {
      return (label: 'Offline', color: Colors.red, spinning: false);
    }
    if (s.isSynced) {
      return (label: 'Synced', color: Colors.green, spinning: false);
    }
    return (label: 'Online', color: Colors.green, spinning: false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState(),
      builder: (ctx, _) {
        final s = AppState();
        return Card(
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [
                  Icon(Icons.monitor_heart, color: Colors.indigo),
                  SizedBox(width: 8),
                  Text('System Status',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ]),
                const Divider(),
                _statusRow(Icons.storage, 'Database (SQLite)',
                  s.isDatabaseReady ? 'Ready' : 'Loading',
                  s.isDatabaseReady ? Colors.green : Colors.orange),
                Builder(builder: (_) {
                  final cs = _cloudStatus(s);
                  return _statusRow(Icons.cloud, 'Cloud Sync (Firebase)',
                    cs.label, cs.color, spinning: cs.spinning);
                }),
                _statusRow(Icons.psychology, 'AI Model (TFLite)',
                  s.isAiProcessing ? 'Processing' : s.isAiLoaded ? 'Loaded' : 'Idle',
                  s.isAiProcessing ? Colors.orange : s.isAiLoaded ? Colors.green : Colors.grey),
                _statusRow(Icons.wifi, 'Network',
                  s.isOnline ? 'Online' : 'Offline',
                  s.isOnline ? Colors.green : Colors.red),
                if (s.lastSyncTime != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      const Icon(Icons.access_time, size: 16, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text('Last Sync: ${_fmtTime(s.lastSyncTime!)}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ]),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statusRow(IconData ic, String label, String status, Color color,
      {bool spinning = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Icon(ic, size: 20, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (spinning) ...[
              SizedBox(width: 10, height: 10,
                child: CircularProgressIndicator(strokeWidth: 1.5, color: color)),
              const SizedBox(width: 5),
            ],
            Text(status,
              style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  String _fmtTime(DateTime t) {
    return '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}:'
        '${t.second.toString().padLeft(2, '0')}';
  }
}
