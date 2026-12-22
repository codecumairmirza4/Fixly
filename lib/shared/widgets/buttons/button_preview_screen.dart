
import 'package:material_ui/material_ui.dart';
import 'primary_button.dart';

class ButtonPreviewScreen extends StatelessWidget {
  const ButtonPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Button Components'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Primary Button',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text('Default emerald button'),
            const SizedBox(height: 16),

            PrimaryButton(
              text: 'Continue',
              onPressed: () {},
            ),

            const SizedBox(height: 32),

            const Text(
              'With Icon',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            PrimaryButton(
              text: 'Create Account',
              icon: Icons.person_add_alt_1,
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

            PrimaryButton(
              text: 'Please Wait',
              isLoading: true,
              onPressed: () {},
            ),

            const SizedBox(height: 32),

            const Text(
              'Disabled State',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            const PrimaryButton(
              text: 'Continue',
              isEnabled: false,
              onPressed: null,
            ),
          ],
        ),
      ),
    );
  }
}
