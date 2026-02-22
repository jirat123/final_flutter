import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/polling_station.dart';
import '../models/violation_type.dart';
import '../models/incident_report.dart';

class DatabaseHelper {
  static Database? _db;
  static final DatabaseHelper _inst = DatabaseHelper._();
  DatabaseHelper._();
  factory DatabaseHelper() => _inst;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _openDb();
    return _db!;
  }

  Future<Database> _openDb() async {
    var dir = await getApplicationDocumentsDirectory();
    var p = join(dir.path, 'election_watch.db');
    return openDatabase(p, version: 2, onCreate: _createTables, onUpgrade: _upgradeDb);
  }

  Future<void> _upgradeDb(Database db, int oldVer, int newVer) async {
    if (oldVer < 2) {
      await db.execute('ALTER TABLE incident_report ADD COLUMN is_synced INTEGER DEFAULT 0');
    }
  }

  Future<void> _createTables(Database db, int ver) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS polling_station (station_id INTEGER PRIMARY KEY, station_name TEXT NOT NULL, zone TEXT NOT NULL, province TEXT NOT NULL)'
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS violation_type (type_id INTEGER PRIMARY KEY, type_name TEXT NOT NULL, severity TEXT NOT NULL)'
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS incident_report (report_id INTEGER PRIMARY KEY AUTOINCREMENT, station_id INTEGER NOT NULL, type_id INTEGER NOT NULL, reporter_name TEXT NOT NULL, description TEXT NOT NULL, evidence_photo TEXT, timestamp TEXT NOT NULL, ai_result TEXT, ai_confidence REAL, is_synced INTEGER DEFAULT 0, FOREIGN KEY (station_id) REFERENCES polling_station(station_id), FOREIGN KEY (type_id) REFERENCES violation_type(type_id))'
    );
    await _seed(db);
  }

  Future<void> _seed(Database db) async {
    var stations = [
      {'station_id': 101, 'station_name': 'โรงเรียนวัดพระมหาธาตุ', 'zone': 'เขต 1', 'province': 'นครศรีธรรมราช'},
      {'station_id': 102, 'station_name': 'เต็นท์หน้าตลาดท่าวัง', 'zone': 'เขต 1', 'province': 'นครศรีธรรมราช'},
      {'station_id': 103, 'station_name': 'ศาลากลางหมู่บ้านคีรีวง', 'zone': 'เขต 2', 'province': 'นครศรีธรรมราช'},
      {'station_id': 104, 'station_name': 'หอประชุมอำเภอทุ่งสง', 'zone': 'เขต 3', 'province': 'นครศรีธรรมราช'},
    ];
    for (var s in stations) {
      await db.insert('polling_station', s);
    }

    var types = [
      {'type_id': 1, 'type_name': 'ซื้อสิทธิ์ขายเสียง (Buying Votes)', 'severity': 'High'},
      {'type_id': 2, 'type_name': 'ขนคนไปลงคะแนน (Transportation)', 'severity': 'High'},
      {'type_id': 3, 'type_name': 'หาเสียงเกินเวลา (Overtime Campaign)', 'severity': 'Medium'},
      {'type_id': 4, 'type_name': 'ทำลายป้ายหาเสียง (Vandalism)', 'severity': 'Low'},
      {'type_id': 5, 'type_name': 'เจ้าหน้าที่วางตัวไม่เป็นกลาง (Bias Official)', 'severity': 'High'},
    ];
    for (var t in types) {
      await db.insert('violation_type', t);
    }
  }

  Future<List<PollingStation>> getAllStations() async {
    var d = await database;
    var rows = await d.query('polling_station', orderBy: 'station_id ASC');
    return rows.map((r) => PollingStation.fromMap(r)).toList();
  }

  Future<int> updateStation(PollingStation st) async {
    var d = await database;
    return d.update('polling_station', st.toMap(),
        where: 'station_id = ?', whereArgs: [st.stationId]);
  }

  Future<bool> isDuplicateStationName(String name, int excludeId) async {
    var d = await database;
    var r = await d.rawQuery(
        'SELECT COUNT(*) as cnt FROM polling_station WHERE station_name = ? AND station_id != ?',
        [name, excludeId]);
    return (r.first['cnt'] as int) > 0;
  }

  Future<int> countIncidentsByStation(int sid) async {
    var d = await database;
    var r = await d.rawQuery(
        'SELECT COUNT(*) as cnt FROM incident_report WHERE station_id = ?', [sid]);
    return r.first['cnt'] as int;
  }

  Future<List<ViolationType>> getAllViolationTypes() async {
    var d = await database;
    var rows = await d.query('violation_type', orderBy: 'type_id ASC');
    return rows.map((r) => ViolationType.fromMap(r)).toList();
  }

  Future<int> insertReport(IncidentReport rp) async {
    var d = await database;
    return d.insert('incident_report', rp.toMap());
  }

  Future<int> countAllReports() async {
    var d = await database;
    var r = await d.rawQuery('SELECT COUNT(*) as cnt FROM incident_report');
    return r.first['cnt'] as int;
  }

  Future<List<Map<String, dynamic>>> getTop3Stations() async {
    var d = await database;
    return d.rawQuery(
      'SELECT ps.station_name, COUNT(*) as cnt FROM incident_report ir '
      'JOIN polling_station ps ON ir.station_id = ps.station_id '
      'GROUP BY ir.station_id ORDER BY cnt DESC LIMIT 3');
  }

  Future<List<IncidentReport>> getAllReportsJoin() async {
    var d = await database;
    var rows = await d.rawQuery(
      'SELECT ir.*, ps.station_name, vt.type_name '
      'FROM incident_report ir '
      'JOIN polling_station ps ON ir.station_id = ps.station_id '
      'JOIN violation_type vt ON ir.type_id = vt.type_id '
      'ORDER BY ir.report_id DESC');
    return rows.map((r) => IncidentReport.fromMap(r)).toList();
  }

  Future<int> deleteReport(int id) async {
    var d = await database;
    return d.delete('incident_report', where: 'report_id = ?', whereArgs: [id]);
  }

  Future<List<IncidentReport>> getUnsyncedReports() async {
    var d = await database;
    var rows = await d.query('incident_report', where: 'is_synced = 0');
    return rows.map((r) => IncidentReport.fromMap(r)).toList();
  }

  Future<void> markSynced(int reportId) async {
    var d = await database;
    await d.update('incident_report', {'is_synced': 1},
        where: 'report_id = ?', whereArgs: [reportId]);
  }

  Future<List<IncidentReport>> searchReports({String? keyword, String? severity}) async {
    var d = await database;
    var q = 'SELECT ir.*, ps.station_name, vt.type_name, vt.severity '
        'FROM incident_report ir '
        'JOIN polling_station ps ON ir.station_id = ps.station_id '
        'JOIN violation_type vt ON ir.type_id = vt.type_id WHERE 1=1';
    var args = <dynamic>[];
    if (keyword != null && keyword.isNotEmpty) {
      q += ' AND (ir.reporter_name LIKE ? OR ir.description LIKE ?)';
      args.add('%$keyword%');
      args.add('%$keyword%');
    }
    if (severity != null && severity.isNotEmpty) {
      q += ' AND vt.severity = ?';
      args.add(severity);
    }
    q += ' ORDER BY ir.report_id DESC';
    var rows = await d.rawQuery(q, args);
    return rows.map((r) => IncidentReport.fromMap(r)).toList();
  }
}
