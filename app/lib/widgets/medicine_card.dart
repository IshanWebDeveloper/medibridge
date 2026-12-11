import 'package:flutter/material.dart';

import '../models/visit.dart';

/// One medicine from the AI plan. Tap to open "What it's for", "How to take
/// it" and "Common side effects". [footer] holds the Edit and Confirm buttons.
class MedicineCard extends StatelessWidget {
  const MedicineCard({super.key, required this.medicine, this.footer});

  final PlanMedicine medicine;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final fromLabel = medicine.source == 'openFDA';
    final sourceColor = fromLabel ? scheme.primary : scheme.onSurfaceVariant;
    final details = [
      medicine.dose,
      medicine.howToTake,
    ].where((s) => s.isNotEmpty).join(' · ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(medicine.name, style: text.titleMedium),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (details.isNotEmpty) Text(details),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  fromLabel ? Icons.verified_outlined : Icons.info_outline,
                  size: 14,
                  color: sourceColor,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    fromLabel
                        ? 'From the official label (openFDA)'
                        : 'AI explanation · check with your pharmacist',
                    style: text.bodySmall?.copyWith(color: sourceColor),
                  ),
                ),
              ],
            ),
          ],
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _part(context, "What it's for", medicine.purpose),
          _part(context, 'How to take it', medicine.howToTake),
          _part(context, 'Common side effects', medicine.sideEffects),
          if (footer != null) ...[const SizedBox(height: 8), footer!],
        ],
      ),
    );
  }

  Widget _part(BuildContext context, String title, String body) {
    if (body.isEmpty) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleSmall),
          const SizedBox(height: 2),
          Text(body, style: text.bodyMedium),
        ],
      ),
    );
  }
}
