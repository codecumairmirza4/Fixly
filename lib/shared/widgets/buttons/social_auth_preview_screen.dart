
import 'package:material_ui/material_ui.dart';

import 'social_auth_button.dart';

class SocialAuthPreviewScreen extends StatelessWidget {
  const SocialAuthPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Social Authentication'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Continue with',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose your preferred sign-in method.',
            ),
            const SizedBox(height: 28),

            SocialAuthButton(
              provider: SocialAuthProvider.google,
              onPressed: () {},
            ),
            const SizedBox(height: 14),

            SocialAuthButton(
              provider: SocialAuthProvider.apple,
              onPressed: () {},
            ),
            const SizedBox(height: 32),

            const Text(
              'Loading State',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            const SocialAuthButton(
              provider: SocialAuthProvider.google,
              isLoading: true,
              onPressed: null,
            ),
            const SizedBox(height: 24),

            const Text(
              'Disabled State',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            const SocialAuthButton(
              provider: SocialAuthProvider.apple,
              isEnabled: false,
              onPressed: null,
            ),
          ],
        ),
      ),
    );
  }
}
