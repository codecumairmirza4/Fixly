
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../authentication/providers/auth_provider.dart';
import 'technician_personal_info_screen.dart';
import 'technician_professional_info_screen.dart';
import 'technician_services_screen.dart';
import 'technician_service_area_screen.dart';

class TechnicianOnboardingScreen extends StatefulWidget {
  const TechnicianOnboardingScreen({super.key});

  @override
  State<TechnicianOnboardingScreen> createState() =>
      _TechnicianOnboardingScreenState();
}

class _TechnicianOnboardingScreenState
    extends State<TechnicianOnboardingScreen> {
  final GlobalKey<NavigatorState> _navigatorKey =
      GlobalKey<NavigatorState>();

  final Map<String, String> _personalInfo = {};
  final Map<String, String> _professionalInfo = {};
  final List<String> _serviceCategories = [];
  final Map<String, dynamic> _serviceAreaInfo = {};

  bool _isSaving = false;

  Route<dynamic> _buildRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/personal':
        return MaterialPageRoute(
          builder: (_) => TechnicianPersonalInfoScreen(
            onContinue: (data) {
              _personalInfo
                ..clear()
                ..addAll(data);

              _navigatorKey.currentState!.pushNamed('/professional');
            },
          ),
        );

      case '/professional':
        return MaterialPageRoute(
          builder: (_) => TechnicianProfessionalInfoScreen(
            onContinue: (data) {
              _professionalInfo
                ..clear()
                ..addAll(data);

              _navigatorKey.currentState!.pushNamed('/services');
            },
          ),
        );

      case '/services':
        return MaterialPageRoute(
          builder: (_) => TechnicianServicesScreen(
            onContinue: (data) {
              _serviceCategories
                ..clear()
                ..addAll(data);

              _navigatorKey.currentState!.pushNamed('/service-area');
            },
          ),
        );

      case '/service-area':
        return MaterialPageRoute(
          builder: (_) => TechnicianServiceAreaScreen(
            onContinue: (data) {
              _serviceAreaInfo
                ..clear()
                ..addAll(data);

              _finishOnboarding();
            },
          ),
        );

      default:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Text('Onboarding page not found.'),
            ),
          ),
        );
    }
  }

  Future<void> _finishOnboarding() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    final authProvider = context.read<AuthProvider>();

    try {
      final profileSaved = await authProvider.saveTechnicianProfile(
        fullName: _personalInfo['fullName'] ?? '',
        phoneNumber: _personalInfo['phoneNumber'] ?? '',
        bio: _professionalInfo['bio'] ?? '',
        experienceRange:
            _professionalInfo['experienceRange'] ?? '',
        serviceCategories: _serviceCategories,
        cities: List<String>.from(
          _serviceAreaInfo['cities'] ?? [],
        ),
        serviceAreas: List<String>.from(
          _serviceAreaInfo['serviceAreas'] ?? [],
        ),
        workingDays: List<String>.from(
          _serviceAreaInfo['workingDays'] ?? [],
        ),
        startTime: _serviceAreaInfo['startTime'] ?? '',
        endTime: _serviceAreaInfo['endTime'] ?? '',
      );

      if (!profileSaved) {
        throw Exception(
          authProvider.errorMessage ??
              'Unable to save your professional profile.',
        );
      }

      final completed =
          await authProvider.completeTechnicianOnboarding();

      if (!completed) {
        throw Exception(
          authProvider.errorMessage ??
              'Unable to complete technician onboarding.',
        );
      }

      if (!mounted) return;

      context.go('/dashboard?role=provider');
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Navigator(
          key: _navigatorKey,
          initialRoute: '/personal',
          onGenerateRoute: _buildRoute,
        ),
        if (_isSaving)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.35),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
          ),
      ],
    );
  }
}
