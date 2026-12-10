import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/visit.dart';
import '../providers/visit_provider.dart';
import '../utils/formatters.dart';
import '../widgets/app_bar_title.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class VisitDetailScreen extends ConsumerWidget {
  const VisitDetailScreen({super.key, required this.id});

  final String id;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this visit?'),
        content: const Text('Medicines you confirmed from it are kept.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    ref.read(visitActionsProvider.notifier).delete(id);
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(visitsProvider);

    return visits.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          message: "Couldn't load this visit",
          onRetry: () => ref.invalidate(visitsProvider),
        ),
      ),
      data: (list) {
        final visit = list.where((v) => v.id == id).firstOrNull;
        if (visit == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('This visit no longer exists.')),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: const AppBarTitle(
              icon: Icons.description_outlined,
              text: 'Visit',
            ),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push('/visits/$id/edit'),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, ref),
              ),
            ],
          ),
          body: _VisitBody(visit),
        );
      },
    );
  }
}

class _VisitBody extends StatelessWidget {
  const _VisitBody(this.visit);

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: Text(visit.title, style: text.headlineSmall)),
            StatusBadge(status: visit.status),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          [
            visit.doctorName,
            formatDate(visit.visitDate),
          ].where((s) => s.isNotEmpty).join(' · '),
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        if (visit.notes.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Notes', style: text.titleMedium),
          const SizedBox(height: 8),
          Text(visit.notes, style: text.bodyLarge),
        ],
        if (visit.summary.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Summary', style: text.titleMedium),
          const SizedBox(height: 8),
          Text(visit.summary, style: text.bodyLarge),
        ],
      ],
    );
  }
}
