import 'package:flutter/material.dart';

/// Status chip for a visit (To translate / Ready / Failed / Typed in) and a
/// medicine (Active / Draft). It shows an icon and text as well as colour,
/// so it doesn't rely on colour alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    String label;
    IconData? icon;
    Color background;
    Color foreground;
    switch (status) {
      case 'ready':
        label = 'Ready';
        icon = Icons.check_circle;
        background = scheme.primaryContainer;
        foreground = scheme.onPrimaryContainer;
      case 'waiting':
        label = 'To translate';
        icon = Icons.schedule;
        background = scheme.tertiaryContainer;
        foreground = scheme.onTertiaryContainer;
      case 'failed':
        label = 'Failed';
        icon = Icons.error;
        background = scheme.errorContainer;
        foreground = scheme.onErrorContainer;
      case 'active':
        label = 'Active';
        background = scheme.secondaryContainer;
        foreground = scheme.onSecondaryContainer;
      case 'draft':
        label = 'Draft';
        background = scheme.tertiaryContainer;
        foreground = scheme.onTertiaryContainer;
      default:
        label = 'Typed in';
        icon = Icons.edit;
        background = scheme.surfaceContainerHighest;
        foreground = scheme.onSurfaceVariant;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
