import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../helpers/database_helper.dart';
import '../helpers/firebase_helper.dart';
import '../helpers/tflite_helper.dart';
import '../models/polling_station.dart';
import '../models/violation_type.dart';
import '../models/incident_report.dart';
import '../providers/app_state.dart';
import '../widgets/connectivity_banner.dart';
import '../widgets/ai_analysis_panel.dart';

class ReportIncidentScreen extends StatefulWidget {
  const ReportIncidentScreen({super.key});
  @override
  State<ReportIncidentScreen> createState() => _ReportIncidentScreenState();
}

class _ReportIncidentScreenState extends State<ReportIncidentScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _nameFocus = FocusNode();
  final _descFocus = FocusNode();
  final _db = DatabaseHelper();
  final _fb = FirebaseHelper();
  final _tfl = TfliteHelper();
  final _picker = ImagePicker();
  final _state = AppState();

  var _stations = <PollingStation>[];
  var _violations = <ViolationType>[];
  int? _selStationId;
  int? _selTypeId;
  String? _photoPath;
  String? _aiLabel;
  double? _aiConf;
  String? _mappedTypeName;
  bool _loading = true;
  bool _isSaving = false;
  bool _disposed = false;
  bool _aiProcessing = false;
  String? _nameErr;
  String? _descErr;

  final _aiToType = {
    'Money': 1,
    'Crowd': 2,
    'Campaign': 3,
    'Poster': 4,
    'Official': 5,
  };

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    _state.setGlobalLoading(true, 'Loading data...');
    var s = await _db.getAllStations();
    if (!mounted) { _state.setGlobalLoading(false); return; }
    var v = await _db.getAllViolationTypes();
    if (!mounted) { _state.setGlobalLoading(false); return; }
    _state.setGlobalLoading(false);
    setState(() { _stations = s; _violations = v; _loading = false; });
  }

  Future<void> _pickPhoto(ImageSource src) async {
    var xf = await _picker.pickImage(source: src, imageQuality: 75);
    if (xf == null || _disposed) return;
    if (!mounted) return;
    setState(() {
      _photoPath = xf.path;
      _aiLabel = null;
      _aiConf = null;
      _mappedTypeName = null;
      _aiProcessing = true;
    });
    _state.addActivity('Photo selected for analysis');
    var res = await _tfl.classifyImage(xf.path);
    if (_disposed || !mounted) return;
    if (res != null && !res.containsKey('error')) {
      var lbl = res['label'] as String;
      var conf = res['confidence'] as double;
      String? mapped;
      if (_aiToType.containsKey(lbl)) {
        var tId = _aiToType[lbl]!;
        var match = _violations.where((v) => v.typeId == tId);
        if (match.isNotEmpty) mapped = match.first.typeName;
      }
      setState(() {
        _aiLabel = lbl;
        _aiConf = conf;
        _aiProcessing = false;
        _mappedTypeName = mapped;
        if (_aiToType.containsKey(lbl)) _selTypeId = _aiToType[lbl];
      });
    } else {
      if (!mounted) return;
      final errMsg = (res != null && res.containsKey('error'))
          ? res['error'] as String
          : _tfl.loadError.isNotEmpty ? _tfl.loadError : 'model_unquant.tflite โหลดไม่ได้';
      setState(() => _aiProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI Error: $errMsg'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 6),
        ));
    }
  }

  String _fmtTs() {
    var n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')} '
        '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}:${n.second.toString().padLeft(2, '0')}';
  }

  Future<void> _save() async {
    if (_isSaving) return;
    bool ok = true;
    String? ne, de;
    if (_nameCtrl.text.trim().isEmpty) { ne = 'กรุณากรอกชื่อผู้แจ้ง'; ok = false; }
    if (_descCtrl.text.trim().isEmpty) { de = 'กรุณากรอกรายละเอียด'; ok = false; }
    if (!ok) {
      setState(() { _nameErr = ne; _descErr = de; });
      return;
    }
    if (_selStationId == null || _selTypeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณาเลือกหน่วยและประเภทความผิด')));
      return;
    }
    final stId = _selStationId!;
    final tpId = _selTypeId!;
    final name = _nameCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final photo = _photoPath ?? '';
    final ts = _fmtTs();
    final aiRes = _aiLabel ?? '';
    final aiConf = _aiConf ?? 0.0;
    _isSaving = true;
    setState(() {});
    _state.setGlobalLoading(true, 'Saving report...');
    final rp = IncidentReport(
      stationId: stId, typeId: tpId,
      reporterName: name, description: desc,
      evidencePhoto: photo, timestamp: ts,
      aiResult: aiRes, aiConfidence: aiConf,
    );
    try {
      final newId = await _db.insertReport(rp);
      rp.reportId = newId;
      _state.addActivity('Report Saved to SQLite');
      _fb.addReport(rp); // fire-and-forget: sync happens in background
    } finally {
      _isSaving = false;
      _state.setGlobalLoading(false);
    }
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.pop(context, true);
    });
  }

  @override
  void deactivate() {
    _nameFocus.unfocus();
    _descFocus.unfocus();
    super.deactivate();
  }

  @override
  void dispose() {
    _disposed = true;
    _nameFocus.dispose();
    _descFocus.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext ctx) {
    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Report Incident'),
          backgroundColor: Colors.indigo, foregroundColor: Colors.white),
        body: Column(children: [
          const ConnectivityBanner(),
          Expanded(
            child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _nameCtrl,
                        focusNode: _nameFocus,
                        decoration: InputDecoration(
                          labelText: 'ชื่อผู้แจ้ง', border: const OutlineInputBorder(),
                          errorText: _nameErr),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _descCtrl,
                        focusNode: _descFocus,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: 'รายละเอียด', border: const OutlineInputBorder(),
                          errorText: _descErr),
                      ),
                      const SizedBox(height: 16),
                      _dropdownField(
                        label: 'หน่วยเลือกตั้ง',
                        child: DropdownButton<int>(
                          value: _selStationId,
                          isExpanded: true,
                          underline: const SizedBox(),
                          hint: const Text('เลือกหน่วยเลือกตั้ง'),
                          items: _stations.map((s) =>
                            DropdownMenuItem(value: s.stationId, child: Text(s.stationName))).toList(),
                          onChanged: (v) => setState(() => _selStationId = v),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _dropdownField(
                        label: 'ประเภทความผิด',
                        child: DropdownButton<int>(
                          value: _selTypeId,
                          isExpanded: true,
                          underline: const SizedBox(),
                          hint: const Text('เลือกประเภทความผิด'),
                          items: _violations.map((v) =>
                            DropdownMenuItem(value: v.typeId,
                              child: Text('${v.typeName} [${v.severity}]'))).toList(),
                          onChanged: (v) => setState(() => _selTypeId = v),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(child: ElevatedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt),
                          label: const Text('กล้อง'))),
                        const SizedBox(width: 12),
                        Expanded(child: ElevatedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library),
                          label: const Text('คลังภาพ'))),
                      ]),
                      const SizedBox(height: 16),
                      if (_photoPath != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(File(_photoPath!),
                            height: 200, width: double.infinity, fit: BoxFit.cover)),
                      if (_aiLabel != null && _aiConf != null) ...[
                        const SizedBox(height: 12),
                        AiAnalysisPanel(
                          label: _aiLabel!,
                          confidence: _aiConf!,
                          mappedType: _mappedTypeName,
                          isProcessing: _aiProcessing,
                        ),
                      ] else if (_aiProcessing) ...[
                        const SizedBox(height: 12),
                        const Card(
                          color: Color(0xFFFFF3E0),
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Row(children: [
                              SizedBox(width: 20, height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2)),
                              SizedBox(width: 12),
                              Text('AI Processing...'),
                            ]),
                          ),
                        ),
                      ] else if (_photoPath != null && !_tfl.isLoaded) ...[
                        const SizedBox(height: 12),
                        Card(
                          color: Colors.red.shade50,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(children: [
                                  Icon(Icons.warning, color: Colors.red, size: 20),
                                  SizedBox(width: 8),
                                  Text('AI โมเดลโหลดไม่สำเร็จ',
                                    style: TextStyle(fontSize: 13, color: Colors.red,
                                      fontWeight: FontWeight.bold)),
                                ]),
                                if (_tfl.loadError.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(_tfl.loadError,
                                    style: const TextStyle(fontSize: 11, color: Colors.red)),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigo, foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          child: _isSaving
                            ? const SizedBox(width: 24, height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('บันทึก', style: TextStyle(fontSize: 18)),
                        ),
                      ),
                    ],
                  ),
                ),
          ),
        ]),
      ),
    );
  }

  Widget _dropdownField({required String label, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF666666))),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF999999)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: child,
        ),
      ],
    );
  }
}
