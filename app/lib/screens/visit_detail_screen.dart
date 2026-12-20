import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/appointment.dart';
import '../models/medication.dart';
import '../models/visit.dart';
import '../providers/appointment_provider.dart';
import '../providers/connectivity_provider.dart';
import '../providers/medication_provider.dart';
import '../providers/visit_provider.dart';
import '../utils/formatters.dart';
import '../widgets/app_bar_title.dart';
import '../widgets/medicine_card.dart';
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
        content: const Text('Medicines you added from it are kept.'),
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
    final translatingId = ref.watch(translateControllerProvider);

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
        final text = Theme.of(context).textTheme;
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: AppBarTitle(
              icon: Icons.description_outlined,
              text: visit.title,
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
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (visit.localPath != null) ...[
                _PhotoBox(
                  path: visit.localPath!,
                  onRetake: translatingId == visit.id
                      ? null
                      : (fromGallery) => _retakePhoto(
                          context,
                          ref,
                          visit,
                          fromGallery: fromGallery,
                        ),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  StatusBadge(status: visit.status),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      [
                        visit.doctorName,
                        formatDate(visit.visitDate),
                      ].where((s) => s.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              if (visit.notes.isNotEmpty) ...[
                const _Heading('Notes'),
                Text(visit.notes, style: text.bodyLarge),
              ],
              if (visit.status == 'manual' &&
                  visit.notes.isEmpty &&
                  visit.summary.isEmpty)
                EmptyView(
                  icon: Icons.notes,
                  message:
                      'No details yet. Add notes such as results or what '
                      'the doctor said.',
                  actionLabel: 'Add notes',
                  actionIcon: Icons.edit,
                  onAction: () => context.push('/visits/${visit.id}/edit'),
                ),
              const SizedBox(height: 16),
              if (visit.status == 'waiting') _WaitingSection(visit),
              if (visit.status == 'failed')
                _FailedSection(visit, onDelete: () => _delete(context, ref)),
              if (visit.status == 'ready' || visit.summary.isNotEmpty)
                _ReadySection(visit),
              const SizedBox(height: 24),
              Text(
                'This explains your document. It is not medical advice. '
                'Check with your doctor or pharmacist.',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        );
      },
    );
  }
}

Future<void> _retakePhoto(
  BuildContext context,
  WidgetRef ref,
  Visit visit, {
  bool fromGallery = false,
}) async {
  final hasPlan = visit.summary.isNotEmpty || visit.status == 'manual';
  if (hasPlan) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace the photo?'),
        content: const Text(
          'The current plan is removed and you can translate the new photo. '
          'Medicines you added from it are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
  }

  final messenger = ScaffoldMessenger.of(context);
  final replaced = await ref
      .read(visitActionsProvider.notifier)
      .retakePhoto(visit, fromGallery: fromGallery);
  if (replaced) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Photo replaced. Translate it when ready.')),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

class _PhotoBox extends StatelessWidget {
  const _PhotoBox({required this.path, required this.onRetake});

  final String path;
  final void Function(bool fromGallery)? onRetake;

  void _openFullScreen(BuildContext context, File file) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _PhotoViewer(file: file),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final file = File(path);
    final exists = file.existsSync();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: exists ? () => _openFullScreen(context, file) : null,
            child: SizedBox(
              height: 200,
              child: exists
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: path,
                          child: Image.file(file, fit: BoxFit.cover),
                        ),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.fullscreen,
                              color: Colors.white,
                              semanticLabel: 'View full screen',
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.description_outlined,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'The photo is on the phone that took it',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Tooltip(
              message: 'Hold to choose from gallery',
              child: TextButton.icon(
                onPressed: onRetake == null ? null : () => onRetake!(false),
                onLongPress: onRetake == null ? null : () => onRetake!(true),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Retake photo'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.file});

  final File file;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Photo'),
      ),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(
          child: Hero(tag: file.path, child: Image.file(file)),
        ),
      ),
    );
  }
}

