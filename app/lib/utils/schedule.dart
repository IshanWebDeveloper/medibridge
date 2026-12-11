import 'package:flutter/material.dart';

import '../models/dose_log.dart';
import '../models/medication.dart';
import 'formatters.dart';

class DoseSlot {
  DoseSlot({
    required this.med,
    required this.date,
    required this.time,
    required this.status,
    this.log,
  });

  final Medication med;
  final String date;
  final String time;
  final Status status;
  final DoseLog? log;
}

Map<String, List<DoseSlot>> buildDaySchedule({
  required DateTime day,
  required List<Medication> meds,
  required List<DoseLog> logs,
  required DateTime now,
}) {
  final dayOnly = DateUtils.dateOnly(day);
  final today = DateUtils.dateOnly(now);
  final key = dateKey(dayOnly);
  final nowHhMm = toHhMm(now.hour, now.minute);

  final logsById = {for (final log in logs) log.id: log};

  final byTime = <String, List<DoseSlot>>{};
  for (final med in meds) {
    if (!med.confirmed) continue;
    if (DateUtils.dateOnly(med.startDate).isAfter(dayOnly)) continue;

    for (final time in med.times) {
      final log = logsById[DoseLog.makeId(med.id, key, time)];

      Status status;
      if (log != null) {
        status = log.status;
      } else if (dayOnly.isBefore(today)) {
        status = Status.missed;
      } else if (dayOnly == today && time.compareTo(nowHhMm) < 0) {
        status = Status.late;
      } else {
        status = Status.due;
      }

      final slot = DoseSlot(
        med: med,
        date: key,
        time: time,
        status: status,
        log: log,
      );
      byTime.putIfAbsent(time, () => []).add(slot);
    }
  }
  return byTime;
}
