import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/dose_log.dart';
import '../providers/appointment_provider.dart';
import '../providers/medication_provider.dart';
import '../providers/today_provider.dart';
import '../utils/formatters.dart';
import '../utils/schedule.dart';
import '../widgets/app_drawer.dart';
import '../widgets/dose_card.dart';
import '../widgets/dose_skeleton.dart';
import '../widgets/state_views.dart';
import '../widgets/tab_app_bar.dart';
import '../widgets/week_strip.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  Future<void> _fixDose(
    BuildContext context,
    DoseActions actions,
    DoseSlot slot,
  ) async {
    final status = await showModalBottomSheet<Status>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                '${slot.med.name} · ${formatTime(slot.time)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.check),
              title: const Text('Taken'),
              onTap: () => Navigator.pop(context, Status.taken),
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Skipped'),
              onTap: () => Navigator.pop(context, Status.skipped),
            ),
          ],
        ),
      ),
    );
    if (status != null) actions.log(slot, status);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(dayScheduleProvider);
    final day = ref.watch(selectedDateProvider);
    final dateNotifier = ref.read(selectedDateProvider.notifier);
    final actions = ref.read(doseActionsProvider.notifier);
    final today = DateUtils.dateOnly(DateTime.now());
    final isToday = DateUtils.isSameDay(day, today);
    final isPast = day.isBefore(today);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: const TabAppBar(icon: Icons.today, title: 'Today'),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          WeekStrip(
            selected: day,
            onSelected: dateNotifier.select,
            onToday: dateNotifier.today,
          ),
          const SizedBox(height: 10),
          if (isToday) const _NextAppointmentCard(),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: schedule.when(
              loading: () => const DoseSkeleton(key: ValueKey('loading')),
              error: (error, _) => ErrorView(
                message: "Couldn't load your doses",
                onRetry: () {
                  ref.invalidate(medicationsProvider);
                  ref.invalidate(dayLogsProvider);
                },
              ),
              data: (byTime) {
                final times = byTime.keys.toList()..sort();
                final slots = [for (final time in times) ...byTime[time]!];
                final taken = slots
                    .where((s) => s.status == Status.taken)
                    .length;

                return Column(
                  key: ValueKey(day),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isPast && slots.isNotEmpty)
                      Text(
                        '${DateFormat('EEE d MMM').format(day)} · '
                        '$taken of ${slots.length} doses taken',
                        style: text.bodyMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    if (times.isEmpty)
                      EmptyView(
                        icon: Icons.medication_outlined,
                        message: isToday
                            ? 'Nothing to take today'
                            : 'Nothing to take on this day',
                        actionLabel: 'Scan a prescription',
                        actionIcon: Icons.photo_camera,
                        onAction: () => context.go('/capture'),
                      ),
                    for (final time in times) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 10),
                        child: Text(
                          formatTime(time),
                          style: text.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      for (final slot in byTime[time]!)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: DoseCard(
                            slot: slot,
                            onTaken: isToday
                                ? () => actions.log(slot, Status.taken)
                                : null,
                            onSkipped: isToday
                                ? () => actions.log(slot, Status.skipped)
                                : null,
                            onTap: isPast
                                ? () => _fixDose(context, actions, slot)
                                : null,
                          ),
                        ),
                    ],
                    if (!isToday && times.isNotEmpty)
                      Text(
                        'Tap a dose to fix a mistake. Future days are view-only.',
                        style: text.bodySmall,
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NextAppointmentCard extends ConsumerWidget {
  const _NextAppointmentCard();

  String _howSoon(DateTime when) {
    final today = DateUtils.dateOnly(DateTime.now());
    final days = DateUtils.dateOnly(when).difference(today).inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Tomorrow';
    return 'in $days days';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appointments = ref.watch(appointmentsProvider).value ?? [];
    final now = DateTime.now();
    final next = appointments.where((a) => a.dateTime.isAfter(now)).firstOrNull;
    if (next == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final color = scheme.onSecondaryContainer;
    final details = [
      DateFormat('d MMM').format(next.dateTime),
      DateFormat.jm().format(next.dateTime),
      next.place,
    ].where((s) => s.isNotEmpty).join(' · ');

    return Material(
      color: scheme.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/appointments/${next.id}/edit'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.event, color: color),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Next: ${next.doctorName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      details,
                      style: text.bodySmall?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Text(
                _howSoon(next.dateTime),
                style: text.labelLarge?.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
