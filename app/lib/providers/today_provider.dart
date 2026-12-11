import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dose_log.dart';
import '../utils/formatters.dart';
import '../utils/schedule.dart';
import 'auth_provider.dart';
import 'medication_provider.dart';

class SelectedDate extends Notifier<DateTime> {
  @override
  DateTime build() => DateUtils.dateOnly(DateTime.now());

  void select(DateTime day) => state = DateUtils.dateOnly(day);

  void today() => state = DateUtils.dateOnly(DateTime.now());
}

final selectedDateProvider = NotifierProvider<SelectedDate, DateTime>(
  SelectedDate.new,
);

final dayLogsProvider = StreamProvider<List<DoseLog>>((ref) {
  final day = ref.watch(selectedDateProvider);
  return ref.watch(firestoreServiceProvider).watchDoseLogs(dateKey(day));
});

final dayScheduleProvider = Provider<AsyncValue<Map<String, List<DoseSlot>>>>((
  ref,
) {
  final day = ref.watch(selectedDateProvider);
  final logs = ref.watch(dayLogsProvider);
  final meds = ref.watch(medicationsProvider);

  if (logs.hasError) return AsyncError(logs.error!, logs.stackTrace!);
  if (logs.isLoading || !meds.hasValue) {
    return meds.hasError
        ? AsyncError(meds.error!, meds.stackTrace!)
        : const AsyncLoading();
  }

  return AsyncData(
    buildDaySchedule(
      day: day,
      meds: meds.value!,
      logs: logs.value!,
      now: DateTime.now(),
    ),
  );
});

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
