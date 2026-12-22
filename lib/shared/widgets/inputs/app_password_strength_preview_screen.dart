
import 'package:material_ui/material_ui.dart';

import 'app_password_strength.dart';

class AppPasswordStrengthPreviewScreen
    extends StatefulWidget {
  const AppPasswordStrengthPreviewScreen({super.key});

  @override
  State<AppPasswordStrengthPreviewScreen> createState() =>
      _AppPasswordStrengthPreviewScreenState();
}

class _AppPasswordStrengthPreviewScreenState
    extends State<AppPasswordStrengthPreviewScreen> {
  final TextEditingController _weakController =
      TextEditingController(text: 'hello');

  final TextEditingController _mediumController =
      TextEditingController(text: 'Hello123');

  final TextEditingController _strongController =
      TextEditingController(text: 'Hello@12345');

  @override
  void dispose() {
    _weakController.dispose();
    _mediumController.dispose();
    _strongController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Password Strength'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weak Password',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _weakController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Try a weak password',
              ),
            ),
            const SizedBox(height: 12),
            AppPasswordStrength(
              password: _weakController.text,
            ),

            const SizedBox(height: 36),

            const Text(
              'Medium Password',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _mediumController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Try a medium password',
              ),
            ),
            const SizedBox(height: 12),
            AppPasswordStrength(
              password: _mediumController.text,
            ),

            const SizedBox(height: 36),

            const Text(
              'Strong Password',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _strongController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Try a strong password',
              ),
            ),
            const SizedBox(height: 12),
            AppPasswordStrength(
              password: _strongController.text,
            ),
          ],
        ),
      ),
    );
  }
}
