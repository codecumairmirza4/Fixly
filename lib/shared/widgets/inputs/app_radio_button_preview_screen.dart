
import 'package:material_ui/material_ui.dart';

import 'app_radio_button.dart';

class AppRadioButtonPreviewScreen extends StatefulWidget {
  const AppRadioButtonPreviewScreen({super.key});

  @override
  State<AppRadioButtonPreviewScreen> createState() =>
      _AppRadioButtonPreviewScreenState();
}

class _AppRadioButtonPreviewScreenState
    extends State<AppRadioButtonPreviewScreen> {
  String _selectedRole = 'customer';
  String _selectedPreference = 'email';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Radio Button'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Role Selection',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            AppRadioButton<String>(
              value: 'customer',
              groupValue: _selectedRole,
              label: 'Customer',
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedRole = value;
                  });
                }
              },
            ),

            AppRadioButton<String>(
              value: 'technician',
              groupValue: _selectedRole,
              label: 'Technician',
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedRole = value;
                  });
                }
              },
            ),

            const SizedBox(height: 36),

            const Text(
              'Notification Preference',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            AppRadioButton<String>(
              value: 'email',
              groupValue: _selectedPreference,
              label: 'Email',
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedPreference = value;
                  });
                }
              },
            ),

            AppRadioButton<String>(
              value: 'sms',
              groupValue: _selectedPreference,
              label: 'SMS',
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedPreference = value;
                  });
                }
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

            const AppRadioButton<String>(
              value: 'disabled',
              groupValue: 'other',
              label: 'Unavailable option',
              onChanged: null,
            ),
          ],
        ),
      ),
    );
  }
}
