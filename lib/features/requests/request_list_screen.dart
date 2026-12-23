import '../bookings/booking_screen.dart';
import '../quotations/quotation_screen.dart';

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' show DocumentSnapshot;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../authentication/providers/auth_provider.dart';
import '../catalogue/service_catalogue.dart';
import '../catalogue/service_icon.dart';
import 'request_record.dart';
import 'request_service.dart';

Future<void> openRequests(
  BuildContext context, {
  Map<String, dynamic>? technician,
}) async {
  final auth = context.read<AuthProvider>();
  final uid = auth.currentUser?.uid;
  if (uid == null || technician != null && technician['userId'] != uid) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Sign in to see requests.')));
    return;
  }
  final sessions = auth.authStateChanges.map((user) => user?.uid).distinct();
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => StreamBuilder<String?>(
        stream: sessions,
        initialData: uid,
        builder: (_, snapshot) {
          if (snapshot.hasError ||
              snapshot.data != uid ||
              auth.currentUser?.uid != uid) {
            return Scaffold(
              appBar: AppBar(),
              body: const Center(child: Text('Sign in again to see requests.')),
            );
          }
          return _Requests(uid, technician);
        },
      ),
    ),
  );
}

class _Requests extends StatefulWidget {
  const _Requests(this.uid, this.tech);
  final String uid;
  final Map<String, dynamic>? tech;
  @override
  State<_Requests> createState() => _RequestState();
}

class _RequestState extends State<_Requests> {
  late final api = RequestService(widget.uid);
  bool get discovery => widget.tech != null;
  late final cities = List<String>.from(widget.tech?['cities'] ?? [])
      .toSet()
      .toList();
  late final services = CatalogueService.values
      .where(
        (s) => s.offeredBy(
          List<String>.from(widget.tech?['serviceCategories'] ?? []),
        ),
      )
      .toList();
  late String? city = cities.firstOrNull;
  late CatalogueService? service = services.firstOrNull;
  final rows = <RequestRecord>[];
  DocumentSnapshot? cursor;
  bool busy = false, failed = false;
  RequestRecord? selected;
  late final Timer clock;
  @override
  void initState() {
    super.initState();
    clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    load();
  }

  @override
  void dispose() {
    clock.cancel();
    super.dispose();
  }

