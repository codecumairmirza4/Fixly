import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/development/screens/development_menu_screen.dart';
import '../../features/technician/screens/technician_dashboard_screen.dart';
import '../../features/authentication/screens/forgot_password_screen.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/signup_screen.dart';
import '../../features/customer/screens/customer_home_screen.dart';
import '../../features/technician/screens/technician_onboarding_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/role_selection/role_selection_screen.dart';

class AppRouter {
  AppRouter._();

  static GoRouter createRouter({required bool hasSeenOnboarding}) {
    return GoRouter(
      initialLocation: kDebugMode ? '/dev' : '/',

      routes: [
        // Development Menu
        if (kDebugMode)
          GoRoute(
            path: '/dev',
            name: 'development',
            builder: (context, state) {
              return const DevelopmentMenuScreen();
            },
          ),

        // Splash Screen
        GoRoute(
          path: '/',
          name: 'splash',
          builder: (context, state) {
            return SplashScreen(
              onFinished: () {
                if (hasSeenOnboarding) {
                  context.go('/login');
                } else {
                  context.go('/onboarding');
                }
              },
            );
          },
        ),

        // Onboarding Screen
        GoRoute(
          path: '/onboarding',
          name: 'onboarding',
          builder: (context, state) {
            return OnboardingScreen(
              onFinished: () {
                context.go('/login');
              },
            );
          },
        ),

        // Login Screen
        GoRoute(
          path: '/login',
          name: 'login',
          builder: (context, state) {
            return const LoginScreen();
          },
        ),

        // Sign Up Screen
        GoRoute(
          path: '/signup',
          name: 'signup',
          builder: (context, state) {
            return const SignupScreen();
          },
        ),

        // Forgot Password Screen
        GoRoute(
          path: '/forgot-password',
          name: 'forgot-password',
          builder: (context, state) {
            return const ForgotPasswordScreen();
          },
        ),

        // Role Selection Screen
        GoRoute(
          path: '/role-selection',
          name: 'role-selection',
          builder: (context, state) {
            return const RoleSelectionScreen();
          },
        ),

        // Technician Onboarding
        GoRoute(
          path: '/technician-onboarding',
          name: 'technician-onboarding',
          builder: (context, state) {
            return const TechnicianOnboardingScreen();
          },
        ),

        // Customer and Technician Dashboards
        GoRoute(
          path: '/dashboard',
          name: 'dashboard',
          builder: (context, state) {
            final role = (state.uri.queryParameters['role'] ?? 'customer')
                .toLowerCase();

            if (role == 'customer') {
              return const CustomerHomeScreen();
            }

            if (role == 'technician' || role == 'provider') {
              return const TechnicianDashboardScreen();
            }
            return const LoginScreen();
          },
        ),
      ],
    );
  }
}
