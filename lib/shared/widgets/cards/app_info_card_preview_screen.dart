
import 'package:material_ui/material_ui.dart';

import 'app_info_card.dart';

class AppInfoCardPreviewScreen extends StatelessWidget {
  const AppInfoCardPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Information Card'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Basic Information Card',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),

            const AppInfoCard(
              title: 'Service Information',
              description:
                  'View details about your requested repair service.',
            ),

            const SizedBox(height: 32),

            const Text(
              'With Leading Icon',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),

            const AppInfoCard(
              icon: Icons.build_outlined,
              title: 'Home Repair',
              description:
                  'Professional repair services for your home.',
            ),

            const SizedBox(height: 32),

            const Text(
              'With Trailing Action',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),

            AppInfoCard(
              icon: Icons.location_on_outlined,
              title: 'Service Location',
              description: 'Faisalabad, Pakistan',
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
              ),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Location card tapped'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
