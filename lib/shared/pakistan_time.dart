import 'package:material_ui/material_ui.dart';

const _offset = Duration(hours: 5);

/// Formats a UTC instant as Pakistan local time.
String pakistanTime(BuildContext context, DateTime instant) {
  final local = instant.toUtc().add(_offset);
  return '${MaterialLocalizations.of(context).formatMediumDate(local)} · ${TimeOfDay.fromDateTime(local).format(context)} PKT';
}

/// Asks for a date and time in Pakistan and returns the UTC instant.
Future<DateTime?> pickPakistanTime(
  BuildContext context, {
  DateTime? initial,
  int days = 179,
}) async {
  final now = DateTime.now().toUtc();
  final today = now.add(_offset);
  final first = DateTime(today.year, today.month, today.day);
  final start = (initial != null && initial.isAfter(now) ? initial : now)
      .toUtc()
      .add(_offset);
  final day = await showDatePicker(
    context: context,
    firstDate: first,
    lastDate: DateTime(first.year, first.month, first.day + days),
    initialDate: DateTime(start.year, start.month, start.day),
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: initial == null
        ? const TimeOfDay(hour: 10, minute: 0)
        : TimeOfDay.fromDateTime(start),
    helpText: 'Time in Pakistan',
  );
  if (time == null) return null;
  return DateTime.utc(
    day.year,
    day.month,
    day.day,
    time.hour,
    time.minute,
  ).subtract(_offset);
}
