import 'dart:async';

import 'package:fixly/features/authentication/providers/auth_provider.dart';
import 'package:fixly/features/authentication/start_destination.dart';
import 'package:fixly/features/splash/startup_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _Auth extends ChangeNotifier implements AuthProvider {
  _Auth(this.results);
  final List<Future<String?> Function()> results;
  bool signedOut = false;
  @override
  Future<String?> restoreSession() => results.removeAt(0)();
  @override
  Future<bool> signOut() async => signedOut = true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<void> open(WidgetTester tester, _Auth auth, {bool seen = true}) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => StartupScreen(hasSeenOnboarding: seen),
        ),
        for (final path in [
          '/login',
          '/onboarding',
          '/role-selection',
          '/dashboard',
        ])
          GoRoute(path: path, builder: (_, state) => Text('${state.uri}')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    // Step through the splash, which waits between animations.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  test('role and profile completion decide the route', () {
    String route(String? role, bool done) =>
        accountRoute({'role': role, 'profileCompleted': done});
    expect(route('customer', true), '/dashboard?role=customer');
    expect(route('technician', true), '/dashboard?role=technician');
    expect(route('admin', true), '/role-selection');
    expect(route(null, false), '/role-selection');
  });

  testWidgets('a saved session skips onboarding and login', (tester) async {
    await open(
      tester,
      _Auth([() async => '/dashboard?role=customer']),
      seen: false,
    );
    expect(find.text('/dashboard?role=customer'), findsOneWidget);
  });

  testWidgets('without a session, onboarding shows only once', (tester) async {
    await open(tester, _Auth([() async => null]), seen: false);
    expect(find.text('/onboarding'), findsOneWidget);
    await open(tester, _Auth([() async => null]));
    expect(find.text('/login'), findsOneWidget);
  });

  testWidgets('a failed load keeps the session and can be retried', (
    tester,
  ) async {
    final auth = _Auth([
      () async => throw StateError('offline'),
      () async => '/dashboard?role=technician',
    ]);
    await open(tester, auth);
    expect(find.text('Couldn’t open your account'), findsOneWidget);
    expect(auth.signedOut, isFalse);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('/dashboard?role=technician'), findsOneWidget);
  });

  testWidgets('a stalled load offers another account', (tester) async {
    final auth = _Auth([() => Completer<String?>().future]);
    await open(tester, auth);
    await tester.pump(const Duration(seconds: 12));
    await tester.pump();
    await tester.tap(find.text('Use another account'));
    await tester.pumpAndSettle();
    expect(auth.signedOut, isTrue);
    expect(find.text('/login'), findsOneWidget);
  });
}
