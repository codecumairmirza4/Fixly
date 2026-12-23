import 'package:material_ui/material_ui.dart';

import '../../shared/pakistan_time.dart';
import '../../shared/widgets/containers/app_empty_state.dart';
import '../catalogue/service_icon.dart';
import '../quotations/quotation.dart';
import 'booking.dart';
import 'booking_screen.dart';
import 'booking_service.dart';

/// Live bookings for one account, split into active jobs and history.
class BookingList extends StatefulWidget {
  const BookingList({
    super.key,
    required this.uid,
    required this.technician,
    this.empty,
  });
  final String uid;
  final bool technician;
  final Widget? empty;
  @override
  State<BookingList> createState() => _BookingListState();
}

class _BookingListState extends State<BookingList> {
  static const page = 20;
  int limit = page;
  bool history = false;
  late Stream<List<Booking>> bookings = _load();

  Stream<List<Booking>> _load() => BookingService.list(
    widget.uid,
    technician: widget.technician,
    limit: limit,
  );

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Booking>>(
    stream: bookings,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return AppEmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Couldn’t load bookings',
          description: 'Check your connection and try again.',
          actionLabel: 'Retry',
          onActionPressed: () => setState(() => bookings = _load()),
        );
      }
      final all = snapshot.data;
      if (all == null) return const Center(child: CircularProgressIndicator());
      if (all.isEmpty) {
        return widget.empty ??
            const AppEmptyState(
              icon: Icons.calendar_month_outlined,
              title: 'No bookings yet',
              description: 'When a customer accepts your quotation, the job appears here.',
            );
      }
      final rows = all.where((b) => b.active != history).toList();
      // Agreed appointments first, in the order they happen.
      if (!history) {
        rows.sort((a, b) {
          final x = a.appointment, y = b.appointment;
          if (x == null || y == null) {
            return x == y
                ? 0
                : x == null
                ? 1
                : -1;
          }
          return x.compareTo(y);
        });
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Active')),
              ButtonSegment(value: true, label: Text('History')),
            ],
            selected: {history},
            onSelectionChanged: (value) =>
                setState(() => history = value.single),
          ),
          const SizedBox(height: 16),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                history
                    ? 'No completed or cancelled bookings yet.'
                    : 'No active bookings.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final row in rows)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: ServiceIcon(row.service),
                title: Text(row.service.name),
                subtitle: Text(
                  [
                    if (row.appointment != null && row.active)
                      '${row.label} · ${pakistanTime(context, row.appointment!)}'
                    else
                      row.label,
                    if (widget.technician)
                      '${row.quote.data['city']} · ${Quotation.price(row.total)}'
                    else
                      '${row.technicianName} · ${Quotation.price(row.total)}',
                  ].join('\n'),
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openBooking(
                  context,
                  owner: row.owner,
                  request: row.request,
                ),
              ),
            ),
          if (all.length == limit)
            OutlinedButton(
              onPressed: () => setState(() {
                limit += page;
                bookings = _load();
              }),
              child: const Text('Load more'),
            ),
        ],
      );
    },
  );
}
