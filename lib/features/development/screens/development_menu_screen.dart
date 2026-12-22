import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

class DevelopmentMenuScreen extends StatelessWidget {
  const DevelopmentMenuScreen({super.key});

  static const List<_DevelopmentRoute> _routes = [
    _DevelopmentRoute(
      title: 'Customer Dashboard',
      description: 'Open the customer home screen directly.',
      route: '/dashboard?role=customer',
      icon: Icons.home_rounded,
    ),
    _DevelopmentRoute(
      title: 'Technician Dashboard',
      description: 'Open your workspace with a technician account.',
      route: '/dashboard?role=technician',
      icon: Icons.handyman_rounded,
    ),
    _DevelopmentRoute(
      title: 'Splash Screen',
      description: 'Test the splash animation and transition.',
      route: '/',
      icon: Icons.rocket_launch_rounded,
    ),
    _DevelopmentRoute(
      title: 'Onboarding',
      description: 'Preview all six onboarding slides.',
      route: '/onboarding',
      icon: Icons.view_carousel_rounded,
    ),
    _DevelopmentRoute(
      title: 'Login',
      description: 'Test login and authentication UI.',
      route: '/login',
      icon: Icons.login_rounded,
    ),
    _DevelopmentRoute(
      title: 'Create Account',
      description: 'Test the registration screen.',
      route: '/signup',
      icon: Icons.person_add_alt_1_rounded,
    ),
    _DevelopmentRoute(
      title: 'Forgot Password',
      description: 'Test the password recovery screen.',
      route: '/forgot-password',
      icon: Icons.lock_reset_rounded,
    ),
    _DevelopmentRoute(
      title: 'Role Selection',
      description: 'Test customer and technician selection.',
      route: '/role-selection',
      icon: Icons.people_alt_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Fixly Development'),
        centerTitle: false,
        automaticallyImplyLeading: false,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF075E50),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.handyman_rounded,
                    color: Color(0xFFD6B779),
                    size: 34,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Welcome to Fixly',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Development Mode',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'DEBUG BUILD',
                      style: TextStyle(
                        color: Color(0xFFD6B779),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'SCREEN NAVIGATION',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
                color: Color(0xFF075E50),
              ),
            ),
            const SizedBox(height: 12),
            ..._routes.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: Material(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.go(item.route),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: const Color(0xFF075E50)
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              item.icon,
                              color: const Color(0xFF075E50),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.description,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 15,
                            color: colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'This menu is available only in debug builds. '
              'It does not change Firebase authentication or '
              'stored onboarding preferences.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.5,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DevelopmentRoute {
  final String title;
  final String description;
  final String route;
  final IconData icon;

  const _DevelopmentRoute({
    required this.title,
    required this.description,
    required this.route,
    required this.icon,
  });
}
