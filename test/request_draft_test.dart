import 'package:fixly/features/requests/request_record.dart';
import 'package:fixly/features/requests/request_draft_screen.dart';
import 'package:fixly/features/location/customer_location.dart';
import 'package:fixly/features/authentication/providers/auth_provider.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:provider/provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fixly/features/requests/request_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:fixly/features/requests/request_draft.dart';
import 'package:fixly/features/location/service_location.dart';
import 'package:fixly/features/catalogue/service_catalogue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class _User implements User {
  @override
  String get uid => 'owner';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends ChangeNotifier implements AuthProvider {
  @override
  User get currentUser => _User();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const place = ServiceLocation(
    'Islamabad',
    area: 'E11',
    street: 'Street 2',
    house: '15',
  );
  final when = DateTime.utc(2027, 1, 1, 15);
  test('draft validates work, address and preference', () {
    expect(const RequestDraft(details: ' ').error(when), isNotNull);
    expect(
      const RequestDraft(
        details: 'Repair',
        address: ServiceLocation('Islamabad'),
      ).error(when),
      isNotNull,
    );
    expect(
      RequestDraft(
        details: 'Repair',
        address: place,
        preferred: when,
      ).error(when),
      isNotNull,
    );
    expect(
      const RequestDraft(details: 'Repair', address: place).error(when),
      isNull,
    );
  });
  test('draft stays scoped to the customer and selected service', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = DraftStore('a', CatalogueService.cleaning);
    await store.save(
      RequestDraft(details: 'Clean', address: place, preferred: when),
    );
    final restored = await DraftStore('a', CatalogueService.cleaning).load();
    expect(restored!.address!.encode(), place.encode());
    expect(restored.details, 'Clean');
    expect(restored.preferred, when);
    expect(await DraftStore('b', CatalogueService.cleaning).load(), isNull);
    expect(await DraftStore('a', CatalogueService.ac).load(), isNull);
  });

  test('submission separates the exact address and converts Pakistan time', () {
    final data = RequestService.payload(
      CatalogueService.cleaning,
      RequestDraft(details: 'Clean', address: place, preferred: when),
    );
    expect(
      data.listing['preferredAt'],
      Timestamp.fromDate(DateTime.utc(2027, 1, 1, 10)),
    );
    expect(
      data.listing.keys,
      unorderedEquals([
        'serviceId',
        'details',
        'city',
        'area',
        'region',
        'district',
        'preferredAt',
      ]),
    );
    expect(data.address['house'], '15');
    expect(data.address['street'], 'Street 2');
  });
  test(
    'retry keeps submission reference and only clears the submitted draft',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final store = DraftStore('x', CatalogueService.cleaning);
      await store.save(
        const RequestDraft(details: 'Clean', address: place, requestId: 'abc'),
      );
      await store.clearSubmitted('other');
      expect((await store.load())!.requestId, 'abc');
      await store.clearSubmitted('abc');
      expect(await store.load(), isNull);
    },
  );

  testWidgets('review keeps the draft editable until explicit submission', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = DraftStore('owner', CatalogueService.cleaning);
    await store.save(
      const RequestDraft(details: 'Kitchen cleaning', address: place),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth()),
          ChangeNotifierProvider(create: (_) => CustomerLocation(null)),
        ],
        child: const MaterialApp(
          home: RequestDraftScreen(CatalogueService.cleaning, 'owner'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Review request');
    expect(find.text('Private address'), findsOneWidget);
    expect(find.text('Submit request'), findsOneWidget);
    await tap('Edit details');
    expect(find.text('Kitchen cleaning'), findsOneWidget);
    expect((await store.load())!.requestId, isNull);
  });

  test('discovery checks service, neighbourhood, PK hours and days off', () {
    final profile = <String, dynamic>{
      'serviceCategories': ['Home Cleaning'],
      'cities': ['Islamabad'],
      'serviceAreas': [place.coverage],
      'availability': {
        'workingDays': ['Monday'],
        'startTime': '9 AM',
        'endTime': '5 PM',
      },
    };
    final start = DateTime.utc(2027, 1, 4, 4);
    final fields = <String, dynamic>{
      ...RequestService.payload(
        CatalogueService.cleaning,
        const RequestDraft(details: 'Work', address: place),
      ).listing,
      'preferredAt': Timestamp.fromDate(start),
      'expiresAt': Timestamp.fromDate(start),
    };
    final record = RequestRecord('x', fields);
    expect(record.matches(profile), isTrue);
    expect(
      record.matches({
        ...profile,
        'serviceCategories': ['Plumbing'],
      }),
      isFalse,
    );
    expect(
      record.matches({
        ...profile,
        'serviceAreas': ['F8'],
      }),
      isFalse,
    );
    expect(
      record.matches({
        ...profile,
        'availability': {
          ...profile['availability'],
          'exceptions': {'2027-01-04': 'closed'},
        },
      }),
      isFalse,
    );
    fields['preferredAt'] = Timestamp.fromDate(
      start.add(const Duration(hours: 8)),
    );
    expect(record.matches(profile), isFalse);
    fields['preferredAt'] = null;
    expect(record.matches(profile), isTrue);
    expect(record.status(start), 'Expired');
    fields['status'] = 'cancelled';
    expect(record.status(start), 'Cancelled');
  });
  test('older requests remain private and expire at the earlier deadline', () {
    final start = DateTime.utc(2027, 1, 1);
    final record = RequestRecord('old', {
      'createdAt': Timestamp.fromDate(start),
    });
    expect(record.status(start), 'Private');
    expect(record.status(start.add(const Duration(days: 7))), 'Expired');
    expect(
      RequestRecord.deadline(start, start.add(const Duration(days: 1))),
      start.add(const Duration(days: 1)),
    );
  });
}
