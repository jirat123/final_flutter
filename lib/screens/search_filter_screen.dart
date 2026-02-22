import 'dart:io';
import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';
import '../models/incident_report.dart';
import '../widgets/connectivity_banner.dart';

class SearchFilterScreen extends StatefulWidget {
  const SearchFilterScreen({super.key});
  @override
  State<SearchFilterScreen> createState() => _SearchFilterScreenState();
}

class _SearchFilterScreenState extends State<SearchFilterScreen> {
  final _db = DatabaseHelper();
  final _searchCtrl = TextEditingController();
  String? _selSeverity;
  var _results = <IncidentReport>[];
  bool _searched = false;

  final _severityList = ['High', 'Medium', 'Low'];

  Future<void> _doSearch() async {
    var keyword = _searchCtrl.text.trim();
    var list = await _db.searchReports(
      keyword: keyword.isNotEmpty ? keyword : null,
      severity: _selSeverity,
    );
    if (!mounted) return;
    setState(() { _results = list; _searched = true; });
  }

  void _clearFilter() {
    _searchCtrl.clear();
    setState(() { _selSeverity = null; _results = []; _searched = false; });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search & Filter'),
        backgroundColor: Colors.indigo, foregroundColor: Colors.white),
      body: Column(children: [
        const ConnectivityBanner(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                labelText: 'ค้นหา (ชื่อผู้แจ้ง / รายละเอียด)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search)),
            ),
            const SizedBox(height: 12),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'ระดับความรุนแรง', border: OutlineInputBorder()),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selSeverity,
                  isExpanded: true, isDense: true,
                  hint: const Text('ทั้งหมด'),
                  items: _severityList.map((s) =>
                    DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setState(() => _selSeverity = v),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: ElevatedButton.icon(
                onPressed: _doSearch,
                icon: const Icon(Icons.search),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo, foregroundColor: Colors.white),
                label: const Text('ค้นหา'))),
              const SizedBox(width: 12),
              Expanded(child: OutlinedButton.icon(
                onPressed: _clearFilter,
                icon: const Icon(Icons.clear),
                label: const Text('ล้าง'))),
            ]),
          ]),
        ),
        const Divider(height: 1),
        Expanded(
          child: !_searched
            ? const Center(child: Text('กรุณากรอกเงื่อนไขแล้วกดค้นหา',
                style: TextStyle(color: Colors.grey)))
            : _results.isEmpty
              ? const Center(child: Text('ไม่พบข้อมูล (No records found)',
                  style: TextStyle(fontSize: 16)))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _results.length,
                  itemBuilder: (_, i) {
                    var rp = _results[i];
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
                                  width: 60, height: 60, fit: BoxFit.cover))
                            else
                              Container(width: 60, height: 60,
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(8)),
                                child: const Icon(Icons.image_not_supported, size: 28, color: Colors.grey)),
                            const SizedBox(width: 12),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('#${rp.reportId}  ${rp.stationName ?? ''}',
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text('ประเภท: ${rp.typeName ?? ''}'),
                                Text('ผู้แจ้ง: ${rp.reporterName}'),
                                Text('ความรุนแรง: ${rp.severity ?? '-'}',
                                  style: TextStyle(color: rp.severity == 'High' ? Colors.red : Colors.orange)),
                                Text(rp.timestamp, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                              ],
                            )),
                          ],
                        ),
                      ),
                    );
                  }),
        ),
      ]),
    );
  }
}
