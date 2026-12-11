import 'package:flutter/material.dart';

import '../models/dose_log.dart';
import '../utils/formatters.dart';
import '../utils/schedule.dart';

class DoseCard extends StatelessWidget {
  const DoseCard({
    super.key,
    required this.slot,
    this.onTaken,
    this.onSkipped,
    this.onTap,
  });

  final DoseSlot slot;
  final VoidCallback? onTaken;
  final VoidCallback? onSkipped;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final med = slot.med;
    final late = slot.status == Status.late;
    final details = [
      med.dose,
      med.amount,
      med.instructions,
    ].where((s) => s.isNotEmpty).join(' · ');

    return Material(
      color: late ? scheme.errorContainer : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: late
                    ? scheme.surfaceContainerLowest
                    : scheme.primaryContainer,
                child: Icon(
                  Icons.medication,
                  color: late ? scheme.error : scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      med.name,
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: late ? scheme.onErrorContainer : null,
                      ),
                    ),
                    if (details.isNotEmpty)
                      Text(
                        details,
                        style: text.bodySmall?.copyWith(
                          color: late
                              ? scheme.onErrorContainer
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    if (late)
                      Text(
                        _overdue(),
                        style: text.bodySmall?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _trailing(context),
            ],
          ),
        ),
      ),
    );
  }

  String _overdue() {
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
    final scheme = Theme.of(context).colorScheme;
    final log = slot.log;

    if (slot.status == Status.taken && log != null) {
      final at = formatTime(toHhMm(log.loggedAt.hour, log.loggedAt.minute));
      return _Chip(
        'Taken $at',
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      );
    }
    if (slot.status == Status.skipped) {
      return _Chip(
        'Skipped',
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      );
    }
    if (slot.status == Status.missed) {
      return _Chip('Missed', scheme.errorContainer, scheme.onErrorContainer);
    }
    if (onTaken == null || onSkipped == null) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          tooltip: 'Skip',
          style: IconButton.styleFrom(
            side: BorderSide(color: scheme.outline, width: 1.5),
          ),
          onPressed: onSkipped,
          icon: const Icon(Icons.close),
        ),
        const SizedBox(width: 10),
        IconButton.filled(
          tooltip: 'Taken',
          onPressed: onTaken,
          icon: const Icon(Icons.check),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.background, this.foreground);

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: foreground),
      ),
    );
  }
}
