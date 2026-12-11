import 'package:app/models/dose_log.dart';
import 'package:flutter/material.dart';

import '../utils/formatters.dart';
import '../utils/schedule.dart';

/// One dose on Today: the medicine, then either its status chip or the
/// Skip / Taken buttons. Late and missed doses use the error colours and
/// also say "Late" or "Missed", so colour is never the only signal.
class DoseCard extends StatelessWidget {
  const DoseCard({
    super.key,
    required this.slot,
    required this.onTaken,
    required this.onSkipped,
    this.readOnly = false,
  });

  final DoseSlot slot;
  final VoidCallback onTaken;
  final VoidCallback onSkipped;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final med = slot.med;
    final warning = slot.status == Status.late || slot.status == Status.missed;
    final textColor = warning ? scheme.onErrorContainer : null;
    final details = [
      med.dose,
      med.amount,
      med.instructions,
    ].where((s) => s.isNotEmpty).join(' · ');

    return Card(
      color: warning ? scheme.errorContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: warning
                  ? scheme.surface
                  : scheme.primaryContainer,
              child: Icon(
                Icons.medication,
                color: warning ? scheme.error : scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    med.name,
                    style: text.titleMedium?.copyWith(color: textColor),
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details,
                      style: text.bodySmall?.copyWith(color: textColor),
                    ),
                  if (warning)
                    Text(
                      _warningText(),
                      style: text.bodySmall?.copyWith(
                        color: scheme.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _trailing(context),
          ],
        ),
      ),
    );
  }

  String _warningText() {
    if (slot.status == Status.missed) return 'Missed';
    final parts = slot.time.split(':');
    final now = DateTime.now();
    final due = DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
    final late = now.difference(due);
    if (late.inMinutes < 60) return 'Late · ${late.inMinutes} min overdue';
    return 'Late · ${late.inHours} h overdue';
  }

  Widget _trailing(BuildContext context) {
    final log = slot.log;
    if (slot.status == Status.taken) {
      final at = formatTime(toHhMm(log.loggedAt.hour, log.loggedAt.minute));
      return _StatusChip('Taken $at');
    }
    if (slot.status == Status.skipped) return const _StatusChip('Skipped');
    if (readOnly) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          tooltip: 'Skip',
          onPressed: onSkipped,
          icon: const Icon(Icons.close),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: 'Taken',
          onPressed: onTaken,
          icon: const Icon(Icons.check),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: scheme.onSecondaryContainer),
      ),
    );
  }
}
