
import 'package:material_ui/material_ui.dart';

import 'app_logo.dart';

class AppLogoPreviewScreen extends StatelessWidget {
  const AppLogoPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Logo'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Logo Only',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            const Center(
              child: AppLogo(
                showWordmark: false,
              ),
            ),

            const SizedBox(height: 40),

            const Text(
              'Logo with Wordmark',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            const Center(
              child: AppLogo(),
            ),

            const SizedBox(height: 40),

            const Text(
              'Complete Brand Logo',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            const Center(
              child: AppLogo(
                size: 88,
                showTagline: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
