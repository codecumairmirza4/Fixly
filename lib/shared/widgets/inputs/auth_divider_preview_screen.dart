
import 'package:material_ui/material_ui.dart';

import 'auth_divider.dart';

class AuthDividerPreviewScreen extends StatelessWidget {
  const AuthDividerPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Auth Divider'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Default Divider',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const AuthDivider(),

            const Text(
              'Custom Text',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const AuthDivider(
              text: 'OR CONTINUE WITH',
            ),

            const Text(
              'Compact Divider',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const AuthDivider(
              verticalPadding: 12,
            ),
          ],
        ),
      ),
    );
  }
}
