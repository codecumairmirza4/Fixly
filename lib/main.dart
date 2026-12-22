
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'app/firebase_setup.dart';
import 'features/authentication/providers/auth_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  try {
    await setUpFirebase();

    debugPrint(
      useFirebaseEmulator
          ? 'Fixly is using the local Firebase emulators.'
          : 'Fixly Firebase initialized successfully.',
    );
  } catch (error) {
    if (useFirebaseEmulator) rethrow;
    debugPrint('Firebase initialization failed: $error');
  }

  bool hasSeenOnboarding = false;

  try {
    final preferences = await SharedPreferences.getInstance();

    hasSeenOnboarding =
        preferences.getBool('hasSeenOnboarding') ?? false;
  } catch (error) {
    debugPrint('Could not load onboarding preference: $error');
  }

  // Launch Fixly
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: FixlyApp(
        hasSeenOnboarding: hasSeenOnboarding,
      ),
    ),
  );
}
