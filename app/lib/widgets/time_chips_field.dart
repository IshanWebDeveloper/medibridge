import 'package:flutter/material.dart';

import '../utils/formatters.dart';
import '../utils/validators.dart';
import 'pick_time.dart';

/// Dose times as chips ("8:00 AM ✕") plus "+ Add time".
/// It extends FormField, so the Form validates it like a TextFormField and
/// shows "Add at least one time" under it.
class TimeChipsField extends FormField<List<String>> {
  TimeChipsField({super.key, super.initialValue, super.onSaved})
    : super(
        validator: validateTimes,
        builder: (field) {
          final times = field.value ?? [];

          Future<void> addTime() async {
            final picked = await pickTime12h(
              field.context,
              const TimeOfDay(hour: 8, minute: 0),
            );
            if (picked == null || !field.mounted) return;
            final time = toHhMm(picked.hour, picked.minute);
            if (times.contains(time)) return;
            final newTimes = List<String>.from(times);
            newTimes.add(time);
            newTimes.sort();
            field.didChange(newTimes);
          }

          return InputDecorator(
            decoration: InputDecoration(
              labelText: 'Times *',
              errorText: field.errorText,
              border: const OutlineInputBorder(),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final time in times)
                  InputChip(
                    label: Text(formatTime(time)),
                    onDeleted: () =>
                        field.didChange(times.where((t) => t != time).toList()),
                    deleteButtonTooltipMessage: 'Remove ${formatTime(time)}',
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add),
                  label: const Text('Add time'),
                  onPressed: addTime,
                ),
              ],
            ),
          );
        },
      );
}
