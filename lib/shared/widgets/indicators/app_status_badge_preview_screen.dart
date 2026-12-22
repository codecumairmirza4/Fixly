
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import 'app_status_badge.dart';

class AppStatusBadgePreviewScreen extends StatelessWidget {
  const AppStatusBadgePreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Status Badges'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Booking Status',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 10,
              runSpacing: 12,
              children: [
                AppStatusBadge(
                  label: 'Pending',
                  color: AppColors.warning,
                  icon: Icons.schedule_rounded,
                ),
                AppStatusBadge(
                  label: 'Confirmed',
                  color: AppColors.deepEmerald,
                  icon: Icons.check_circle_outline_rounded,
                ),
                AppStatusBadge(
                  label: 'In Progress',
                  color: AppColors.oceanTeal,
                  icon: Icons.handyman_outlined,
                ),
                AppStatusBadge(
                  label: 'Completed',
                  color: AppColors.success,
                  icon: Icons.check_circle_rounded,
                ),
                AppStatusBadge(
                  label: 'Cancelled',
                  color: AppColors.error,
                  icon: Icons.cancel_outlined,
                ),
              ],
            ),
            const SizedBox(height: 32),

            Text(
              'Without Icons',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 10,
              runSpacing: 12,
              children: [
                AppStatusBadge(
                  label: 'Available',
                  color: AppColors.success,
                ),
                AppStatusBadge(
                  label: 'Unavailable',
                  color: AppColors.error,
                ),
                AppStatusBadge(
                  label: 'Under Review',
                  color: AppColors.warning,
                ),
              ],
            ),
            const SizedBox(height: 32),

            Text(
              'Custom Size',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 16),
            const AppStatusBadge(
              label: 'Verified Provider',
              color: AppColors.deepEmerald,
              icon: Icons.verified_rounded,
              fontSize: 14,
            ),
          ],
        ),
      ),
    );
  }
}
