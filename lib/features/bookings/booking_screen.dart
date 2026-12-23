import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../shared/pakistan_time.dart';
import '../../shared/widgets/containers/app_empty_state.dart';
import '../authentication/providers/auth_provider.dart';
import '../quotations/quotation.dart';
import '../requests/request_record.dart';
import 'booking.dart';
import 'booking_list.dart';
import 'booking_service.dart';
import 'booking_view.dart';

/// Opens one booking for its customer or technician.
Future<void> openBooking(
  BuildContext context, {
  required String owner,
  required String request,
}) => _open(context, (uid) => _BookingScreen(uid, owner, request));

/// Opens the technician's bookings.
Future<void> openTechnicianBookings(BuildContext context) => _open(
  context,
  (uid) => Scaffold(
    appBar: AppBar(title: const Text('My bookings')),
    body: SafeArea(child: BookingList(uid: uid, technician: true)),
  ),
);

Future<void> _open(BuildContext context, Widget Function(String) page) async {
  final auth = context.read<AuthProvider>();
  final uid = auth.currentUser?.uid;
  if (uid == null) return;
  final sessions = auth.authStateChanges.map((u) => u?.uid).distinct();
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => StreamBuilder<String?>(
        stream: sessions,
        initialData: uid,
        builder: (_, session) {
          if (session.hasError ||
              session.data != uid ||
              auth.currentUser?.uid != uid) {
            return Scaffold(
              appBar: AppBar(),
              body: const Center(child: Text('Sign in again to see bookings.')),
            );
          }
          return page(uid);
        },
      ),
    ),
  );
}