class _TranslatingCard extends StatelessWidget {
  const _TranslatingCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Text(
                'Reading your prescription… This takes about 15 seconds.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WaitingSection extends ConsumerWidget {
  const _WaitingSection(this.visit);

  final Visit visit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translatingId = ref.watch(translateControllerProvider);
    if (translatingId == visit.id) return const _TranslatingCard();

    final online = ref.watch(onlineProvider).value ?? true;
    final hasPhoto =
        visit.localPath != null && File(visit.localPath!).existsSync();
    final canTranslate = online && hasPhoto && translatingId == null;

    String label = 'Translate';
    if (!hasPhoto) label = 'The photo is not on this phone';
    if (!online) label = 'Connect to translate';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: canTranslate
              ? () => ref
                    .read(translateControllerProvider.notifier)
                    .translate(visit)
              : null,
          icon: Icon(online ? Icons.translate : Icons.cloud_off),
          label: Text(label),
        ),
        const SizedBox(height: 8),
        Text(
          'Turns the photo into a plain-English plan with 3 questions for '
          'your next visit.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _FailedSection extends ConsumerWidget {
  const _FailedSection(this.visit, {required this.onDelete});

  final Visit visit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translatingId = ref.watch(translateControllerProvider);
    if (translatingId == visit.id) return const _TranslatingCard();

    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final online = ref.watch(onlineProvider).value ?? true;
    final hasPhoto =
        visit.localPath != null && File(visit.localPath!).existsSync();
    final canRetry = online && hasPhoto && translatingId == null;

    String retryHint =
        'Same photo. Best when the internet or the AI service had a problem.';
    if (!hasPhoto) retryHint = 'The photo is not on this phone.';
    if (!online) retryHint = 'Connect to the internet first.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: scheme.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  visit.error.isEmpty
                      ? "Couldn't translate this visit"
                      : visit.error,
                  style: text.titleMedium?.copyWith(
                    color: scheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your photo and visit are still saved on this phone.',
                  style: text.bodyMedium?.copyWith(
                    color: scheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
        ),
        const _Heading('How do you want to fix it?'),
        _FixOption(
          icon: Icons.refresh,
          title: 'Try again',
          subtitle: retryHint,
          onTap: canRetry
              ? () => ref
                    .read(translateControllerProvider.notifier)
                    .translate(visit)
              : null,
        ),
        _FixOption(
          icon: Icons.photo_camera_outlined,
          title: 'Retake photo',
          subtitle:
              'Take a new photo. Best when the photo was blurry or cut off.',
          onTap: translatingId == null
              ? () => _retakePhoto(context, ref, visit)
              : null,
        ),
        _FixOption(
          icon: Icons.edit,
          title: 'Fill in by hand',
          subtitle:
              'Type the details yourself. The visit becomes "Typed in" and '
              'keeps the photo.',
          onTap: () => context.push('/visits/${visit.id}/edit'),
        ),
        const SizedBox(height: 16),
        Center(
          child: OutlinedButton(
            onPressed: onDelete,
            style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
            child: const Text('Delete visit'),
          ),
        ),
      ],
    );
  }
}

class _FixOption extends StatelessWidget {
  const _FixOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      child: ListTile(
        enabled: onTap != null,
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _ReadySection extends ConsumerWidget {
  const _ReadySection(this.visit);

  final Visit visit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final meds = ref.watch(medicationsProvider).value ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (visit.summary.isNotEmpty) ...[
          const _Heading('Summary'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(visit.summary, style: text.bodyLarge),
            ),
          ),
        ],
        if (visit.medicines.isNotEmpty) ...[
          const _Heading('Medicines'),
          for (final medicine in visit.medicines)
            MedicineCard(
              medicine: medicine,
              footer: _AddToMedicines(
                visit: visit,
                medicine: medicine,
                added: meds
                    .where(
                      (m) => m.visitId == visit.id && m.name == medicine.name,
                    )
                    .firstOrNull,
              ),
            ),
        ],
        if (visit.watchFor.isNotEmpty) ...[
          const _Heading('Watch for'),
          Card(
            color: scheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in visit.watchFor)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $item',
                        style: text.bodyMedium?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (visit.questions.isNotEmpty) _QuestionsSection(visit),
      ],
    );
  }
}

class _AddToMedicines extends StatelessWidget {
  const _AddToMedicines({
    required this.visit,
    required this.medicine,
    required this.added,
  });

  final Visit visit;
  final PlanMedicine medicine;
  final Medication? added;

  @override
  Widget build(BuildContext context) {
    final med = added;
    if (med != null) {
      return Row(
        children: [
          Icon(
            Icons.check_circle,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          const Expanded(child: Text('In your medicines')),
          TextButton(
            onPressed: () => context.push('/medications/${med.id}/edit'),
            child: const Text('Edit'),
          ),
        ],
      );
    }

    final draft = Medication(
      id: '',
      name: medicine.name,
      purpose: medicine.purpose,
      dose: medicine.dose,
      amount: '',
      instructions: medicine.howToTake,
      times: [],
      startDate: DateUtils.dateOnly(DateTime.now()),
      visitId: visit.id,
      confirmed: true,
      createdAt: DateTime.now(),
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: FilledButton.icon(
        onPressed: () => context.push('/medications/new', extra: draft),
        icon: const Icon(Icons.add),
        label: const Text('Add to my medicines'),
      ),
    );
  }
}

class _QuestionsSection extends ConsumerWidget {
  const _QuestionsSection(this.visit);

  final Visit visit;

  void _add(BuildContext context, WidgetRef ref, String q, Appointment? next) {
    final messenger = ScaffoldMessenger.of(context);
    if (next == null) {
      messenger.showSnackBar(
        SnackBar(
          content: const Text('Add an appointment first'),
          action: SnackBarAction(
            label: 'New',
            onPressed: () => context.push('/appointments/new', extra: visit),
          ),
        ),
      );
      return;
    }
    ref.read(appointmentActionsProvider.notifier).addQuestion(next, q);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Added to ${next.doctorName} · ${formatDate(next.dateTime)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appointments = ref.watch(appointmentsProvider).value ?? [];
    final now = DateTime.now();
    final next = appointments.where((a) => a.dateTime.isAfter(now)).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading('Questions for your next visit'),
        for (final question in visit.questions)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.help_outline),
                const SizedBox(width: 12),
                Expanded(child: Text(question)),
                const SizedBox(width: 8),
                _addButton(context, ref, question, next),
              ],
            ),
          ),
      ],
    );
  }

  Widget _addButton(
    BuildContext context,
    WidgetRef ref,
    String question,
    Appointment? next,
  ) {
    final added = next != null && next.questions.any((q) => q.text == question);
    return OutlinedButton(
      onPressed: added ? null : () => _add(context, ref, question, next),
      child: Text(added ? 'Added' : 'Add'),
    );
  }
}
