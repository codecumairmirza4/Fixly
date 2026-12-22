import 'package:material_ui/material_ui.dart';

class WeeklySchedule {
  static const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  final Set<String> days;
  final TimeOfDay? start, end;
  final Map<String, String> exceptions;
  WeeklySchedule(
    Iterable<String> days,
    this.start,
    this.end, [
    Map<String, String> changes = const {},
  ]) : days = Set.unmodifiable(days),
       exceptions = Map.unmodifiable(changes);

  factory WeeklySchedule.read(Map data) => WeeklySchedule(
    (data['workingDays'] as List? ?? []).whereType<String>(),
    parse(data['startTime']),
    parse(data['endTime']),
    Map<String, String>.from(data['exceptions'] ?? {}),
  );

  static String key(DateTime date) => date.toIso8601String().substring(0, 10);
  static DateTime today() {
    final pk = DateTime.now().toUtc().add(const Duration(hours: 5));
    return DateTime(pk.year, pk.month, pk.day);
  }

  static String format(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  String? hoursOn(DateTime date) {
    final change = exceptions[key(date)];
    if (change != null) return change == 'closed' ? null : change;
    if (!days.contains(weekdays[date.weekday - 1]) || error != null) {
      return null;
    }
    return '${format(start!)} – ${format(end!)}';
  }

  static TimeOfDay? parse(dynamic raw) {
    if (raw is! String) return null;
    final m = RegExp(r'^(\d{1,2})(?::([0-5]\d))?\s*(AM|PM)?$')
        .firstMatch(raw.trim().toUpperCase());
    if (m == null) return null;
    var hour = int.parse(m[1]!);
    if (m[3] != null) {
      if (hour < 1 || hour > 12) return null;
      hour = hour % 12 + (m[3] == 'PM' ? 12 : 0);
    } else if (hour > 23 || m[2] == null) {
      return null;
    }
    return TimeOfDay(hour: hour, minute: int.parse(m[2] ?? '0'));
  }

  String? get error {
    if (days.isEmpty || !days.every(weekdays.contains)) {
      return 'Choose at least one working day.';
    }
    if (start == null || end == null) {
      return 'Choose opening and closing times.';
    }
    if (start!.hour * 60 + start!.minute >= end!.hour * 60 + end!.minute) {
      return 'Closing time must be later than opening time.';
    }
    return null;
  }

  Map<String, dynamic> get fields {
    if (error != null) throw ArgumentError(error);
    return {
      if (exceptions.isNotEmpty) 'exceptions': exceptions,
      'workingDays': weekdays.where(days.contains).toList(),
      'startTime': format(start!),
      'endTime': format(end!),
    };
  }
}