class _BookingScreen extends StatefulWidget {
  const _BookingScreen(this.uid, this.owner, this.request);
  final String uid, owner, request;
  @override
  State<_BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<_BookingScreen> {
  late final api = BookingService(widget.owner, widget.request);
  late Stream<Booking> booking = api.watch();
  late Future<RequestRecord> job = api.job();
  Future<Map<String, dynamic>>? address;
  bool busy = false;
  bool get technician => widget.uid != widget.owner;

  void _retry() => setState(() {
    booking = api.watch();
    job = api.job();
    address = null;
  });

  void _message(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<bool> _confirm(String title, String text, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Go back'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _act(Booking shown, BookingAction action) async {
    if (busy) return;
    DateTime? at;
    ({String note, int? amount})? form;
    switch (action) {
      case BookingAction.propose:
        at = await pickPakistanTime(
          context,
          initial:
              shown.proposedTime ??
              shown.appointment ??
              shown.time('preferredAt'),
        );
        if (at == null || !mounted) return;
        if (!at.isAfter(DateTime.now())) {
          _message('Choose a time in the future.');
          return;
        }
      case BookingAction.cancel:
        form = await showBookingForm(
          context,
          title: 'Cancel booking?',
          text:
              'This cannot be undone. The reason is shared with ${technician ? 'the customer' : 'your technician'}.',
          label: 'Reason',
          action: 'Cancel booking',
        );
      case BookingAction.requestExtra:
        form = await showBookingForm(
          context,
          title: 'Request extra work',
          text: 'The customer must approve the price before you do this work.',
          label: 'What needs to be added?',
          action: 'Send request',
          price: true,
        );
      case BookingAction.reportIssue:
        form = await showBookingForm(
          context,
          title: 'What isn’t done?',
          text: 'The job goes back to in progress so your technician can put it right.',
          label: 'Describe the problem',
          action: 'Send',
        );
      case BookingAction.approveExtra:
        final amount = shown.extra!['amount'] as int;
        if (!await _confirm(
          'Approve extra work?',
          'This adds ${Quotation.price(amount)}. The new total is ${Quotation.price(shown.total + amount)}. No payment is taken in the app.',
          'Approve',
        )) {
          return;
        }
      case BookingAction.finish:
        if (!await _confirm(
          'Mark as finished?',
          'The customer will be asked to confirm that the work is done.',
          'Mark as finished',
        )) {
          return;
        }
      case BookingAction.confirmDone:
        if (!await _confirm(
          technician ? 'Close this job?' : 'Confirm completion?',
          'This closes the job and cannot be undone.',
          technician ? 'Close job' : 'Confirm',
        )) {
          return;
        }
      case BookingAction.start:
        if (!await _confirm(
          'Start this job?',
          'The appointment can no longer be rescheduled after you start.',
          'Start job',
        )) {
          return;
        }
      case BookingAction.acceptTime ||
          BookingAction.dropTime ||
          BookingAction.dropExtra:
        break;
    }
    final needsForm =
        action == BookingAction.cancel ||
        action == BookingAction.requestExtra ||
        action == BookingAction.reportIssue;
    if (!mounted ||
        needsForm && form == null ||
        context.read<AuthProvider>().currentUser?.uid != widget.uid) {
      return;
    }
    setState(() => busy = true);
    try {
      await api.apply(
        shown,
        action,
        technician: technician,
        at: at,
        note: form?.note,
        amount: form?.amount,
      );
    } on BookingChanged {
      if (mounted) {
        _message('This booking has just changed. Check it and try again.');
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        _message(
          e.code == 'permission-denied'
              ? 'This change is no longer allowed. Check the booking and try again.'
              : 'Could not confirm the change. Check your connection and the booking before retrying.',
        );
      }
    } catch (_) {
      if (mounted) _message('Could not update the booking. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Booking details')),
    body: SafeArea(
      child: StreamBuilder<Booking>(
        stream: booking,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppEmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Couldn’t load this booking',
              description: 'Check your connection and try again.',
              actionLabel: 'Retry',
              onActionPressed: _retry,
            );
          }
          final shown = snapshot.data;
          if (shown == null) {
            return const Center(child: CircularProgressIndicator());
          }
          // A technician can read the address only while the job is open.
          final visible = !technician || shown.active;
          if (visible) address ??= api.address();
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              if (busy) const LinearProgressIndicator(),
              FutureBuilder<RequestRecord>(
                future: job,
                builder: (_, job) => FutureBuilder<Map<String, dynamic>>(
                  future: visible ? address : null,
                  builder: (_, address) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BookingView(
                        booking: shown,
                        technician: technician,
                        busy: busy,
                        job: job.data,
                        address: visible ? address.data : null,
                        onAction: (action) => _act(shown, action),
                      ),
                      if (job.hasError || visible && address.hasError)
                        TextButton(
                          onPressed: _retry,
                          child: const Text(
                            'Some details could not be loaded. Retry',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// Asks for a note and, for extra work, a price.
Future<({String note, int? amount})?> showBookingForm(
  BuildContext context, {
  required String title,
  required String text,
  required String label,
  required String action,
  bool price = false,
}) => showDialog(
  context: context,
  builder: (_) => _BookingForm(title, text, label, action, price),
);

class _BookingForm extends StatefulWidget {
  const _BookingForm(
    this.title,
    this.text,
    this.label,
    this.action,
    this.price,
  );
  final String title, text, label, action;
  final bool price;
  @override
  State<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends State<_BookingForm> {
  final form = GlobalKey<FormState>();
  final note = TextEditingController(), amount = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.text),
          const SizedBox(height: 16),
          TextFormField(
            controller: note,
            minLines: 2,
            maxLines: 4,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: widget.label,
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
          ),
          if (widget.price)
            TextFormField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Extra price',
                prefixText: 'Rs. ',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (Quotation.parse(v ?? '') ?? 0) == 0
                  ? 'Enter 1 to 10,000,000 in whole rupees'
                  : null,
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Go back'),
      ),
      FilledButton(
        onPressed: () {
          if (!form.currentState!.validate()) return;
          Navigator.pop(context, (
            note: note.text.trim(),
            amount: widget.price ? Quotation.parse(amount.text) : null,
          ));
        },
        child: Text(widget.action),
      ),
    ],
  );
}
