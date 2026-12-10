import 'package:flutter/material.dart';

/// showTimePicker with the 12-hour (AM/PM) dial, even if the phone is set
/// to 24-hour time.
Future<TimeOfDay?> pickTime12h(BuildContext context, TimeOfDay initial) {
  return showTimePicker(
    context: context,
    initialTime: initial,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
      child: child!,
    ),
  );
}
