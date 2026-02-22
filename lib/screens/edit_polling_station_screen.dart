import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';
import '../models/polling_station.dart';
import '../providers/app_state.dart';
import '../widgets/connectivity_banner.dart';

class EditPollingStationScreen extends StatefulWidget {
  const EditPollingStationScreen({super.key});
  @override
  State<EditPollingStationScreen> createState() => _EditPollingStationScreenState();
}

class _EditPollingStationScreenState extends State<EditPollingStationScreen> {
  final _db = DatabaseHelper();
  final _state = AppState();
  var _stations = <PollingStation>[];

  final _validPrefixes = ['โรงเรียน', 'วัด', 'เต็นท์', 'ศาลา', 'หอประชุม'];

  @override
  void initState() {
    super.initState();
    _fetchStations();
  }

  Future<void> _fetchStations() async {
    var list = await _db.getAllStations();
    if (!mounted) return;
    setState(() => _stations = list);
  }

  bool _checkPrefix(String name) {
    for (var p in _validPrefixes) {
      if (name.startsWith(p)) return true;
    }
    return false;
  }

  Future<void> _editStation(PollingStation st) async {
    await showDialog(
      context: context,
      builder: (_) => _EditStationDialog(
        station: st,
        db: _db,
        checkPrefix: _checkPrefix,
        state: _state,
      ),
    );
    _fetchStations();
  }

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Polling Station'),
        backgroundColor: Colors.indigo, foregroundColor: Colors.white),
      body: Column(children: [
        const ConnectivityBanner(),
        Expanded(
          child: _stations.isEmpty
            ? const Center(child: Text('ไม่มีข้อมูล'))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _stations.length,
                itemBuilder: (_, i) {
                  var st = _stations[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                        child: Text('${st.stationId}')),
                      title: Text(st.stationName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${st.zone} • ${st.province}'),
                      trailing: const Icon(Icons.edit, color: Colors.indigo),
                      onTap: () => _editStation(st),
                    ),
                  );
                }),
        ),
      ]),
    );
  }
}

class _EditStationDialog extends StatefulWidget {
  final PollingStation station;
  final DatabaseHelper db;
  final bool Function(String) checkPrefix;
  final AppState state;
  const _EditStationDialog({required this.station, required this.db, required this.checkPrefix, required this.state});
  @override
  State<_EditStationDialog> createState() => _EditStationDialogState();
}

class _EditStationDialogState extends State<_EditStationDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _zoneCtrl;
  late final TextEditingController _provCtrl;
  String? _nameError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.station.stationName);
    _zoneCtrl = TextEditingController(text: widget.station.zone);
    _provCtrl = TextEditingController(text: widget.station.province);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _zoneCtrl.dispose();
    _provCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    var name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'กรุณากรอกชื่อหน่วย');
      return;
    }
    if (!widget.checkPrefix(name)) {
      setState(() => _nameError = 'ชื่อต้องขึ้นต้นด้วย: โรงเรียน, วัด, เต็นท์, ศาลา, หอประชุม');
      return;
    }
    final zone = _zoneCtrl.text.trim();
    final prov = _provCtrl.text.trim();
    _saving = true;
    setState(() {});
    var dup = await widget.db.isDuplicateStationName(name, widget.station.stationId);
    if (!mounted) return;
    if (dup) {
      _saving = false;
      setState(() => _nameError = 'ชื่อหน่วยนี้มีอยู่แล้ว');
      return;
    }
    setState(() => _nameError = null);
    int cnt = await widget.db.countIncidentsByStation(widget.station.stationId);
    if (!mounted) return;
    if (cnt > 0) {
      var yes = await showDialog<bool>(context: context, builder: (c2) {
        return AlertDialog(
          title: const Text('ยืนยันการแก้ไข'),
          content: Text('หน่วยนี้มีประวัติร้องเรียน $cnt เรื่อง ต้องการแก้ไขหรือไม่?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c2, false), child: const Text('ยกเลิก')),
            ElevatedButton(onPressed: () => Navigator.pop(c2, true), child: const Text('ยืนยัน')),
          ],
        );
      });
      if (!mounted) return;
      if (yes != true) { _saving = false; setState(() {}); return; }
    }
    var updated = PollingStation(
      stationId: widget.station.stationId,
      stationName: name,
      zone: zone,
      province: prov,
    );
    await widget.db.updateStation(updated);
    widget.state.addActivity('Updated station: $name');
    _saving = false;
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('แก้ไขหน่วย #${widget.station.stationId}'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: _nameCtrl,
          decoration: InputDecoration(
            labelText: 'ชื่อหน่วยเลือกตั้ง', border: const OutlineInputBorder(),
            errorText: _nameError),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _zoneCtrl,
          decoration: const InputDecoration(labelText: 'เขต', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _provCtrl,
          decoration: const InputDecoration(labelText: 'จังหวัด', border: OutlineInputBorder()),
        ),
      ])),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ยกเลิก')),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
            ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('บันทึก')),
      ],
    );
  }
}
