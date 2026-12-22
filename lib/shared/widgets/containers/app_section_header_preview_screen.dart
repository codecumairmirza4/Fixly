
import 'package:material_ui/material_ui.dart';

import 'app_section_header.dart';

class AppSectionHeaderPreviewScreen extends StatelessWidget {
  const AppSectionHeaderPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Section Header'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Title Only',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),

            const AppSectionHeader(
              title: 'Popular Services',
            ),

            const SizedBox(height: 36),

            const Text(
              'Title with Subtitle',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),

            const AppSectionHeader(
              title: 'Nearby Technicians',
              subtitle: 'Professionals available in your area',
            ),

            const SizedBox(height: 36),

            const Text(
              'With Trailing Action',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),

            AppSectionHeader(
              title: 'Recent Bookings',
              subtitle: 'Track your latest service requests',
              actionText: 'See all',
              onActionPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('See all action triggered'),
                  ),
                );
              },
            ),

            const SizedBox(height: 36),

            const Text(
              'Custom Title Size',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),

            const AppSectionHeader(
              title: 'Your Services',
              subtitle: 'Manage your available services',
              titleSize: 22,
            ),
          ],
        ),
      ),
    );
  }
}
