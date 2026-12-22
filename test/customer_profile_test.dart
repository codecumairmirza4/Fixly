import 'package:fixly/features/customer/screens/customer_bookings_screen.dart';
import 'package:fixly/features/location/customer_location.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:fixly/features/authentication/providers/auth_provider.dart';
import 'package:fixly/features/customer/screens/customer_profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _TestAuth extends ChangeNotifier implements AuthProvider {
  @override
  User? get currentUser => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'bookings has no invented jobs and opens Explore on compact screens',
    (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var taps = 0;
      for (final theme in [ThemeData.light(), ThemeData.dark()]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
              child: CustomerBookingsScreen(onExplore: () => taps++),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No bookings yet'), findsOneWidget);
        expect(find.textContaining('Rs.'), findsNothing);
        await tester.ensureVisible(find.text('Explore services'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Explore services'));
        expect(tester.takeException(), isNull);
      }
      expect(taps, 2);
    },
  );

  testWidgets(
    'profile load failure shows retry instead of a blank editable form',
    (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _TestAuth(),
          child: ChangeNotifierProvider(
            create: (_) => CustomerLocation('test'),
            child: MaterialApp(
              theme: ThemeData.dark(),
              home: const CustomerProfileScreen(),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Personal Information'));
      await tester.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t load your profile'), findsOneWidget);
    },
  );

  testWidgets('profile menu tiles render and respond to taps', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _TestAuth(),
        child: ChangeNotifierProvider(
          create: (_) => CustomerLocation('test'),
          child: const MaterialApp(home: CustomerProfileScreen()),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final help = find.text('Help & Support');
    await tester.ensureVisible(help);
    await tester.tap(help);
    await tester.pumpAndSettle();
    await tester.tap(find.text('How do I change my address?'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Addresses are saved on this device.'),
      findsOneWidget,
    );
  });
}