  Future<void> load({bool more = false}) async {
    if (busy || discovery && (city == null || service == null)) return;
    setState(() {
      busy = true;
      failed = false;
      if (!more) {
        cursor = null;
        rows.clear();
      }
    });
    try {
      final page = await api.page(
        service: discovery ? service : null,
        city: city,
        after: cursor,
      );
      if (!mounted) return;
      cursor = page.cursor;
      rows.addAll(
        page.rows.where((r) => !discovery || r.matches(widget.tech!)),
      );
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String date(DateTime? time) {
    if (time == null) return 'Flexible timing';
    return '${MaterialLocalizations.of(context).formatMediumDate(time)} · ${TimeOfDay.fromDateTime(time).format(context)} PKT';
  }

  Future<void> change(RequestRecord record, bool cancel) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(cancel ? 'Cancel this request?' : 'Publish this request?'),
        content: Text(
          cancel ? 'This action closes the request and cannot be undone.' : 'Technicians offering this service in your city will see your description, area and preferred time. Check your description for private details first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(cancel ? 'Cancel request' : 'Publish'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => busy = true);
    try {
      await api.change(record.id, cancel: cancel);
      if (!mounted) return;
      selected = null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cancel ? 'Request cancelled.' : 'Request published.'),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not confirm this change. Refresh and check its status.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted && selected == null) await load();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;
    final visible = rows
        .where((r) => !discovery || r.status(now) == 'Open')
        .toList();
    final record = selected;
    final status = record?.status(now);
    void back() => setState(() => selected = null);
    return PopScope(
      canPop: record == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !busy) back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            record != null
                ? 'Request details'
                : discovery
                ? 'Job requests'
                : 'My requests',
          ),
          leading: record == null
              ? null
              : BackButton(onPressed: busy ? () {} : back),
          actions: [
            if (record == null)
              IconButton(
                tooltip: 'Refresh',
                onPressed: busy ? null : () => load(),
                icon: const Icon(Icons.refresh_rounded),
              ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              if (record == null) ...[
                if (discovery) ...[
                  if (cities.isEmpty || services.isEmpty)
                    const Text(
                      'Add your services and coverage before looking for work.',
                    )
                  else ...[
                    DropdownButtonFormField<CatalogueService>(
                      initialValue: service,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Service',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final item in services)
                          DropdownMenuItem(value: item, child: Text(item.name)),
                      ],
                      onChanged: busy
                          ? null
                          : (value) {
                              service = value;
                              load();
                            },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: city,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'City',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final item in cities)
                          DropdownMenuItem(value: item, child: Text(item)),
                      ],
                      onChanged: busy
                          ? null
                          : (value) {
                              city = value;
                              load();
                            },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Filtered by your service areas and working hours. Flexible requests are included.',
                    ),
                  ],
                ],
                if (!discovery)
                  const Text(
                    'Review your requests and cancel any that are still open.',
                  ),
                const SizedBox(height: 16),
                for (final row in visible)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: CircleAvatar(
                        backgroundColor: scheme.primary.withValues(alpha: .1),
                        child: ServiceIcon(row.service),
                      ),
                      title: Text(
                        row.service.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${row.status(now)} · ${row.area.label}\n${date(row.preferred)}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: busy ? null : () => setState(() => selected = row),
                    ),
                  ),
                if (busy)
                  const Center(child: CircularProgressIndicator())
                else if (failed)
                  OutlinedButton(
                    onPressed: () => load(more: cursor != null),
                    child: const Text('Could not load requests. Retry'),
                  )
                else ...[
                  if (visible.isEmpty && cursor == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Text(
                        discovery ? 'No matching requests right now.' : 'No requests yet. Select a service in Explore to get started.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  if (cursor != null)
                    OutlinedButton(
                      onPressed: () => load(more: true),
                      child: Text(
                        visible.isEmpty ? 'Check more requests' : 'Load more',
                      ),
                    ),
                ],
              ] else if (discovery && status != 'Open')
                const Text('This request has expired.')
              else ...[
                Text(
                  record.service.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  status!,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(record.data['details']),
                const SizedBox(height: 18),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.location_on_outlined),
                        title: const Text('Service area'),
                        subtitle: Text(record.area.label),
                      ),
                      ListTile(
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: const Text('Preferred time'),
                        subtitle: Text(date(record.preferred)),
                      ),
                      if (status != 'Cancelled' && status != 'Booked')
                        ListTile(
                          leading: const Icon(Icons.schedule),
                          title: Text(
                            status == 'Expired' ? 'Expired' : 'Closes',
                          ),
                          subtitle: Text(
                            date(
                              record.expires.toUtc().add(
                                const Duration(hours: 5),
                              ),
                            ),
                          ),
                        ),
                      if (!discovery) _Address(api, record.id),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SelectableText('Reference ${record.id}'),
                const SizedBox(height: 16),
                if (record.published)
                  FilledButton.icon(
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: Text(
                      discovery
                          ? 'Quotation'
                          : status == 'Booked'
                          ? 'View booking'
                          : 'Compare quotations',
                    ),
                    onPressed: busy
                        ? null
                        : () async {
                            if (status == 'Booked') {
                              await openBooking(
                                context,
                                owner: widget.uid,
                                request: record.id,
                              );
                              return;
                            }
                            await openQuotes(
                              context,
                              request: record,
                              technician: widget.tech,
                            );
                            if (!mounted) return;
                            setState(() => selected = null);
                            await load();
                          },
                  ),
                if (!discovery && status == 'Private')
                  FilledButton(
                    onPressed: busy ? null : () => change(record, false),
                    child: const Text('Publish to technicians'),
                  ),
                if (!discovery && (status == 'Open' || status == 'Private'))
                  OutlinedButton(
                    onPressed: busy ? null : () => change(record, true),
                    child: const Text('Cancel request'),
                  ),
                if (busy) const LinearProgressIndicator(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Address extends StatefulWidget {
  const _Address(this.api, this.id);
  final RequestService api;
  final String id;
  @override
  State<_Address> createState() => _AddressState();
}

class _AddressState extends State<_Address> {
  late Future<Map<String, dynamic>> data = widget.api.address(widget.id);
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: data,
    builder: (_, snapshot) {
      final address = snapshot.data;
      if (snapshot.hasError) {
        return TextButton(
          onPressed: () => setState(() => data = widget.api.address(widget.id)),
          child: const Text('Retry address'),
        );
      }
      return ListTile(
        leading: const Icon(Icons.lock_outline),
        title: const Text('Private address'),
        subtitle: Text(
          address == null
              ? 'Loading…'
              : [
                  address['house'],
                  address['street'],
                  address['landmark'],
                  if (address['pin'] != null) 'Map pin included',
                ].whereType<String>().where((s) => s.isNotEmpty).join(', '),
        ),
      );
    },
  );
}
