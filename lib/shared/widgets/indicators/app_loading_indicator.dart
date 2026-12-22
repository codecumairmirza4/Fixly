
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class AppLoadingIndicator extends StatelessWidget {
  final String? message;
  final double size;
  final double strokeWidth;

  const AppLoadingIndicator({
    super.key,
    this.message,
    this.size = 32,
    this.strokeWidth = 3,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final messageColor = isDark
        ? AppColors.darkSecondaryText
        : AppColors.lightSecondaryText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          height: size,
          width: size,
          child: CircularProgressIndicator(
            strokeWidth: strokeWidth,
            valueColor: const AlwaysStoppedAnimation<Color>(
              AppColors.deepEmerald,
            ),
          ),
        ),

        if (message != null && message!.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: messageColor,
            ),
          ),
        ],
      ],
    );
  }
}
