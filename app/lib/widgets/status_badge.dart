import 'package:flutter/material.dart';

/// Waiting / Ready / Failed / Manual chip for a visit, and Draft for a
/// scanned medicine. It shows text as well as colour, so it doesn't rely on
/// colour alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    String label;
    Color background;
    Color foreground;
    switch (status) {
      case 'ready':
        label = 'Ready';
        background = scheme.primaryContainer;
        foreground = scheme.onPrimaryContainer;
      case 'waiting':
        label = 'Waiting';
        background = scheme.tertiaryContainer;
        foreground = scheme.onTertiaryContainer;
      case 'failed':
        label = 'Failed';
        background = scheme.errorContainer;
        foreground = scheme.onErrorContainer;
      case 'draft':
        label = 'Draft';
        background = scheme.tertiaryContainer;
        foreground = scheme.onTertiaryContainer;
      default:
        label = 'Manual';
        background = scheme.surfaceContainerHighest;
        foreground = scheme.onSurfaceVariant;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: foreground),
      ),
    );
  }
}
