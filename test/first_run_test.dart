import 'package:fixly/app/app.dart';
import 'package:fixly/features/authentication/providers/auth_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SignedOut extends ChangeNotifier implements AuthProvider {
  @override
  bool get isLoading => false;
  @override
  Future<String?> restoreSession() async => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('first run goes splash, onboarding, login, sign-up', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Future<void> play() async {
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _SignedOut(),
        child: const FixlyApp(hasSeenOnboarding: false),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Every Repair. One Place.'), findsOneWidget);
    await play();
    await tester.tap(find.text('Skip'));
    await play();
    expect(find.text('Sign in to Fixly'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('hasSeenOnboarding'), isTrue);
    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await play();
    expect(find.text('Sign in to Fixly'), findsNothing);
  });
}
