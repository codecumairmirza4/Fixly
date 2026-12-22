
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class AppBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;

  const AppBackButton({
    super.key,
    this.onPressed,
    this.size = 44,
    this.iconSize = 22,
  });

  void _handleBack(BuildContext context) {
    if (onPressed != null) {
      onPressed!();
      return;
    }

    if (context.canPop()) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDark
        ? AppColors.darkSurface
        : AppColors.lightSurface;

    final iconColor = isDark
        ? AppColors.darkText
        : AppColors.deepEmerald;

    final borderColor = isDark
        ? AppColors.darkSecondaryText.withValues(alpha: 0.25)
        : AppColors.lightSecondaryText.withValues(alpha: 0.2);

    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _handleBack(context),
          child: Center(
            child: Icon(
              Icons.arrow_back_rounded,
              size: iconSize,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}
