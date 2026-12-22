import 'package:fixly/features/catalogue/service_icon.dart';
import 'package:fixly/features/catalogue/service_catalogue.dart';
import 'package:fixly/features/customer/providers/professionals.dart';
import 'package:fixly/features/customer/screens/customer_explore_screen.dart';
import 'package:fixly/features/location/customer_location.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('every product icon renders in both themes', (tester) async {
    for (final theme in [ThemeData.light(), ThemeData.dark()]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Wrap(
              children: [
                for (final item in CatalogueService.values)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: ServiceIcon(item),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(ServiceIcon),
        findsNWidgets(CatalogueService.values.length),
      );
      expect(tester.takeException(), isNull);
    }
  });
  test('catalogue has unique identifiers and preserves technician labels', () {
    expect(
      CatalogueService.values.map((s) => s.id).toSet(),
      hasLength(CatalogueService.values.length),
    );
    for (final service in CatalogueService.values) {
      expect(service.offeredBy([service.name]), isTrue);
      expect(service.offeredBy([service.id]), isTrue);
    }
    for (final group in ServiceGroup.values) {
      expect(
        CatalogueService.values.where((s) => s.group == group).length,
        greaterThanOrEqualTo(4),
      );
    }
    for (final item in [
      CatalogueService.fridge,
      CatalogueService.oven,
      CatalogueService.washer,
    ]) {
      expect(item.group, ServiceGroup.appliances);
    }
    for (final item in [
      CatalogueService.mobile,
      CatalogueService.laptop,
      CatalogueService.computer,
      CatalogueService.tablet,
    ]) {
      expect(item.group, ServiceGroup.electronics);
    }
    expect(CatalogueService.wiring.group, ServiceGroup.electrical);
    expect(CatalogueService.ac.group, ServiceGroup.appliances);
    expect(CatalogueService.ac.matches('AC repair'), isTrue);
    expect(CatalogueService.plumbing.offeredBy(['Plumbing Repair']), isTrue);
  });
  testWidgets(
    'Home selection opens filtered Explore and supports name search',
    (tester) async {
      final directory = Professionals(
        () async => (
          cards: <Map<String, dynamic>>[
            {
              'userId': 'one',
              'fullName': 'Test One',
              'serviceCategories': ['AC Service'],
            },
            {
              'userId': 'two',
              'fullName': 'Test Two',
              'serviceCategories': ['Appliance Repair'],
            },
          ],
          next: null,
          featured: {'one', 'two'},
          saved: <String>{},
        ),
        (_, _) async => true,
      );
      await directory.refresh();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: directory),
            ChangeNotifierProvider(create: (_) => CustomerLocation(null)),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: const CustomerExploreScreen(
              initialGroup: ServiceGroup.appliances,
              initialService: CatalogueService.ac,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Test One'), findsOneWidget);
      expect(find.text('Test Two'), findsNothing);
      await tester.enterText(find.byType(TextField), 'two');
      await tester.pumpAndSettle();
      expect(find.text('Test Two'), findsNothing);
      expect(find.text('Test One'), findsNothing);
      await tester.enterText(find.byType(TextField), 'one');
      await tester.pumpAndSettle();
      expect(find.text('Test One'), findsOneWidget);
      Future<void> tap(String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await tap('All services');
      expect(find.byType(ActionChip), findsNothing);
      expect(find.text('Test One'), findsNothing);
      expect(find.text('Professionals'), findsNothing);
      await tap('Electrical Appliances');
      expect(
        find.byType(ActionChip),
        findsNWidgets(ServiceGroup.values.length - 1),
      );
      expect(
        find.widgetWithText(ActionChip, 'Electrical Appliances'),
        findsNothing,
      );
      expect(find.text('Test One'), findsNothing);
      await tap('AC Service');
      expect(find.text('Test One'), findsOneWidget);
      expect(find.text('Test Two'), findsNothing);
      await tap('Cleaning');
      expect(find.text('Test One'), findsNothing);
      expect(find.text('Home Cleaning'), findsOneWidget);
    },
  );
}
