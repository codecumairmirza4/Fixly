
import 'package:material_ui/material_ui.dart';
import 'app_back_button.dart';

class AppBackButtonPreviewScreen extends StatelessWidget {
  const AppBackButtonPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Back Button'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Default Back Button',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),

            const AppBackButton(),

            const SizedBox(height: 40),

            const Text(
              'Custom Size',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),

            const AppBackButton(
              size: 52,
              iconSize: 25,
            ),

            const SizedBox(height: 40),

            const Text(
              'Custom Back Action',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),

            AppBackButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Custom back action triggered'),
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
