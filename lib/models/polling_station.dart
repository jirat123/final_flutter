class PollingStation {
  int stationId;
  String stationName;
  String zone;
  String province;

  PollingStation({required this.stationId, required this.stationName,
      required this.zone, required this.province});

  Map<String, dynamic> toMap() => {
    'station_id': stationId, 'station_name': stationName,
    'zone': zone, 'province': province,
  };

  factory PollingStation.fromMap(Map<String, dynamic> m) => PollingStation(
    stationId: m['station_id'] as int,
    stationName: m['station_name'] as String,
    zone: m['zone'] as String,
    province: m['province'] as String,
  );
}
