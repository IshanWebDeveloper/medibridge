import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dose_log.dart';
import '../utils/formatters.dart';
import '../utils/schedule.dart';
import 'auth_provider.dart';
import 'medication_provider.dart';

final todayLogsProvider = StreamProvider<List<DoseLog>>((ref) {
  final today = dateKey(DateTime.now());
  return ref.watch(firestoreServiceProvider).watchDoseLogs(today);
});

final todayScheduleProvider = Provider<AsyncValue<Map<String, List<DoseSlot>>>>(
  (ref) {
    final logs = ref.watch(todayLogsProvider).value ?? [];
    return ref.watch(medicationsProvider).whenData((meds) {
      final now = DateTime.now();
      return buildDaySchedule(day: now, meds: meds, logs: logs, now: now);
    });
  },
);

class DoseActions extends Notifier<void> {
  @override
  void build() {}

  void log(DoseSlot slot, Status status) {
    final log = DoseLog(
      medicationId: slot.med.id,
      date: slot.date,
      time: slot.time,
      status: status,
      loggedAt: DateTime.now(),
    );
    ref.read(firestoreServiceProvider).saveDoseLog(log);
  }
}

final doseActionsProvider = NotifierProvider<DoseActions, void>(
  DoseActions.new,
);
