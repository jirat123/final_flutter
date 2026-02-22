class IncidentReport {
  int? reportId;
  int stationId;
  int typeId;
  String reporterName;
  String description;
  String evidencePhoto;
  String timestamp;
  String aiResult;
  double aiConfidence;
  String? stationName;
  String? typeName;
  String? severity;
  bool isSynced;

  IncidentReport({
    this.reportId, required this.stationId, required this.typeId,
    required this.reporterName, required this.description,
    required this.evidencePhoto, required this.timestamp,
    required this.aiResult, required this.aiConfidence,
    this.stationName, this.typeName, this.severity,
    this.isSynced = false,
  });

  Map<String, dynamic> toMap() {
    var m = <String, dynamic>{
      'station_id': stationId, 'type_id': typeId,
      'reporter_name': reporterName, 'description': description,
      'evidence_photo': evidencePhoto, 'timestamp': timestamp,
      'ai_result': aiResult, 'ai_confidence': aiConfidence,
      'is_synced': isSynced ? 1 : 0,
    };
    if (reportId != null) m['report_id'] = reportId;
    return m;
  }

  factory IncidentReport.fromMap(Map<String, dynamic> m) => IncidentReport(
    reportId: m['report_id'] as int?,
    stationId: m['station_id'] as int,
    typeId: m['type_id'] as int,
    reporterName: m['reporter_name'] as String,
    description: m['description'] as String,
    evidencePhoto: m['evidence_photo'] as String? ?? '',
    timestamp: m['timestamp'] as String,
    aiResult: m['ai_result'] as String? ?? '',
    aiConfidence: (m['ai_confidence'] as num?)?.toDouble() ?? 0.0,
    stationName: m['station_name'] as String?,
    typeName: m['type_name'] as String?,
    severity: m['severity'] as String?,
    isSynced: (m['is_synced'] as int? ?? 0) == 1,
  );

  Map<String, dynamic> toFirestoreMap() {
    var ph = evidencePhoto;
    if (ph.isNotEmpty && !ph.startsWith('http')) ph = 'OFFLINE_ONLY';
    return {
      'report_id': reportId, 'station_id': stationId, 'type_id': typeId,
      'reporter_name': reporterName, 'description': description,
      'evidence_photo': ph, 'timestamp': timestamp,
      'ai_result': aiResult, 'ai_confidence': aiConfidence,
    };
  }
}
