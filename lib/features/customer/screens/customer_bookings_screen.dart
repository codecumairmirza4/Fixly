import '../../quotations/quotation_service.dart';
import '../../quotations/quotation_screen.dart';
import '../../requests/request_record.dart';
import '../../catalogue/service_icon.dart';
import '../../requests/request_list_screen.dart';
import '../../../shared/widgets/containers/app_empty_state.dart';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class CustomerBookingsScreen extends StatefulWidget {
  const CustomerBookingsScreen({
    super.key,
    required this.onExplore,
    this.bookings = const [],
    this.customerId,
  });
  final VoidCallback onExplore;
  final String? customerId;
  final List<BookingSummary> bookings;

  @override
  State<CustomerBookingsScreen> createState() => _CustomerBookingsScreenState();
}

class _CustomerBookingsScreenState extends State<CustomerBookingsScreen> {
  String _selectedFilter = 'All';

  ColorScheme get scheme => Theme.of(context).colorScheme;
  List<BookingSummary> get _bookings => widget.bookings;

  final List<String> _filters = [
    'All',
    'Pending',
    'Confirmed',
    'In Progress',
    'Completed',
  ];

  List<BookingSummary> get _filteredBookings {
    if (_selectedFilter == 'All') {
      return _bookings;
    }

    return _bookings
        .where((booking) => booking.status == _selectedFilter)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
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
            const SizedBox(height: 22),
            if (_bookings.isNotEmpty) _buildFilters(),
            const SizedBox(height: 20),
            Expanded(
              child: widget.customerId == null
                  ? _buildBookingList()
                  : _liveBookings(widget.customerId!),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'My Bookings',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 39,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, index) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final isSelected = _selectedFilter == filter;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedFilter = filter;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 15),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.deepEmerald : scheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.deepEmerald
                      : const Color(0xFFE8EEEB),
                ),
              ),
              child: Text(
                filter,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : scheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Stream<List<RequestRecord>>? confirmed;
  Widget _liveBookings(String uid) {
    return StreamBuilder<List<RequestRecord>>(
      key: ValueKey(uid),
      stream: confirmed ??= QuotationService.confirmed(uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() => confirmed = null),
              child: const Text('Could not load bookings. Retry'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final records = snapshot.data!;
        if (records.isEmpty) return _buildBookingList();
        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: records.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final record = records[i];
            return Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: ServiceIcon(record.service),
                title: Text(record.service.name),
                subtitle: Text('Confirmed · ${record.area.label}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openQuotes(context, request: record),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void didUpdateWidget(CustomerBookingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.customerId != widget.customerId) confirmed = null;
  }

  Widget _buildBookingList() {
    final bookings = _filteredBookings;

    if (bookings.isEmpty) {
      final empty = _bookings.isEmpty;
      return AppEmptyState(
        icon: Icons.calendar_month_outlined,
        title: empty ? 'No bookings yet' : 'No bookings in this category',
        description: empty
            ? 'Accept a quotation in My Requests to confirm a booking.'
            : 'Choose another status or view all bookings.',
        actionLabel: empty ? 'Explore services' : 'View all bookings',
        onActionPressed: empty
            ? widget.onExplore
            : () => setState(() => _selectedFilter = 'All'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 25),
      itemCount: bookings.length,
      separatorBuilder: (_, index) => const SizedBox(height: 13),
      itemBuilder: (context, index) {
        return _buildBookingCard(bookings[index]);
      },
    );
  }

  Widget _buildBookingCard(BookingSummary booking) {
    final statusColor = _getStatusColor(booking.status);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE8EEEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 49,
                width: 49,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3F0),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  booking.icon,
                  color: AppColors.deepEmerald,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.service,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      booking.provider,
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _buildStatusBadge(booking.status, statusColor),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(color: Color(0xFFE8EEEB), height: 1),
          const SizedBox(height: 13),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 7),
              Text(
                booking.date,
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(width: 15),
              Icon(
                Icons.access_time_rounded,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Text(
                booking.time,
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                booking.price,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepEmerald,
                ),
              ),
              Text(
                'Booking details  ›',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.deepEmerald,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Pending':
        return AppColors.warning;
      case 'Confirmed':
        return AppColors.deepEmerald;
      case 'In Progress':
        return AppColors.oceanTeal;
      case 'Completed':
        return AppColors.success;
      default:
        return scheme.onSurfaceVariant;
    }
  }
}

class BookingSummary {
  final String service;
  final String provider;
  final String date;
  final String time;
  final String status;
  final String price;
  final IconData icon;

  const BookingSummary({
    required this.service,
    required this.provider,
    required this.date,
    required this.time,
    required this.status,
    required this.price,
    required this.icon,
  });
}
