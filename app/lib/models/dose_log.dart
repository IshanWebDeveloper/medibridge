enum Status { taken, skipped, missed, late }

class DoseLog {
  final String id;
  final String medicationId;
  final DateTime date;
  final String time;
  final Status status;
  final DateTime loggedAt;

  DoseLog({
    required this.id,
    required this.medicationId,
    required this.date,
    required this.time,
    required this.status,
    required this.loggedAt,
  });

  factory DoseLog.fromMap(Map<String, dynamic> map, String id) {
    return DoseLog(
      id: id,
      medicationId: map['medicationId'] ?? '',
      date: (map['date'] as DateTime?)?.toLocal() ?? DateTime.now(),
      time: map['time'] ?? '',
      status: Status.values.firstWhere(
        (e) => e.toString() == 'Status.${map['status']}',
        orElse: () => Status.skipped,
      ),
      loggedAt: (map['loggedAt'] as DateTime?)?.toLocal() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'medicationId': medicationId,
      'date': date,
      'time': time,
      'status': status,
    };
  }
}
