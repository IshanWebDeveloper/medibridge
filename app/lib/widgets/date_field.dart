import 'package:flutter/material.dart';

import '../utils/formatters.dart';
import '../utils/validators.dart';
import 'pick_time.dart';

/// A form field that opens the date picker, and the time picker too when
/// a time is needed. Used for the visit date and the appointment time.
class DateField extends FormField<DateTime> {
  DateField({
    super.key,
    required String label,
    super.initialValue,
    super.onSaved,
    bool withTime = false,
  }) : super(
         validator: validateDate,
         builder: (field) {
           Future<void> pick() async {
             final current = field.value ?? DateTime.now();
             final date = await showDatePicker(
               context: field.context,
               initialDate: current,
               firstDate: DateTime(2000),
               lastDate: DateTime(2100),
             );
             if (date == null || !field.mounted) return;
             if (!withTime) {
               field.didChange(date);
               return;
             }
             final time = await pickTime12h(
               field.context,
               TimeOfDay.fromDateTime(current),
             );
             if (time == null || !field.mounted) return;
             field.didChange(
               DateTime(
                 date.year,
                 date.month,
                 date.day,
                 time.hour,
                 time.minute,
               ),
             );
           }

           final value = field.value;
           return InkWell(
             onTap: pick,
             borderRadius: BorderRadius.circular(4),
             child: InputDecorator(
               decoration: InputDecoration(
                 labelText: label,
                 errorText: field.errorText,
                 border: const OutlineInputBorder(),
                 suffixIcon: Icon(
                   withTime ? Icons.schedule : Icons.calendar_today_outlined,
                 ),
               ),
               child: Text(
                 value == null
                     ? 'Choose'
                     : withTime
                     ? formatDateTime(value)
                     : formatDate(value),
               ),
             ),
           );
         },
       );
}
