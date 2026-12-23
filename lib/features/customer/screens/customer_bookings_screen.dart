import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/containers/app_empty_state.dart';
import '../../bookings/booking_list.dart';
import '../../requests/request_list_screen.dart';

class CustomerBookingsScreen extends StatelessWidget {
  const CustomerBookingsScreen({
    super.key,
    required this.onExplore,
    this.customerId,
  });
  final VoidCallback onExplore;

  /// Set only while this tab is open, so bookings are not read elsewhere.
  final String? customerId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final empty = AppEmptyState(
      icon: Icons.calendar_month_outlined,
      title: 'No bookings yet',
      description: 'Accept a quotation in My Requests to confirm a booking.',
      actionLabel: 'Explore services',
      onActionPressed: onExplore,
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Text(
                'My Bookings',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Material(
                color: scheme.primary.withValues(alpha: .09),
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: Icon(
                    Icons.assignment_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text('My Requests'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => openRequests(context),
                ),
              ),
            ),
            Expanded(
              child: customerId == null
                  ? empty
                  : BookingList(
                      key: ValueKey(customerId),
                      uid: customerId!,
                      technician: false,
                      empty: empty,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
