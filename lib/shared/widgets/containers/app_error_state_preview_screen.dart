
import 'package:material_ui/material_ui.dart';

import 'app_error_state.dart';

class AppErrorStatePreviewScreen extends StatelessWidget {
  const AppErrorStatePreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Error State Preview'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 24,
        ),
        child: Column(
          children: [
            AppErrorState(
              title: 'Something Went Wrong',
              description:
                  'We could not complete your request. Please try again.',
              icon: Icons.error_outline_rounded,
              onRetry: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Retry button tapped'),
                  ),
                );
              },
            ),

            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 32),

            AppErrorState(
              title: 'No Internet Connection',
              description:
                  'Please check your internet connection and try again.',
              icon: Icons.wifi_off_rounded,
              onRetry: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Checking connection...'),
                  ),
                );
              },
            ),

            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 32),

            const AppErrorState(
              title: 'Unable to Load Data',
              description:
                  'We could not load the information right now. Please come back later.',
              icon: Icons.cloud_off_outlined,
              actionLabel: null,
            ),
          ],
        ),
      ),
    );
  }
}
