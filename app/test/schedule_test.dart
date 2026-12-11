import 'package:app/models/dose_log.dart';
import 'package:app/models/medication.dart';
import 'package:app/utils/schedule.dart';
import 'package:flutter_test/flutter_test.dart';

Medication med(String id, List<String> times, {bool confirmed = true}) {
  return Medication(
    id: id,
    name: id,
    purpose: '',
    dose: '500 mg',
    amount: '',
    instructions: '',
    times: times,
    startDate: DateTime(2026, 12, 1),
    visitId: null,
    confirmed: confirmed,
    createdAt: DateTime(2026, 12, 1),
  );
}

void main() {
  final now = DateTime(2026, 12, 12, 13, 0);

  test('groups doses by time', () {
    final byTime = buildDaySchedule(
      day: now,
      meds: [
        med('a', ['08:00', '20:00']),
        med('b', ['08:00']),
      ],
      logs: [],
      now: now,
    );
    expect(byTime.keys.toList()..sort(), ['08:00', '20:00']);
    expect(byTime['08:00']!.length, 2);
  });

  test('past time today is late, later time is due', () {
    final byTime = buildDaySchedule(
      day: now,
      meds: [
        med('a', ['08:00', '20:00']),
      ],
      logs: [],
      now: now,
    );
    expect(byTime['08:00']!.single.status, Status.late);
    expect(byTime['20:00']!.single.status, Status.due);
  });

  test('a log marks the dose taken', () {
    final log = DoseLog(
      medicationId: 'a',
      date: '2026-12-12',
      time: '08:00',
      status: Status.taken,
      loggedAt: now,
    );
    final byTime = buildDaySchedule(
      day: now,
      meds: [
        med('a', ['08:00']),
      ],
      logs: [log],
      now: now,
    );
    expect(byTime['08:00']!.single.status, Status.taken);
  });

  test('a past day with no log is missed', () {
    final byTime = buildDaySchedule(
      day: DateTime(2026, 12, 11),
      meds: [
        med('a', ['20:00']),
      ],
      logs: [],
      now: now,
    );
    expect(byTime['20:00']!.single.status, Status.missed);
  });

  test('unconfirmed medicines are left out', () {
    final byTime = buildDaySchedule(
      day: now,
      meds: [
        med('a', ['08:00'], confirmed: false),
      ],
      logs: [],
      now: now,
    );
    expect(byTime, isEmpty);
  });

  test('the same dose always gets the same log id', () {
    expect(DoseLog.makeId('a', '2026-12-12', '08:00'), 'a_2026-12-12_08:00');
  });
}
