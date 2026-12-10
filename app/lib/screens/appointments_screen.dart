import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/appointment.dart';
import '../providers/appointment_provider.dart';
import '../providers/visit_provider.dart';
import '../utils/formatters.dart';
import '../widgets/add_menu.dart';
import '../widgets/app_drawer.dart';
import '../widgets/state_views.dart';
import '../widgets/tab_app_bar.dart';

class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

  /// "Follow-up from a visit": pick a visit, then open the form with its
  /// doctor and suggested questions filled in.
  void _pickVisit(BuildContext context, WidgetRef ref) {
    final visits = ref.read(visitsProvider).value ?? [];
    if (visits.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('No visits yet')));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final visit in visits)
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(visit.title),
                subtitle: Text(
                  [
                    visit.doctorName,
                    formatDate(visit.visitDate),
                  ].where((s) => s.isNotEmpty).join(' · '),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.push('/appointments/new', extra: visit);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appointments = ref.watch(appointmentsProvider);

    return Scaffold(
      appBar: const TabAppBar(
        icon: Icons.event_outlined,
        title: 'Appointments',
      ),
      drawer: const AppDrawer(),
      floatingActionButton: AddMenuButton(
        options: [
          AddMenuOption(
            icon: Icons.event_outlined,
            label: 'New appointment',
            onTap: () => context.push('/appointments/new'),
          ),
          AddMenuOption(
            icon: Icons.description_outlined,
            label: 'Follow-up from a visit',
            onTap: () => _pickVisit(context, ref),
          ),
        ],
      ),
      body: appointments.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: "Couldn't load your appointments",
          onRetry: () => ref.invalidate(appointmentsProvider),
        ),
        data: (all) {
          if (all.isEmpty) {
            return EmptyView(
              icon: Icons.event_outlined,
              message: 'No appointments yet',
              actionLabel: 'New appointment',
              onAction: () => context.push('/appointments/new'),
            );
          }
          final now = DateTime.now();
          final upcoming = all.where((a) => !a.dateTime.isBefore(now)).toList();
          final past = all
              .where((a) => a.dateTime.isBefore(now))
              .toList()
              .reversed
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            children: [
              if (upcoming.isNotEmpty) const _Heading('Upcoming'),
              for (final a in upcoming) _AppointmentCard(a),
              if (past.isNotEmpty) const _Heading('Past'),
              for (final a in past) _AppointmentCard(a),
            ],
          );
        },
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard(this.appointment);

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final lines = [
      formatDateTime(appointment.dateTime),
      if (appointment.place.isNotEmpty) appointment.place,
      if (appointment.questions.isNotEmpty)
        '${appointment.askedCount} of ${appointment.questions.length} questions asked',
    ];
    return Card(
      child: ListTile(
        leading: const Icon(Icons.event),
        title: Text(appointment.doctorName),
        subtitle: Text(lines.join('\n')),
        isThreeLine: lines.length > 1,
        onTap: () => context.push('/appointments/${appointment.id}/edit'),
      ),
    );
  }
}
