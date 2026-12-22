
import 'package:material_ui/material_ui.dart';

import 'app_empty_state.dart';

class AppEmptyStatePreviewScreen extends StatelessWidget {
  const AppEmptyStatePreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Empty State Preview'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 24,
        ),
        child: Column(
          children: [
            AppEmptyState(
              title: 'No Bookings Yet',
              description:
                  'Your service bookings will appear here once you book a professional.',
              icon: Icons.calendar_month_outlined,
            ),

            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 32),

            AppEmptyState(
              title: 'No Providers Found',
              description:
                  'We could not find any professionals in this category. Try another service.',
              icon: Icons.person_search_outlined,
              actionLabel: 'Explore Services',
              onActionPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Explore Services tapped'),
                  ),
                );
              },
            ),

            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 32),

            AppEmptyState(
              title: 'No Notifications',
              description:
                  'You are all caught up! New updates will appear here.',
              icon: Icons.notifications_none_rounded,
            ),
          ],
        ),
      ),
    );
  }
}
