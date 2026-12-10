import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/medication.dart';
import '../providers/medication_provider.dart';
import '../utils/formatters.dart';
import '../widgets/add_menu.dart';
import '../widgets/app_drawer.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';
import '../widgets/tab_app_bar.dart';

class MedicationsScreen extends ConsumerWidget {
  const MedicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final medications = ref.watch(medicationsProvider);

    return Scaffold(
      appBar: const TabAppBar(
        icon: Icons.medication_outlined,
        title: 'Medicines',
      ),
      drawer: const AppDrawer(),
      floatingActionButton: AddMenuButton(
        options: [
          AddMenuOption(
            icon: Icons.photo_camera_outlined,
            label: 'Scan prescription',
            onTap: () => context.go('/capture'),
          ),
          AddMenuOption(
            icon: Icons.edit_outlined,
            label: 'Add medicine manually',
            onTap: () => context.push('/medications/new'),
          ),
        ],
      ),
      // One call covers all three states plus the data.
      body: medications.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: "Couldn't load your medicines",
          onRetry: () => ref.invalidate(medicationsProvider),
        ),
        data: (meds) {
          if (meds.isEmpty) {
            return EmptyView(
              icon: Icons.medication_outlined,
              message: 'No medicines yet',
              actionLabel: 'Scan a prescription',
              actionIcon: Icons.photo_camera,
              onAction: () => context.go('/capture'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            itemCount: meds.length,
            itemBuilder: (context, index) => _MedicationCard(meds[index]),
          );
        },
      ),
    );
  }
}

class _MedicationCard extends StatelessWidget {
  const _MedicationCard(this.med);

  final Medication med;

  @override
  Widget build(BuildContext context) {
    final details = [
      med.dose,
      med.amount,
    ].where((s) => s.isNotEmpty).join(' · ');
    final times = med.times.map(formatTime).join(', ');

    return Card(
      child: ListTile(
        leading: const Icon(Icons.medication),
        title: Text(med.name),
        subtitle: Text([details, times].where((s) => s.isNotEmpty).join('\n')),
        isThreeLine: details.isNotEmpty && times.isNotEmpty,
        trailing: med.confirmed ? null : const StatusBadge(status: 'draft'),
        onTap: () => context.push('/medications/${med.id}/edit'),
      ),
    );
  }
}
