import 'package:intl/intl.dart';

/// Times are stored as 24-hour "HH:mm" (they sort correctly) but always
/// shown in 12-hour time: "20:00" -> "8:00 PM".
String formatTime(String hhmm) {
  final parts = hhmm.split(':');
  final time = DateTime(2000, 1, 1, int.parse(parts[0]), int.parse(parts[1]));
  return DateFormat.jm().format(time);
}

String toHhMm(int hour, int minute) {
  return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

String formatDate(DateTime date) => DateFormat('EEE d MMM yyyy').format(date);

String formatDateTime(DateTime date) =>
    '${formatDate(date)}, ${DateFormat.jm().format(date)}';

String dateKey(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
