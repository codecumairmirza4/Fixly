
import 'package:material_ui/material_ui.dart';

import 'app_service_card.dart';

class AppServiceCardPreviewScreen extends StatelessWidget {
  const AppServiceCardPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Service Cards'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Available Services',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose a service for your repair needs.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.12,
              children: [
                AppServiceCard(
                  title: 'Plumbing',
                  subtitle: 'Pipe & water repairs',
                  icon: Icons.plumbing_outlined,
                  onTap: () {},
                ),
                AppServiceCard(
                  title: 'Electrical',
                  subtitle: 'Wiring & appliances',
                  icon: Icons.electrical_services_outlined,
                  onTap: () {},
                ),
                AppServiceCard(
                  title: 'Cleaning',
                  subtitle: 'Home cleaning',
                  icon: Icons.cleaning_services_outlined,
                  onTap: () {},
                ),
                AppServiceCard(
                  title: 'Painting',
                  subtitle: 'Wall & home painting',
                  icon: Icons.format_paint_outlined,
                  onTap: () {},
                ),
                AppServiceCard(
                  title: 'Carpentry',
                  subtitle: 'Furniture repairs',
                  icon: Icons.handyman_outlined,
                  onTap: () {},
                ),
                AppServiceCard(
                  title: 'Selected',
                  subtitle: 'Selected category',
                  icon: Icons.build_outlined,
                  isSelected: true,
                  onTap: () {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
