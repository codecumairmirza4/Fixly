
import 'package:material_ui/material_ui.dart';

import 'app_checkbox.dart';

class AppCheckboxPreviewScreen extends StatefulWidget {
  const AppCheckboxPreviewScreen({super.key});

  @override
  State<AppCheckboxPreviewScreen> createState() =>
      _AppCheckboxPreviewScreenState();
}

class _AppCheckboxPreviewScreenState
    extends State<AppCheckboxPreviewScreen> {
  bool _rememberMe = true;
  bool _agreeToTerms = false;
  bool _notifications = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Checkbox'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Default Checkbox',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            AppCheckbox(
              label: 'Remember me',
              value: _rememberMe,
              onChanged: (value) {
                setState(() {
                  _rememberMe = value;
                });
              },
            ),

            const SizedBox(height: 36),

            const Text(
              'Terms & Conditions',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            AppCheckbox(
              label: 'I agree to the Terms & Conditions',
              value: _agreeToTerms,
              onChanged: (value) {
                setState(() {
                  _agreeToTerms = value;
                });
              },
            ),

            const SizedBox(height: 36),

            const Text(
              'Notification Preferences',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            AppCheckbox(
              label: 'Enable notifications',
              value: _notifications,
              onChanged: (value) {
                setState(() {
                  _notifications = value;
                });
              },
            ),

            const SizedBox(height: 36),

            const Text(
              'Disabled State',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            const AppCheckbox(
              label: 'Unavailable option',
              value: false,
              onChanged: null,
            ),
          ],
        ),
      ),
    );
  }
}
