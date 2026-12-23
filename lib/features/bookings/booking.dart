import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import '../catalogue/service_catalogue.dart';
import '../quotations/quotation.dart';

/// Every change a booking allows. Firestore rules enforce the same conditions.
enum BookingAction {
  propose,
  acceptTime,
  dropTime,
  start,
  requestExtra,
  approveExtra,
  dropExtra,
  finish,
  confirmDone,
  reportIssue,
  cancel,
}

class Booking {
  const Booking(this.owner, this.request, this.data);
  final String owner, request;
  final Map<String, dynamic> data;

  static const startWindow = Duration(hours: 2);
  static const closeAfter = Duration(days: 7);

  String get status => data['status'];
  String get technicianName => quote.data['name'];
  Quotation get quote => Quotation(
    data['technicianId'],
    Map<String, dynamic>.from(data['quote'] as Map),
  );
  CatalogueService get service =>
      CatalogueService.values.firstWhere((s) => s.id == data['serviceId']);

  DateTime? time(String key) => (data[key] as Timestamp?)?.toDate().toUtc();
  DateTime? get appointment => time('appointmentAt');

  Map? get _proposal => data['proposal'] as Map?;
  DateTime? get proposedTime =>
      (_proposal?['at'] as Timestamp?)?.toDate().toUtc();
  bool proposedBy({required bool technician}) =>
      _proposal?['by'] == _role(technician);

  Map? get extra => data['extra'] as Map?;
  List<Map> get extras => (data['extras'] as List? ?? []).cast<Map>();
  Map? get cancellation => data['cancellation'] as Map?;
  int get total =>
      extras.fold(quote.total, (sum, item) => sum + (item['amount'] as int));

  bool get active => status != 'completed' && status != 'cancelled';
  String get label => switch (status) {
    'confirmed' => appointment == null ? 'Needs a time' : 'Scheduled',
    'in_progress' => 'In progress',
    'finished' => 'Awaiting confirmation',
    'completed' => 'Completed',
    _ => 'Cancelled',
  };

  static String _role(bool technician) =>
      technician ? 'technician' : 'customer';

  Set<BookingAction> actions(DateTime now, {required bool technician}) {
    final proposed = proposedTime;
    final appointed = appointment;
    return switch (status) {
      'confirmed' => {
        BookingAction.propose,
        BookingAction.cancel,
        if (proposed != null) BookingAction.dropTime,
        if (proposed != null &&
            !proposedBy(technician: technician) &&
            proposed.isAfter(now))
          BookingAction.acceptTime,
        if (technician &&
            proposed == null &&
            appointed != null &&
            now.isAfter(appointed.subtract(startWindow)))
          BookingAction.start,
      },
      'in_progress' => {
        BookingAction.cancel,
        if (extra != null) BookingAction.dropExtra,
        if (!technician && extra != null) BookingAction.approveExtra,
        if (technician && extra == null) ...{
          BookingAction.finish,
          if (extras.length < 10) BookingAction.requestExtra,
        },
      },
      'finished' => {
        if (!technician) ...{
          BookingAction.confirmDone,
          BookingAction.reportIssue,
        } else if (now.isAfter(time('finishedAt')!.add(closeAfter)))
          BookingAction.confirmDone,
      },
      _ => {},
    };
  }
}
