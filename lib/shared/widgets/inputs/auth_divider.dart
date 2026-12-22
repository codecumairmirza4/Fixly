
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class AuthDivider extends StatelessWidget {
  final String text;
  final double verticalPadding;

  const AuthDivider({
    super.key,
    this.text = 'OR',
    this.verticalPadding = 24,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final dividerColor = isDark
        ? AppColors.darkSecondaryText.withValues(alpha: 0.25)
        : AppColors.lightSecondaryText.withValues(alpha: 0.25);

    final textColor = isDark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: verticalPadding,
      ),
      child: Row(
        children: [
          Expanded(
            child: Divider(
              color: dividerColor,
              thickness: 1,
              height: 1,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
                color: textColor,
              ),
            ),
          ),
          Expanded(
            child: Divider(
              color: dividerColor,
              thickness: 1,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
