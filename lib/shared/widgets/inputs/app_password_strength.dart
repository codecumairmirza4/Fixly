
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

enum PasswordStrength {
  weak,
  medium,
  strong,
}

class AppPasswordStrength extends StatelessWidget {
  final String password;

  const AppPasswordStrength({
    super.key,
    required this.password,
  });

  PasswordStrength _calculateStrength() {
    int score = 0;

    if (password.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;

    if (score <= 1) return PasswordStrength.weak;
    if (score <= 3) return PasswordStrength.medium;

    return PasswordStrength.strong;
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final secondaryColor = isDark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    final strength = _calculateStrength();

    final double progress;
    final Color strengthColor;
    final String strengthLabel;

    switch (strength) {
      case PasswordStrength.weak:
        progress = 1 / 3;
        strengthColor = AppColors.error;
        strengthLabel = 'Weak';

      case PasswordStrength.medium:
        progress = 2 / 3;
        strengthColor = AppColors.warning;
        strengthLabel = 'Medium';

      case PasswordStrength.strong:
        progress = 1;
        strengthColor = AppColors.success;
        strengthLabel = 'Strong';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            backgroundColor: secondaryColor.withValues(
              alpha: 0.15,
            ),
            valueColor: AlwaysStoppedAnimation<Color>(
              strengthColor,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Password strength: $strengthLabel',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: strengthColor,
          ),
        ),
      ],
    );
  }
}
