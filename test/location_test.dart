import 'package:provider/provider.dart';
import 'package:fixly/features/customer/providers/professionals.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fixly/app/theme/app_colors.dart';
import 'package:fixly/app/theme/app_theme.dart';
import 'package:fixly/features/location/customer_location.dart';
import 'package:fixly/features/location/location_picker.dart';
import 'package:fixly/features/location/service_location.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Complete isolate-backed asset loading outside widget fake time.
  setUpAll(() async {
    await OsmIndex.load();
  });
  const place = ServiceLocation(
    'Islamabad',
    area: 'E-11',
    street: 'Street 2',
    house: '4B',
    landmark: 'Park',
  );
  const point = LatLng(33.70096, 72.97280);
  const saved = ServiceLocation(
    'Islamabad',
    area: 'E-11/2',
    street: 'Street 2',
    house: '4B',
    landmark: 'Park',
    pin: point,
  );
  test('public coverage keeps cities paired and excludes private details', () {
    const cities = ['Islamabad', 'Lahore'];
    final entries = [
      place.coverage,
      const ServiceLocation(
        'Lahore',
        area: 'Gulberg',
        region: 'Punjab',
        district: 'Lahore',
      ).coverage,
    ];
    expect(saved.matchesCoverage(cities, entries), isTrue);
    expect(
      const ServiceLocation(
        'Islamabad',
        area: 'Gulberg',
      ).matchesCoverage(cities, entries),
      isFalse,
    );
    expect(
      const ServiceLocation(
        'Lahore',
        area: 'Gulberg',
        district: 'Sargodha',
      ).matchesCoverage(cities, entries),
      isFalse,
    );
    expect(
      const ServiceLocation(
        'Lahore',
        area: 'Gulberg',
        region: 'Sindh',
      ).matchesCoverage(cities, entries),
      isFalse,
    );
    expect(saved.matchesCoverage(['Islamabad'], ['E11']), isTrue);
    expect(saved.matchesCoverage(cities, ['E11']), isFalse);
    expect(
      const ServiceLocation('Islamabad').matchesCoverage(cities, ['E11']),
      isTrue,
    );
    expect(ServiceLocation.readCoverage(saved.coverage)?.street, isEmpty);
    expect(ServiceLocation.readCoverage(saved.coverage)?.pin, isNull);
    expect(saved.coverage, isNot(contains('4B')));
  });

  test(
    'changing search scope leaves the complete address private and intact',
    () async {
      final state = CustomerLocation(null);
      await state.select(saved);
      await state.select(const ServiceLocation('Lahore'));
      expect(state.current, saved);
      expect(state.discovery?.house, isEmpty);
      expect(state.discovery?.pin, isNull);
      state.changeScope(true);
      expect(state.discovery?.area, isEmpty);
      expect(state.current?.house, '4B');
      state.changeScope(false);
      expect(state.discovery?.area, saved.area);
    },
  );

  testWidgets('city alone and punctuation cannot pass address validation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LocationPicker(
          detect: () async => const ServiceLocation('Islamabad'),
        ),
      ),
    );
    await tester.tap(find.text('Use my current location'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Confirm location'));
    await tester.tap(find.text('Confirm location'));
    await tester.pumpAndSettle();
    expect(find.text('Enter an area or neighbourhood'), findsOneWidget);
    expect(find.text('Enter a street number or road name'), findsOneWidget);
    expect(find.text('Enter a house, flat or building number'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(2), ' -- ');
    await tester.pumpAndSettle();
    expect(find.text('Enter a house, flat or building number'), findsOneWidget);
    expect(
      const ServiceLocation(
        'Lahore',
        area: 'گلبرگ',
        street: '12',
        house: '4B',
      ).complete,
      isTrue,
    );
  });

  testWidgets('changing a saved street clears stale house and pin', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: LocationPicker(current: saved)),
    );
    await tester.tap(find.text(saved.label));
    await tester.pumpAndSettle();
    expect(find.text('Remove pin'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), 'Street 9');
    await tester.pumpAndSettle();
    expect(find.text('Remove pin'), findsNothing);
    expect(find.text('4B'), findsNothing);
    expect(find.text('Park'), findsNothing);
  });

  test('Islamabad subsectors inherit only their parent coverage', () {
    expect(saved.matchesArea(['E11']), isTrue);
    expect(saved.matchesArea(['E11/3']), isFalse);
    expect(saved.matchesArea(['E112']), isFalse);
    expect(place.matchesArea(['E11/2']), isFalse);
    expect(
      const ServiceLocation('Lahore', area: 'E11/2').matchesArea(['E11']),
      isFalse,
    );
  });
  test(
    'bundled map data supports sector, street and landmark lookup',
    () async {
      final matches = await searchPlaces('e11/2', region: 'Islamabad');
      expect(matches.first.label, 'E-11/2, Islamabad');
      expect(await searchPlaces('e11/2', region: 'Punjab'), isEmpty);
      final index = await OsmIndex.load();
      expect(index.centre(matches.first), isNotNull);
      final details = await AddressSuggestions.forPlace(matches.first);
      expect(details.streets, contains('Jinnah Avenue'));
      expect(details.landmarks, contains('Faisal Mosque'));
    },
  );
  test('GPS accuracy limits prefill and a house number is never inferred', () {
    final index = OsmIndex.fromRows([
      ['Islamabad', '', 'Islamabad', 'E-11/2', '3370096', '7297280'],
    ]);
    const address = Placemark(
      isoCountryCode: 'PK',
      locality: 'Islamabad',
      thoroughfare: 'Street 2',
      subThoroughfare: '8',
    );
    final precise = suggestAddress(point, index, address, accuracy: 10);
    expect(precise.street, 'Street 2');
    expect(precise.house, isEmpty);
    expect(precise.pin, point);
    expect(precise.region, 'Islamabad');
    final coarse = suggestAddress(point, index, address, accuracy: 1500);
    expect(coarse.label, 'Islamabad');
    expect(coarse.street, isEmpty);
    expect(coarse.pin, isNull);
    expect(suggestAddress(point, index, null, accuracy: 30).label, saved.label);
    expect(
      () => suggestAddress(
        point,
        index,
        const Placemark(isoCountryCode: 'US'),
        accuracy: 10,
      ),
      throwsA(LocationIssue.outside),
    );
    expect(
      () => suggestAddress(const LatLng(0, 0), index, null, accuracy: 10),
      throwsA(LocationIssue.unavailable),
    );
  });
  test('moving to a different street or distant pin drops private details', () {
    for (final next in const [
      ServiceLocation(
        'Islamabad',
        area: 'E-11/2',
        street: 'Street 3',
        pin: point,
      ),
      ServiceLocation('Islamabad', area: 'E-11/3', pin: point),
      ServiceLocation('Islamabad', pin: LatLng(33.71, 72.97)),
    ]) {
      final moved = next.refinedFrom(saved);
      expect(moved.house, isEmpty);
      expect(moved.landmark, isEmpty);
    }
    expect(ServiceLocation.decode(saved.encode())?.pin, point);
    expect(ServiceLocation.decode(place.encode())?.pin, isNull);
  });
  testWidgets(
    'rechecking GPS preserves matching details and respects user edits',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: LocationPicker(
            current: saved,
            detect: () async => const ServiceLocation(
              'Islamabad',
              area: 'E11/2',
              pin: LatLng(33.70097, 72.97280),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Use my current location'));
      await tester.pumpAndSettle();
      expect(find.text('Street 2'), findsOneWidget);
      expect(find.text('4B'), findsOneWidget);
      await tester.tap(find.text('Remove pin'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(2), '12A');
      await tester.enterText(fields.first, 'E');
      await tester.pumpAndSettle();
      expect(find.text('Street 2'), findsNothing);
      await tester.enterText(fields.first, 'E-11/2');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Show areas'));
      await tester.pumpAndSettle();
      expect(find.text('Street 2'), findsOneWidget);
      expect(find.text('12A'), findsOneWidget);
      expect(find.text('Remove pin'), findsNothing);
    },
  );
  test(
    'map review keeps the selected subsector only at its own marker',
    () async {
      final index = await OsmIndex.load();
      const sector = ServiceLocation(
        'Islamabad',
        region: 'Islamabad',
        area: 'E-11/2',
        house: '4B',
      );
      final marker = index.centre(sector, allowCityFallback: false);
      expect(marker, isNotNull);
      final native = ServiceLocation(
        'Islamabad',
        region: 'Islamabad Capital Territory',
        area: 'E-11',
        street: 'Street 70-A',
        pin: marker,
      );
      final result = native.refinedFrom(sector, areaCentre: marker);
      expect(result.area, 'E-11/2');
      expect(result.street, 'Street 70-A');
      expect(result.house, isEmpty);
      expect(
        native.refinedFrom(sector, areaCentre: const LatLng(33.71, 72.97)).area,
        'E-11',
      );
      expect(
        index.centre(
          const ServiceLocation('Islamabad', area: 'Unlisted Area'),
          allowCityFallback: false,
        ),
        isNull,
      );
    },
  );

  test('area matching handles spacing and punctuation', () {
    expect(place.matchesArea(['E11']), isTrue);
    expect(place.matchesArea(['e 11']), isTrue);
    expect(place.matchesArea(['F-10']), isFalse);
    expect(const ServiceLocation('Islamabad').matchesArea(['F-10']), isTrue);
  });
  test('offline catalogue includes towns outside the major cities', () async {
    final towns = await searchPlaces('skardu');
    expect(
      towns.any((p) => p.city == 'Skardu' && p.region == 'Gilgit-Baltistan'),
      isTrue,
    );
  });
  test(
    'legacy address migrates, switches, edits and removes per account',
    () async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({
        'fixly.serviceLocation.one': place.encode(),
      });
      final book = CustomerLocation('one');
      await book.restore();
      expect(book.current?.label, place.label);
      await book.select(saved);
      await book.select(saved);
      expect(book.addresses.length, 2);
      final restored = CustomerLocation('one');
      await restored.restore();
      expect(restored.current?.pin, point);
      await restored.select(restored.addresses.last);
      expect(restored.current?.label, place.label);
      await restored.select(saved, replacing: restored.current);
      expect(restored.addresses.length, 1);
      await restored.remove(restored.current!);
      final empty = CustomerLocation('one');
      await empty.restore();
      expect(empty.addresses, isEmpty);
    },
  );
  test('service location is restored per account', () async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await CustomerLocation('one').select(place);
    final first = CustomerLocation('one'), other = CustomerLocation('two');
    await first.restore();
    await other.restore();
    expect(first.current?.label, place.label);
    expect(first.current?.house, '4B');
    expect(first.current?.label, isNot(contains('4B')));
    expect(other.current, isNull);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });
  testWidgets('denied detection leaves manual entry available', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LocationPicker(detect: () async => throw LocationIssue.denied),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Use my current location'));
    await tester.pumpAndSettle();
    expect(find.textContaining('declined'), findsOneWidget);
    expect(find.text('Enter location manually'), findsNothing);
    expect(find.text('Punjab'), findsOneWidget);
  });
  test('index restricts results by region on each character', () {
    final index = PlaceIndex(
      'Lahore\tLahore\tPunjab\nLarkana\tLarkana\tSindh\n',
    );
    expect(index.search('L'), hasLength(2));
    expect(index.search('Lah').single.city, 'Lahore');
    expect(index.search('L', region: 'Sindh').single.city, 'Larkana');
    expect(index.search('', region: 'Punjab').single.city, 'Lahore');
    expect(
      ServiceLocation.decode('["Islamabad","E11","","Islamabad"]')?.street,
      '',
    );
  });
  testWidgets('technicians only see coverage fields', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LocationPicker(coverageOnly: true, detect: () async => place),
      ),
    );
    await tester.tap(find.text('Use my current location'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.text('Street 2'), findsNothing);
    expect(find.text('Add service location'), findsOneWidget);
  });
  testWidgets('detected location requires confirmation and allows edits', (
    tester,
  ) async {
    ServiceLocation? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.push<ServiceLocation>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LocationPicker(detect: () async => place),
                  ),
                );
              },
              child: const Text('Start'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use my current location'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.text('Islamabad'), findsOneWidget);
    await tester.tap(find.byType(TextFormField).first);
    await tester.enterText(find.byType(TextFormField).first, 'f10');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('F-10'));
    await tester.tap(find.text('F-10'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'Street 8');
    await tester.enterText(find.byType(TextFormField).at(2), '12B');
    await tester.enterText(find.byType(TextFormField).at(3), 'School');
    await tester.ensureVisible(find.text('Confirm location'));
    await tester.tap(find.text('Confirm location'));
    await tester.pumpAndSettle();
    expect(result?.label, 'F-10, Islamabad');
    expect(result?.street, 'Street 8');
    expect(result?.house, '12B');
    expect(result?.landmark, 'School');
  });

  testWidgets('saved location pre-fills editable address details', (
    tester,
  ) async {
    ServiceLocation? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.push<ServiceLocation>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LocationPicker(current: place),
                  ),
                );
              },
              child: const Text('Start'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(place.label));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    expect(tester.widget<TextFormField>(fields.at(0)).controller?.text, 'E-11');
    expect(
      tester.widget<TextFormField>(fields.at(1)).controller?.text,
      'Street 2',
    );
    expect(tester.widget<TextFormField>(fields.at(2)).controller?.text, '4B');
    expect(tester.widget<TextFormField>(fields.at(3)).controller?.text, 'Park');
    await tester.ensureVisible(find.text('Confirm location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm location'));
    await tester.pumpAndSettle();

    expect(result?.label, place.label);
    expect(result?.street, place.street);
    expect(result?.house, place.house);
    expect(result?.landmark, place.landmark);
  });

  testWidgets('location picker follows light and dark system themes', (
    tester,
  ) async {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: const LocationPicker(current: place),
        ),
      );
      await tester.pumpAndSettle();

      final scheme = mode == ThemeMode.light
          ? AppTheme.lightTheme.colorScheme
          : AppTheme.darkTheme.colorScheme;
      final background = mode == ThemeMode.light
          ? AppColors.lightBackground
          : AppColors.darkBackground;
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor,
        background,
      );
      expect(
        tester.widget<Text>(find.text(place.label)).style?.color,
        scheme.onSurface,
      );
      expect(
        tester.widget<Text>(find.text('Punjab')).style?.color,
        scheme.onSurface,
      );
      expect(find.textContaining('OpenStreetMap contributors'), findsNothing);
    }
  });

  testWidgets('an exact sector is not offered as a new city', (tester) async {
    await tester.runAsync(() => searchPlaces('E11/2'));
    await tester.pumpWidget(const MaterialApp(home: LocationPicker()));
    await tester.enterText(find.byType(TextField), 'E11/2');
    await tester.pumpAndSettle();
    expect(find.text('E-11/2, Islamabad'), findsOneWidget);
    expect(find.textContaining('Use “E11/2”'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Unlisted Village');
    await tester.pumpAndSettle();
    expect(find.textContaining('Use “Unlisted Village”'), findsOneWidget);
  });

  testWidgets('address menu opens prefilled review and a fresh picker', (
    tester,
  ) async {
    final book = CustomerLocation(null);
    await book.select(place);
    final directory = Professionals(
      () async => (
        cards: <Map<String, dynamic>>[],
        next: null,
        featured: <String>{},
        saved: <String>{},
      ),
      (_, _) async => true,
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: book),
          ChangeNotifierProvider.value(value: directory),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => chooseCustomerLocation(context),
                child: const Text('Addresses'),
              ),
            ),
          ),
        ),
      ),
    );
    Future<void> tap(String title) async {
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    await tap('Addresses');
    await tester.tap(find.byTooltip('Address options'));
    await tester.pumpAndSettle();
    await tap('Edit address');
    expect(find.text('Street 2'), findsOneWidget);
    await tester.ensureVisible(find.text('Confirm location'));
    await tap('Confirm location');
    await tap('Addresses');
    await tap('Add another address');
    expect(find.text('Provinces and regions'), findsOneWidget);
    expect(find.text(place.label), findsNothing);
  });

  testWidgets('province search has only the app bar back button', (
    tester,
  ) async {
    await tester.runAsync(() => searchPlaces('Lahore'));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => pickLocation(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Punjab'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextButton, 'Punjab'), findsNothing);
    expect(find.byType(BackButton), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Lah');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Provinces and regions'), findsOneWidget);
    expect(find.text('Lah'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('province browsing and live city search work without GPS', (
    tester,
  ) async {
    await tester.runAsync(() => searchPlaces('Lahore'));
    await tester.pumpWidget(const MaterialApp(home: LocationPicker()));
    await tester.tap(find.text('Punjab'));
    await tester.pumpAndSettle();
    expect(find.text('Lahore'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Faisalab');
    await tester.pumpAndSettle();
    expect(find.text('Faisalabad'), findsWidgets);
    expect(find.text('Mardan, Khyber Pakhtunkhwa, Pakistan'), findsNothing);
    expect(find.text('Lahore'), findsNothing);
    await tester.tap(find.text('Punjab, Pakistan').first);
    await tester.pumpAndSettle();
    expect(find.text('Address details'), findsOneWidget);
    await tester.tap(find.byTooltip('Show areas'));
    await tester.pumpAndSettle();
    expect(find.text('D Ground'), findsOneWidget);
    expect(find.text('E-11'), findsNothing);
  });
}
