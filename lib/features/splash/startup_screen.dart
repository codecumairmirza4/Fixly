import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../shared/widgets/containers/app_empty_state.dart';
import '../../shared/widgets/indicators/app_loading_indicator.dart';
import '../authentication/providers/auth_provider.dart';
import 'splash_screen.dart';

/// Shows the splash while restoring the saved session.
class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key, required this.hasSeenOnboarding});
  final bool hasSeenOnboarding;

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  late Future<String?> session = _restore();
  bool splashDone = false, failed = false;

  // Errors are kept as a value because the splash is still playing.
  Future<String?> _restore() async {
    try {
      final route = await context.read<AuthProvider>().restoreSession().timeout(
        const Duration(seconds: 12),
      );
      return route ?? (widget.hasSeenOnboarding ? '/login' : '/onboarding');
    } catch (_) {
      return null;
    }
  }

  Future<void> _open() async {
    setState(() {
      splashDone = true;
      failed = false;
    });
    final route = await session;
    if (!mounted) return;
    if (route == null) {
      setState(() => failed = true);
    } else {
      context.go(route);
    }
  }

  void _retry() {
    session = _restore();
    _open();
  }

  Future<void> _signOut() async {
    if (await context.read<AuthProvider>().signOut() && mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!splashDone) return SplashScreen(onFinished: _open);
    if (!failed) {
      return const Scaffold(body: Center(child: AppLoadingIndicator()));
    }
    return Scaffold(
      body: SafeArea(
        child: AppEmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Couldn’t open your account',
          description:
              'You’re still signed in. Check your connection and try again.',
          actionLabel: 'Try again',
          onActionPressed: _retry,
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: TextButton(
            onPressed: _signOut,
            child: const Text('Use another account'),
          ),
        ),
      ),
    );
  }
}
