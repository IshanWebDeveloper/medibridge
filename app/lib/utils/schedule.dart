import 'package:app/models/dose_log.dart';
import 'package:app/models/medication.dart';

class DoseSlot {
  Medication med;
  String time;
  DateTime loggedAt;
  Status status;
  DoseLog log;

  DoseSlot({
    required this.med,
    required this.time,
    required this.status,
    required this.log,
    DateTime? loggedAt,
  }) : loggedAt = loggedAt ?? DateTime.now();
}
