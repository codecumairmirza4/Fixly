import 'package:cloud_firestore/cloud_firestore.dart';

import '../requests/request_record.dart';
import '../requests/request_service.dart';
import 'booking.dart';

class BookingChanged implements Exception {
  const BookingChanged();
}

class BookingService {
  BookingService(this.owner, this.request) : _requests = RequestService(owner);
  final String owner, request;
  final RequestService _requests;

  DocumentReference<Map<String, dynamic>> get _job =>
      _requests.requests.doc(request);
  DocumentReference<Map<String, dynamic>> get _ref =>
      _job.collection('bookings').doc('confirmed');

  /// Newest bookings first, for one side of the marketplace.
  static Stream<List<Booking>> list(
    String uid, {
    required bool technician,
    required int limit,
  }) => FirebaseFirestore.instance
      .collectionGroup('bookings')
      .where(technician ? 'technicianId' : 'customerId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (page) => [
          for (final row in page.docs)
            Booking(
              row.reference.parent.parent!.parent.parent!.id,
              row.reference.parent.parent!.id,
              row.data(),
            ),
        ],
      );

  Stream<Booking> watch() => _ref
      .snapshots()
      .where((row) => row.exists)
      .map((row) => Booking(owner, request, row.data()!));

  Future<RequestRecord> job() async =>
      RequestRecord(request, (await _job.get()).data()!);
  Future<Map<String, dynamic>> address() => _requests.address(request);

  /// Applies [action] only if the booking is still the version on screen.
  Future<void> apply(
    Booking shown,
    BookingAction action, {
    required bool technician,
    DateTime? at,
    String? note,
    int? amount,
  }) => _ref.firestore.runTransaction((tx) async {
    final saved = (await tx.get(_ref)).data();
    if (saved == null ||
        saved['status'] != shown.status ||
        saved['updatedAt'] != shown.data['updatedAt']) {
      throw const BookingChanged();
    }
    tx.update(_ref, {
      ...changes(
        shown,
        action,
        technician: technician,
        at: at,
        note: note,
        amount: amount,
      ),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });

  static Map<String, dynamic> changes(
    Booking shown,
    BookingAction action, {
    required bool technician,
    DateTime? at,
    String? note,
    int? amount,
  }) {
    final by = technician ? 'technician' : 'customer';
    final now = FieldValue.serverTimestamp();
    final clear = FieldValue.delete();
    return switch (action) {
      BookingAction.propose => {
        'proposal': {'by': by, 'at': Timestamp.fromDate(at!)},
      },
      BookingAction.acceptTime => {
        'appointmentAt': (shown.data['proposal'] as Map)['at'],
        'proposal': clear,
      },
      BookingAction.dropTime => {'proposal': clear},
      BookingAction.start => {'status': 'in_progress', 'startedAt': now},
      BookingAction.requestExtra => {
        'extra': {'amount': amount!, 'note': note!},
      },
      BookingAction.approveExtra => {
        'extras': [...shown.extras, shown.extra!],
        'extra': clear,
      },
      BookingAction.dropExtra => {'extra': clear},
      BookingAction.finish => {
        'status': 'finished',
        'finishedAt': now,
        'issue': clear,
      },
      BookingAction.confirmDone => {'status': 'completed', 'completedAt': now},
      BookingAction.reportIssue => {
        'status': 'in_progress',
        'issue': note!,
        'finishedAt': clear,
      },
      BookingAction.cancel => {
        'status': 'cancelled',
        'cancelledAt': now,
        'cancellation': {'by': by, 'reason': note!},
        'proposal': clear,
        'extra': clear,
      },
    };
  }
}
