import 'package:cloud_firestore/cloud_firestore.dart';

enum Status { due, late, missed, taken, skipped }

class DoseLog {
  DoseLog({
    required this.medicationId,
    required this.date,
    required this.time,
    required this.status,
    required this.loggedAt,
  });

  final String medicationId;
  final String date;
  final String time;
  final Status status;
  final DateTime loggedAt;

  String get id => makeId(medicationId, date, time);

  static String makeId(String medicationId, String date, String time) =>
      '${medicationId}_${date}_$time';

  factory DoseLog.fromMap(Map<String, dynamic> map) {
    return DoseLog(
      medicationId: map['medicationId'] ?? '',
      date: map['date'] ?? '',
      time: map['time'] ?? '',
      status: map['status'] == 'taken' ? Status.taken : Status.skipped,
      loggedAt: (map['loggedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'medicationId': medicationId,
      'date': date,
      'time': time,
      'status': status.name,
      'loggedAt': Timestamp.fromDate(loggedAt),
    };
  }
}
