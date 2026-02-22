import 'dart:io';
import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';
import '../helpers/firebase_helper.dart';
import '../models/incident_report.dart';
import '../providers/app_state.dart';
import '../widgets/connectivity_banner.dart';

class IncidentListScreen extends StatefulWidget {
  const IncidentListScreen({super.key});
  @override
  State<IncidentListScreen> createState() => _IncidentListScreenState();
}

class _IncidentListScreenState extends State<IncidentListScreen> {
  final _db = DatabaseHelper();
  final _fb = FirebaseHelper();
  final _state = AppState();
  var _reports = <IncidentReport>[];

  @override
  void initState() {
    super.initState();
    _fetchReports();
    _state.addListener(_onStateChange);
  }

  void _onStateChange() {
    if (_state.isSynced && mounted) {
      _fetchReports();
    }
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChange);
    super.dispose();
  }

  Future<void> _fetchReports() async {
    var list = await _db.getAllReportsJoin();
    if (!mounted) return;
    setState(() => _reports = list);
  }

  Future<void> _deleteReport(IncidentReport rp) async {
    var yes = await showDialog<bool>(context: context, builder: (c) {
      return AlertDialog(
        title: const Text('ยืนยันการลบ'),
        content: Text('ต้องการลบรายงาน #${rp.reportId} หรือไม่?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('ยกเลิก')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('ลบ')),
        ],
      );
    });
    if (yes != true || !mounted) return;
    await _db.deleteReport(rp.reportId!);
    _state.addActivity('Deleted report #${rp.reportId} from SQLite');
    _fb.deleteReport(rp.reportId!);
    if (!mounted) return;
    _fetchReports();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ลบรายงานสำเร็จ')));
  }

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      appBar: AppBar(title: const Text('Incident List'),
        backgroundColor: Colors.indigo, foregroundColor: Colors.white),
      body: Column(children: [
        const ConnectivityBanner(),
        Expanded(
          child: ListenableBuilder(
            listenable: _state,
            builder: (_, __) => _reports.isEmpty
              ? const Center(child: Text('ไม่มีข้อมูล', style: TextStyle(fontSize: 16)))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _reports.length,
                  itemBuilder: (_, i) {
                    var rp = _reports[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (rp.evidencePhoto.isNotEmpty && File(rp.evidencePhoto).existsSync())
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(File(rp.evidencePhoto),
                                width: 70, height: 70, fit: BoxFit.cover))
                          else
                            Container(width: 70, height: 70,
                              decoration: BoxDecoration(
                                color: Colors.grey[300],
                                borderRadius: BorderRadius.circular(8)),
                              child: const Icon(Icons.image_not_supported, color: Colors.grey)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('#${rp.reportId}  ${rp.stationName ?? ''}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text('ประเภท: ${rp.typeName ?? ''}'),
                              Text('ผู้แจ้ง: ${rp.reporterName}'),
                              if (rp.description.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text('รายละเอียด: ${rp.description}',
                                  style: TextStyle(color: Colors.grey[700], fontSize: 12)),
                              ],
                              Text('วันที่: ${rp.timestamp}', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  _syncBadge(rp),
                                ],
                              ),
                              if (rp.aiResult.isNotEmpty) ...[  
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.indigo.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.indigo.withValues(alpha: 0.3)),
                                  ),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    const Icon(Icons.psychology, size: 14, color: Colors.indigo),
                                    const SizedBox(width: 4),
                                    Flexible(child: Text(
                                      'AI: ${rp.aiResult}  ${(rp.aiConfidence * 100).toStringAsFixed(1)}%',
                                      style: const TextStyle(fontSize: 12, color: Colors.indigo,
                                        fontWeight: FontWeight.w600))),
                                  ]),
                                ),
                                const SizedBox(height: 2),
                                Text('model_unquant.tflite',
                                  style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                              ],
                            ],
                          )),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteReport(rp)),
                        ],
                      ),
                    ),
                  );
                }),
          ),
        ),
      ]),
    );
  }

  Widget _syncBadge(IncidentReport rp) {
    if (rp.isSynced) {
      return _badge(
        color: Colors.green, icon: Icons.cloud_done, label: 'Synced', spinning: false);
    }
    if (_state.isSyncing) {
      return _badge(
        color: Colors.blue, icon: Icons.sync, label: 'Syncing...', spinning: true);
    }
    return _badge(
      color: Colors.orange, icon: Icons.cloud_off, label: 'ยังไม่ได้ Sync', spinning: false);
  }

  Widget _badge({required MaterialColor color, required IconData icon,
      required String label, required bool spinning}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        spinning
          ? SizedBox(width: 12, height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 1.5, color: color[700]))
          : Icon(icon, size: 12, color: color[700]),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(
          fontSize: 11, fontWeight: FontWeight.w600, color: color[700])),
      ]),
    );
  }
}
