import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';
import '../widgets/system_status_card.dart';
import '../widgets/connectivity_banner.dart';
import 'report_incident_screen.dart';
import 'edit_polling_station_screen.dart';
import 'incident_list_screen.dart';
import 'search_filter_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DatabaseHelper();
  int _total = 0;
  var _topStations = <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    var cnt = await _db.countAllReports();
    var top = await _db.getTop3Stations();
    if (!mounted) return;
    setState(() { _total = cnt; _topStations = top; });
  }

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Election Watch'),
        centerTitle: true,
        backgroundColor: Colors.indigo, foregroundColor: Colors.white,
      ),
      body: Column(children: [
        const ConnectivityBanner(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SystemStatusCard(),
                const SizedBox(height: 16),
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(children: [
                      const Icon(Icons.assessment, size: 48, color: Colors.indigo),
                      const SizedBox(height: 8),
                      Text('จำนวนเหตุการณ์ทั้งหมด',
                        style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                      const SizedBox(height: 4),
                      Text('$_total',
                        style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.indigo)),
                    ]),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(children: [
                          Icon(Icons.location_on, color: Colors.red),
                          SizedBox(width: 8),
                          Expanded(child: Text('Top 3 หน่วยที่ถูกร้องเรียนมากที่สุด',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold))),
                        ]),
                        const SizedBox(height: 12),
                        if (_topStations.isEmpty)
                          const Text('ยังไม่มีข้อมูล', style: TextStyle(color: Colors.grey)),
                        for (int i = 0; i < _topStations.length; i++)
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.indigo,
                              child: Text('${i + 1}', style: const TextStyle(color: Colors.white)),
                            ),
                            title: Text(_topStations[i]['station_name'] as String),
                            trailing: Text('${_topStations[i]['cnt']} ครั้ง',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 16)),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _navBtn(Icons.add_circle_outline, 'แจ้งเหตุ (Report Incident)',
                  Colors.green, () async {
                    var res = await Navigator.push(ctx, MaterialPageRoute(builder: (_) => const ReportIncidentScreen()));
                    _refresh();
                    if (res == true && mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('บันทึกสำเร็จ')));
                    }
                  }),
                const SizedBox(height: 12),
                _navBtn(Icons.edit_location_alt, 'แก้ไขหน่วยเลือกตั้ง (Edit Polling Station)',
                  Colors.orange, () {
                    Navigator.push(ctx, MaterialPageRoute(builder: (_) => const EditPollingStationScreen()));
                  }),
                const SizedBox(height: 12),
                _navBtn(Icons.list_alt, 'รายการเหตุการณ์ (Incident List)',
                  Colors.blue, () async {
                    await Navigator.push(ctx, MaterialPageRoute(builder: (_) => const IncidentListScreen()));
                    _refresh();
                  }),
                const SizedBox(height: 12),
                _navBtn(Icons.search, 'ค้นหาและกรอง (Search & Filter)',
                  Colors.purple, () {
                    Navigator.push(ctx, MaterialPageRoute(builder: (_) => const SearchFilterScreen()));
                  }),

              ],
            ),
          ),
        ),
      ]),
    );
  }

  Widget _navBtn(IconData ic, String txt, Color bg, VoidCallback tap) {
    return SizedBox(
      height: 56,
      child: ElevatedButton.icon(
        onPressed: tap,
        icon: Icon(ic, color: Colors.white),
        label: Text(txt, style: const TextStyle(fontSize: 15, color: Colors.white)),
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 2,
        ),
      ),
    );
  }
}
