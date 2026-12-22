
import 'package:material_ui/material_ui.dart';

import 'app_loading_indicator.dart';

class AppLoadingPreviewScreen extends StatelessWidget {
  const AppLoadingPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Loading Indicator'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Default Indicator',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),

            const Center(
              child: AppLoadingIndicator(),
            ),

            const SizedBox(height: 40),

            const Text(
              'With Loading Message',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),

            const Center(
              child: AppLoadingIndicator(
                message: 'Loading your account...',
              ),
            ),

            const SizedBox(height: 40),

            const Text(
              'Large Indicator',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),

            const Center(
              child: AppLoadingIndicator(
                size: 48,
                strokeWidth: 4,
                message: 'Please wait...',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
