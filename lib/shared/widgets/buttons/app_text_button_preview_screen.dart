
import 'package:material_ui/material_ui.dart';

import 'app_text_button.dart';

class AppTextButtonPreviewScreen extends StatelessWidget {
  const AppTextButtonPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Button'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Default Text Button',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            AppTextButton(
              text: 'Forgot Password?',
              onPressed: () {},
            ),

            const SizedBox(height: 32),

            const Text(
              'Account Navigation',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                const Text('Don\'t have an account?'),
                AppTextButton(
                  text: 'Sign Up',
                  onPressed: () {},
                ),
              ],
            ),

            const SizedBox(height: 32),

            const Text(
              'Underlined Text',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            AppTextButton(
              text: 'Terms & Conditions',
              underline: true,
              onPressed: () {},
            ),

            const SizedBox(height: 32),

            const Text(
              'Disabled State',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            const AppTextButton(
              text: 'Unavailable Action',
              onPressed: null,
            ),
          ],
        ),
      ),
    );
  }
}
