import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../authentication/providers/auth_provider.dart';
import '../technician_details.dart';
import '../weekly_schedule.dart';

class TechnicianScheduleEditor extends StatefulWidget {
  const TechnicianScheduleEditor({
    super.key,
    required this.profile,
    required this.onClose,
  });
  final Map<String, dynamic> profile;
  final ValueChanged<Map<String, dynamic>?> onClose;
  @override
  State<TechnicianScheduleEditor> createState() => _ScheduleState();
}

class _ScheduleState extends State<TechnicianScheduleEditor> {
  late final original = WeeklySchedule.read(
    widget.profile['availability'] ?? {},
  );
  late final days = original.days
      .where(WeeklySchedule.weekdays.contains)
      .toSet();
  late TimeOfDay? start = original.start, end = original.end;
  late final changes = Map<String, String>.of(original.exceptions)
    ..removeWhere(
      (date, _) =>
          date.compareTo(WeeklySchedule.key(WeeklySchedule.today())) < 0,
    );
  Future<void> addChange(bool closed) async {
    final today = WeeklySchedule.today();
    final date = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDate: today,
    );
    if (date == null || !mounted) return;
    var value = 'closed';
    if (!closed) {
      final a = await showTimePicker(
        context: context,
        initialTime: start ?? const TimeOfDay(hour: 9, minute: 0),
        helpText: 'Special opening time',
      );
      if (!mounted || a == null) return;
      final b = await showTimePicker(
        context: context,
        initialTime: end ?? const TimeOfDay(hour: 18, minute: 0),
        helpText: 'Special closing time',
      );
      if (!mounted || b == null) return;
      final issue = WeeklySchedule(['Monday'], a, b).error;
      if (issue != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(issue)));
        return;
      }
      value = '${WeeklySchedule.format(a)} – ${WeeklySchedule.format(b)}';
    }
    setState(() => changes[WeeklySchedule.key(date)] = value);
  }

  bool saving = false, conflict = false;
  String? error;

  Future<void> pick(bool opening) async {
    final result = await showTimePicker(
      context: context,
      initialTime:
          (opening ? start : end) ??
          TimeOfDay(hour: opening ? 9 : 18, minute: 0),
      helpText: opening ? 'Opening time' : 'Closing time',
    );
    if (!mounted || result == null) return;
    setState(() {
      if (opening) {
        start = result;
      } else {
        end = result;
      }
      error = null;
    });
  }

  Future<void> submit() async {
    final auth = context.read<AuthProvider>();
    final uid = widget.profile['userId'] as String;
    final schedule = WeeklySchedule(days, start, end, changes);
    if (saving || (!conflict && schedule.error != null)) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final updated = conflict
          ? await auth.getTechnicianProfile()
          : await auth.updateSchedule(uid, widget.profile, schedule);
      if (!mounted) return;
      if (updated == null ||
          updated['userId'] != uid ||
          auth.currentUser?.uid != uid) {
        throw StateError('Session changed');
      }
      widget.onClose(updated);
    } on ProfileConflict {
      if (mounted) setState(() => conflict = true);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not update the schedule. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locked = saving || conflict;
    final message = conflict
        ? 'Your schedule changed elsewhere. Reload to discard these edits.'
        : WeeklySchedule(days, start, end).error;
    void cancel() => widget.onClose(null);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !saving) cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit availability'),
          leading: IconButton(
            tooltip: 'Cancel',
            onPressed: saving ? null : cancel,
            icon: const Icon(Icons.close),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Working days', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text('Choose the days you take appointments each week.'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final day in WeeklySchedule.weekdays)
                    FilterChip(
                      label: Text(day),
                      selected: days.contains(day),
                      onSelected: locked
                          ? null
                          : (value) => setState(() {
                              if (value) {
                                days.add(day);
                              } else {
                                days.remove(day);
                              }
                              error = null;
                            }),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              Text('Working hours', style: theme.textTheme.titleLarge),
              const SizedBox(height: 6),
              const Text(
                'These hours apply to every selected day in Pakistan.',
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                color: theme.colorScheme.surface,
                child: Column(
                  children: [
                    for (final opening in [true, false])
                      ListTile(
                        leading: Icon(
                          opening
                              ? Icons.wb_sunny_outlined
                              : Icons.nights_stay_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(opening ? 'Opening time' : 'Closing time'),
                        subtitle: Text(
                          (opening ? start : end)?.format(context) ??
                              'Choose time',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: locked ? null : () => pick(opening),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text('Schedule exceptions', style: theme.textTheme.titleLarge),
              const Text(
                'Override your weekly hours for a single date. Choosing the same date replaces its previous entry.',
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: locked ? null : () => addChange(true),
                    icon: const Icon(Icons.event_busy_outlined),
                    label: const Text('Day off'),
                  ),
                  TextButton.icon(
                    onPressed: locked ? null : () => addChange(false),
                    icon: const Icon(Icons.more_time),
                    label: const Text('Special hours'),
                  ),
                ],
              ),
              for (final key in (changes.keys.toList()..sort()))
                ListTile(
                  title: Text(key),
                  subtitle: Text(
                    changes[key] == 'closed' ? 'Day off' : changes[key]!,
                  ),
                  trailing: IconButton(
                    tooltip: 'Restore weekly hours',
                    onPressed: locked
                        ? null
                        : () => setState(() => changes.remove(key)),
                    icon: const Icon(Icons.close),
                  ),
                ),
              for (final text in [message, error])
                if (text != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      text,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: saving || (!conflict && message != null)
                    ? null
                    : submit,
                child: Text(
                  saving
                      ? 'Please wait…'
                      : conflict
                      ? 'Reload schedule'
                      : 'Save availability',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
