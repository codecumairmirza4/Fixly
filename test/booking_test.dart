import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:fixly/features/bookings/booking.dart';
import 'package:fixly/features/bookings/booking_service.dart';
import 'package:fixly/features/bookings/booking_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final now = DateTime.utc(2027, 1, 1, 8);
  Timestamp at(int hours) =>
      Timestamp.fromDate(now.add(Duration(hours: hours)));
  Booking make([Map<String, dynamic> extra = const {}]) =>
      Booking('customer', 'job', {
        'technicianId': 'tech',
        'serviceId': 'home_cleaning',
        'createdAt': at(-5),
        'status': 'confirmed',
        'quote': {
          'name': 'Sana',
          'labour': 1000,
          'materials': 200,
          'inspection': 0,
          'scope': 'Kitchen',
          'duration': '2 hours',
        },
        ...extra,
      });
  Set<BookingAction> can(Booking b, {required bool technician}) =>
      b.actions(now, technician: technician);

  test('only the other side can accept a time that is still ahead', () {
    final b = make({
      'proposal': {'by': 'technician', 'at': at(3)},
    });
    expect(can(b, technician: true), isNot(contains(BookingAction.acceptTime)));
    expect(can(b, technician: false), contains(BookingAction.acceptTime));
    final late = make({
      'proposal': {'by': 'technician', 'at': at(-1)},
    });
    expect(
      can(late, technician: false),
      isNot(contains(BookingAction.acceptTime)),
    );
  });

  test('only the technician starts, close to the agreed time', () {
    expect(can(make(), technician: true), isNot(contains(BookingAction.start)));
    final early = make({'appointmentAt': at(3)});
    expect(can(early, technician: true), isNot(contains(BookingAction.start)));
    final due = make({'appointmentAt': at(1)});
    expect(can(due, technician: true), contains(BookingAction.start));
    expect(can(due, technician: false), isNot(contains(BookingAction.start)));
  });

  test('extra work is priced only after approval and blocks finishing', () {
    final pending = make({
      'status': 'in_progress',
      'extra': {'amount': 300, 'note': 'Balcony'},
    });
    expect(pending.total, 1200);
    expect(
      can(pending, technician: true),
      isNot(contains(BookingAction.finish)),
    );
    final update = BookingService.changes(
      pending,
      BookingAction.approveExtra,
      technician: false,
    );
    expect(make({'extras': update['extras']}).total, 1500);
  });

  test('completed and cancelled bookings allow no changes', () {
    for (final status in ['completed', 'cancelled']) {
      for (final technician in [true, false]) {
        expect(can(make({'status': status}), technician: technician), isEmpty);
      }
    }
    final finished = make({'status': 'finished', 'finishedAt': at(-1)});
    expect(can(finished, technician: true), isEmpty);
    final old = make({'status': 'finished', 'finishedAt': at(-24 * 8)});
    expect(can(old, technician: true), {BookingAction.confirmDone});
  });

  testWidgets('details fit a small screen with large text in both themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final actions = <BookingAction>[];
    for (final theme in [ThemeData.light(), ThemeData.dark()]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.8),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                child: BookingView(
                  booking: make({
                    'proposal': {'by': 'technician', 'at': at(3)},
                    'extras': [
                      {'amount': 300, 'note': 'Balcony'},
                    ],
                  }),
                  technician: false,
                  busy: false,
                  now: now,
                  address: const {'house': '12', 'street': 'Road 2'},
                  onAction: actions.add,
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      // 11:00 UTC is 4:00 PM in Pakistan.
      expect(find.textContaining('4:00 PM PKT'), findsWidgets);
      expect(find.text('Rs. 1,500'), findsOneWidget);
      expect(find.text('12, Road 2'), findsOneWidget);
      await tester.ensureVisible(find.text('Accept this time'));
      await tester.tap(find.text('Accept this time'));
    }
    expect(actions, [BookingAction.acceptTime, BookingAction.acceptTime]);
  });
}
