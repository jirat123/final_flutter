import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/incident_report.dart';
import '../providers/app_state.dart';
import 'database_helper.dart';

class FirebaseHelper {
  static final FirebaseHelper _inst = FirebaseHelper._();
  FirebaseHelper._();
  factory FirebaseHelper() => _inst;

  final _col = FirebaseFirestore.instance.collection('incident_reports');
  final _state = AppState();

  Future<void> addReport(IncidentReport rp) async {
    _state.setSyncing();
    try {
      await _col.add(rp.toFirestoreMap());
      if (rp.reportId != null) {
        await DatabaseHelper().markSynced(rp.reportId!);
      }
      _state.setSynced();
      _state.addActivity('Synced report #${rp.reportId} to Firebase');
    } catch (_) {
      _state.setSyncError();
    }
  }

  Future<void> syncAllUnsynced() async {
    try {
      var pending = await DatabaseHelper().getUnsyncedReports();
      if (pending.isEmpty) return;
      _state.setSyncing();
      _state.addActivity('Auto-sync: found ${pending.length} unsynced report(s)');
      for (var rp in pending) {
        try {
          await _col.add(rp.toFirestoreMap());
          await DatabaseHelper().markSynced(rp.reportId!);
          _state.addActivity('Auto-synced report #${rp.reportId}');
        } catch (e) {
          _state.addActivity('Auto-sync failed for #${rp.reportId}: $e');
        }
      }
      _state.setSynced();
    } catch (e) {
      _state.setSyncError();
    }
  }

  Future<void> deleteReport(int rpId) async {
    _state.setSyncing();
    try {
      var snap = await _col.where('report_id', isEqualTo: rpId).get();
      for (var d in snap.docs) { await d.reference.delete(); }
      _state.setSynced();
      _state.addActivity('Deleted report from Firebase');
    } catch (_) {
      _state.setSyncError();
    }
  }
}
