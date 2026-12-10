import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/visit.dart';
import '../providers/visit_provider.dart';
import '../utils/formatters.dart';
import '../widgets/add_menu.dart';
import '../widgets/app_drawer.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';
import '../widgets/tab_app_bar.dart';

class VisitsScreen extends ConsumerWidget {
  const VisitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(filteredVisitsProvider);
    final searching = ref.watch(visitSearchProvider).isNotEmpty;

    return Scaffold(
      appBar: const TabAppBar(
        icon: Icons.description_outlined,
        title: 'Visits',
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
            icon: Icons.biotech_outlined,
            label: 'Scan lab report',
            onTap: () => context.go('/capture?kind=lab'),
          ),
          AddMenuOption(
            icon: Icons.edit_outlined,
            label: 'Add visit manually',
            onTap: () => context.push('/visits/new'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SearchBar(
              hintText: 'Search by doctor or title',
              leading: const Icon(Icons.search),
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (text) =>
                  ref.read(visitSearchProvider.notifier).set(text),
            ),
          ),
          Expanded(
            child: visits.when(
              loading: () => const LoadingView(),
              error: (error, _) => ErrorView(
                message: "Couldn't load your visits",
                onRetry: () => ref.invalidate(visitsProvider),
              ),
              data: (list) {
                if (list.isEmpty && searching) {
                  return const EmptyView(
                    icon: Icons.search_off,
                    message: 'No visits match your search',
                  );
                }
                if (list.isEmpty) {
                  return EmptyView(
                    icon: Icons.description_outlined,
                    message: 'No visits yet',
                    actionLabel: 'Scan a prescription',
                    actionIcon: Icons.photo_camera,
                    onAction: () => context.go('/capture'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  itemCount: list.length,
                  itemBuilder: (context, index) => _VisitCard(list[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard(this.visit);

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          visit.kind == 'lab' ? Icons.biotech_outlined : Icons.description,
        ),
        title: Text(visit.title),
        subtitle: Text(
          [
            visit.doctorName,
            formatDate(visit.visitDate),
          ].where((s) => s.isNotEmpty).join(' · '),
        ),
        trailing: StatusBadge(status: visit.status),
        onTap: () => context.push('/visits/${visit.id}'),
      ),
    );
  }
}
