import 'package:material_ui/material_ui.dart';

import '../../shared/pakistan_time.dart';
import '../catalogue/service_icon.dart';
import '../quotations/quotation.dart';
import '../requests/request_record.dart';
import 'booking.dart';

/// The booking details for either side. All changes go through [onAction].
class BookingView extends StatelessWidget {
  const BookingView({
    super.key,
    required this.booking,
    required this.technician,
    required this.busy,
    required this.onAction,
    this.job,
    this.address,
    this.now,
  });
  final Booking booking;
  final bool technician, busy;
  final ValueChanged<BookingAction> onAction;
  final RequestRecord? job;
  final Map<String, dynamic>? address;
  final DateTime? now;

  String get other => technician ? 'the customer' : booking.technicianName;

  String _guidance(BuildContext context, Set<BookingAction> can) {
    final proposed = booking.proposedTime;
    switch (booking.status) {
      case 'confirmed':
        if (proposed != null) {
          final when = pakistanTime(context, proposed);
          if (booking.proposedBy(technician: technician)) {
            return 'You suggested $when. Waiting for $other to reply.';
          }
          return can.contains(BookingAction.acceptTime)
              ? '${technician ? 'The customer' : other} suggested $when.'
              : 'The suggested time, $when, has passed. Suggest another.';
        }
        if (booking.appointment == null) {
          return 'Agree a time with $other to schedule this job.';
        }
        if (can.contains(BookingAction.start)) {
          return 'Start the job when you arrive.';
        }
        return technician
            ? 'You can start the job from 2 hours before the appointment.'
            : 'Your technician will start the job at the appointment.';
      case 'in_progress':
        if (booking.extra != null) {
          return technician
              ? 'Waiting for the customer to approve the extra work.'
              : 'Your technician asked to add extra work. Approve it only if you agree with the price.';
        }
        return technician
            ? 'Ask for approval before doing any extra work.'
            : 'Work is in progress.';
      case 'finished':
        return technician
            ? 'Waiting for the customer to confirm. You can close the job yourself after 7 days.'
            : 'Your technician has finished. Check the work before you confirm.';
      case 'completed':
        return 'This job is complete.';
      default:
        final by = booking.cancellation?['by'];
        return by == (technician ? 'technician' : 'customer')
            ? 'You cancelled this booking.'
            : technician
            ? 'The customer cancelled this booking.'
            : 'Your technician cancelled this booking.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final can = booking.actions(now ?? DateTime.now(), technician: technician);
    final quote = booking.quote.data;
    final cancelled = booking.cancellation;
    final preferred = booking.time('preferredAt');

    Widget primary(BookingAction action, String label) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: FilledButton(
        onPressed: busy ? null : () => onAction(action),
        child: Text(label),
      ),
    );
    Widget secondary(BookingAction action, String label) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: OutlinedButton(
        onPressed: busy ? null : () => onAction(action),
        child: Text(label),
      ),
    );
    Widget detail(IconData icon, String title, String text) => ListTile(
      leading: Icon(icon, color: scheme.primary),
      title: Text(title),
      subtitle: SelectableText(text),
    );
    Widget section(String title, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Column(children: children),
          ),
        ],
      ),
    );
    Widget cost(String label, int amount, {bool strong = false}) {
      final style = strong
          ? theme.textTheme.titleMedium?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.bold,
            )
          : null;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label, style: style)),
            const SizedBox(width: 12),
            Text(Quotation.price(amount), style: style),
          ],
        ),
      );
    }

    final proposing = booking.proposedTime != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: scheme.primary.withValues(alpha: .1),
              child: ServiceIcon(booking.service),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(booking.service.name, style: theme.textTheme.titleLarge),
                  if (!technician) Text(booking.technicianName),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  booking.label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: booking.status == 'cancelled'
                        ? scheme.error
                        : scheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(_guidance(context, can)),
                if (booking.extra case final Map extra) ...[
                  const SizedBox(height: 12),
                  Text(
                    '${extra['note']}\n${Quotation.price(extra['amount'])}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
                if (cancelled != null) ...[
                  const SizedBox(height: 12),
                  Text('Reason: ${cancelled['reason']}'),
                ],
                if (booking.data['issue'] case final String issue) ...[
                  const SizedBox(height: 12),
                  Text('Customer reported: $issue'),
                ],
                if (can.contains(BookingAction.acceptTime))
                  primary(BookingAction.acceptTime, 'Accept this time'),
                if (can.contains(BookingAction.start))
                  primary(BookingAction.start, 'Start job'),
                if (can.contains(BookingAction.approveExtra))
                  primary(BookingAction.approveExtra, 'Approve extra work'),
                if (can.contains(BookingAction.finish))
                  primary(BookingAction.finish, 'Mark as finished'),
                if (can.contains(BookingAction.confirmDone))
                  primary(
                    BookingAction.confirmDone,
                    technician ? 'Close job' : 'Confirm completion',
                  ),
                if (can.contains(BookingAction.propose) &&
                    !proposing &&
                    booking.appointment == null)
                  primary(BookingAction.propose, 'Suggest a time')
                else if (can.contains(BookingAction.propose))
                  secondary(
                    BookingAction.propose,
                    proposing ? 'Suggest another time' : 'Reschedule',
                  ),
                if (can.contains(BookingAction.dropTime))
                  secondary(
                    BookingAction.dropTime,
                    booking.proposedBy(technician: technician)
                        ? 'Withdraw suggestion'
                        : 'Decline this time',
                  ),
                if (can.contains(BookingAction.requestExtra))
                  secondary(BookingAction.requestExtra, 'Request extra work'),
                if (can.contains(BookingAction.dropExtra))
                  secondary(
                    BookingAction.dropExtra,
                    technician ? 'Withdraw request' : 'Decline extra work',
                  ),
                if (can.contains(BookingAction.reportIssue))
                  secondary(BookingAction.reportIssue, 'Something isn’t done'),
              ],
            ),
          ),
        ),
        section('Appointment', [
          detail(
            Icons.event_outlined,
            'Agreed time',
            booking.appointment == null
                ? 'Not agreed'
                : pakistanTime(context, booking.appointment!),
          ),
          if (booking.appointment == null && preferred != null)
            detail(
              Icons.schedule,
              'Customer’s preferred time',
              pakistanTime(context, preferred),
            ),
          detail(
            Icons.timelapse,
            'Estimated duration',
            quote['duration'] as String,
          ),
          if (job case final RequestRecord job)
            detail(Icons.map_outlined, 'Service area', job.area.label),
          if (address case final Map<String, dynamic> address)
            detail(
              Icons.location_on_outlined,
              'Service address',
              [
                address['house'],
                address['street'],
                address['landmark'],
              ].whereType<String>().where((s) => s.isNotEmpty).join(', '),
            ),
        ]),
        section('Work', [
          if (job case final RequestRecord job)
            detail(
              Icons.description_outlined,
              'Customer’s request',
              job.data['details'] as String,
            ),
          detail(
            Icons.handyman_outlined,
            'Agreed work',
            quote['scope'] as String,
          ),
        ]),
        section('Price', [
          const SizedBox(height: 8),
          for (final entry in Quotation.costs.entries)
            if (quote[entry.key] != 0)
              cost(entry.value, quote[entry.key] as int),
          for (final item in booking.extras)
            cost('Extra: ${item['note']}', item['amount'] as int),
          const Divider(height: 16),
          cost('Total', booking.total, strong: true),
          const SizedBox(height: 8),
        ]),
        section('History', [
          for (final (key, label) in const [
            ('createdAt', 'Booking confirmed'),
            ('startedAt', 'Job started'),
            ('finishedAt', 'Job finished'),
            ('completedAt', 'Completed'),
            ('cancelledAt', 'Cancelled'),
          ])
            if (booking.time(key) case final DateTime moment)
              detail(
                key == 'cancelledAt'
                    ? Icons.cancel_outlined
                    : Icons.check_circle_outline,
                label,
                pakistanTime(context, moment),
              ),
        ]),
        const SizedBox(height: 16),
        SelectableText('Booking reference ${booking.request}'),
        if (can.contains(BookingAction.cancel))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              onPressed: busy ? null : () => onAction(BookingAction.cancel),
              child: const Text('Cancel booking'),
            ),
          ),
      ],
    );
  }
}
