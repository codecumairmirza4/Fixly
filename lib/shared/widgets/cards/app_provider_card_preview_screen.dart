
import 'package:material_ui/material_ui.dart';

import 'app_provider_card.dart';

class AppProviderCardPreviewScreen extends StatelessWidget {
  const AppProviderCardPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Provider Cards'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Available Professionals',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Find the right professional for your needs.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 22),

            AppProviderCard(
              name: 'Ahmed Khan',
              profession: 'Professional Plumber',
              rating: 4.9,
              reviewCount: 128,
              location: 'Faisalabad',
              startingPrice: 'Rs. 1,500',
              isVerified: true,
              onTap: () {},
            ),

            const SizedBox(height: 16),

            AppProviderCard(
              name: 'Usman Ali',
              profession: 'Electrician',
              rating: 4.7,
              reviewCount: 86,
              location: 'D Ground',
              startingPrice: 'Rs. 1,000',
              onTap: () {},
            ),

            const SizedBox(height: 16),

            AppProviderCard(
              name: 'Hassan Raza',
              profession: 'Home Cleaning Specialist',
              rating: 4.8,
              reviewCount: 54,
              location: 'People Colony',
              isVerified: true,
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }
}
