class ViolationType {
  int typeId;
  String typeName;
  String severity;

  ViolationType({required this.typeId, required this.typeName, required this.severity});

  Map<String, dynamic> toMap() => {
    'type_id': typeId, 'type_name': typeName, 'severity': severity,
  };

  factory ViolationType.fromMap(Map<String, dynamic> m) => ViolationType(
    typeId: m['type_id'] as int,
    typeName: m['type_name'] as String,
    severity: m['severity'] as String,
  );
}
