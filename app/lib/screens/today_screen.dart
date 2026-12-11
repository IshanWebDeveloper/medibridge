import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/dose_log.dart';
import '../providers/appointment_provider.dart';
import '../providers/medication_provider.dart';
import '../providers/today_provider.dart';
import '../providers/visit_provider.dart';
import '../utils/formatters.dart';
import '../widgets/app_drawer.dart';
import '../widgets/dose_card.dart';
import '../widgets/state_views.dart';
import '../widgets/tab_app_bar.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(todayScheduleProvider);

    return Scaffold(
      appBar: const TabAppBar(icon: Icons.today, title: 'Today'),
      drawer: const AppDrawer(),
      body: schedule.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: "Couldn't load your doses",
          onRetry: () => ref.invalidate(medicationsProvider),
        ),
        data: (byTime) {
          final times = byTime.keys.toList()..sort();
          final actions = ref.read(doseActionsProvider.notifier);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                formatDate(DateTime.now()),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const _NextAppointmentCard(),
              const _ToTranslateCard(),
              if (times.isEmpty)
                EmptyView(
                  icon: Icons.medication_outlined,
                  message: 'Nothing to take today',
                  actionLabel: 'Scan a prescription',
                  actionIcon: Icons.photo_camera,
                  onAction: () => context.go('/capture'),
                ),
              for (final time in times) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 8),
                  child: Text(
                    formatTime(time),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final slot in byTime[time]!)
                  DoseCard(
                    slot: slot,
                    onTaken: () => actions.log(slot, Status.taken),
                    onSkipped: () => actions.log(slot, Status.skipped),
                  ),
              ],
            ],
          );
        },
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

    return Card(
      color: scheme.secondaryContainer,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/appointments/${next.id}/edit'),
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                      style: text.titleMedium?.copyWith(color: color),
                    ),
                    Text(
                      [
                        formatDateTime(next.dateTime),
                        next.place,
                      ].where((s) => s.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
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

class _ToTranslateCard extends ConsumerWidget {
  const _ToTranslateCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(visitsProvider).value ?? [];
    final count = visits.where((v) => v.status == 'waiting').length;
    if (count == 0) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.tertiaryContainer,
      child: ListTile(
        leading: Icon(Icons.schedule, color: scheme.onTertiaryContainer),
        title: Text(
          count == 1 ? '1 visit to translate' : '$count visits to translate',
          style: TextStyle(color: scheme.onTertiaryContainer),
        ),
        trailing: Icon(Icons.chevron_right, color: scheme.onTertiaryContainer),
        onTap: () => context.go('/visits'),
      ),
    );
  }
}
