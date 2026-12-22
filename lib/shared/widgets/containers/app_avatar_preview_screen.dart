
import 'package:material_ui/material_ui.dart';

import 'app_avatar.dart';

class AppAvatarPreviewScreen extends StatelessWidget {
  const AppAvatarPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Avatar Preview'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Initials Avatars',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 20),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                AppAvatar(name: 'Ahmed Khan', size: 64),
                AppAvatar(name: 'Usman Ali', size: 52),
                AppAvatar(name: 'Hassan', size: 44),
                AppAvatar(size: 44),
              ],
            ),

            const SizedBox(height: 36),

            Text(
              'Online Indicators',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 20),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                AppAvatar(
                  name: 'Ahmed Khan',
                  size: 64,
                  showOnlineIndicator: true,
                  isOnline: true,
                ),
                AppAvatar(
                  name: 'Usman Ali',
                  size: 64,
                  showOnlineIndicator: true,
                  isOnline: false,
                ),
              ],
            ),

            const SizedBox(height: 36),

            Text(
              'Verified Avatars',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 20),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                AppAvatar(
                  name: 'Ahmed Khan',
                  size: 64,
                  isVerified: true,
                ),
                AppAvatar(
                  name: 'Usman Ali',
                  size: 52,
                  isVerified: true,
                  showOnlineIndicator: true,
                  isOnline: true,
                ),
              ],
            ),

            const SizedBox(height: 36),

            Text(
              'Combined Indicators',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 20),
            const Center(
              child: AppAvatar(
                name: 'Hassan Raza',
                size: 88,
                showOnlineIndicator: true,
                isOnline: true,
                isVerified: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
