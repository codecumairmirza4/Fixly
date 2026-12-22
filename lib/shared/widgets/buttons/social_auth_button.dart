import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/theme/app_colors.dart';

enum SocialAuthProvider { google, apple }

class SocialAuthButton extends StatelessWidget {
  final SocialAuthProvider provider;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isEnabled;
  final double height;
  final double width;

  const SocialAuthButton({
    super.key,
    required this.provider,
    required this.onPressed,
    this.isLoading = false,
    this.isEnabled = true,
    this.height = 54,
    this.width = 54,
  });

  Widget _buildProviderIcon(Color iconColor) {
    switch (provider) {
      case SocialAuthProvider.google:
        return SvgPicture.asset(
          'assets/icons/google_logo.svg',
          width: 25,
          height: 25,
        );

      case SocialAuthProvider.apple:
        return Text(
          '',
          style: TextStyle(
            fontSize: 29,
            color: iconColor,
            fontWeight: FontWeight.w500,
          ),
        );
    }
  }

  String get _tooltip {
    switch (provider) {
      case SocialAuthProvider.google:
        return 'Continue with Google';

      case SocialAuthProvider.apple:
        return 'Continue with Apple';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final iconColor = isDark ? AppColors.darkText : AppColors.lightText;

    final borderColor = isDark
        ? AppColors.darkSecondaryText.withValues(alpha: 0.3)
        : AppColors.lightSecondaryText.withValues(alpha: 0.25);

    final isButtonEnabled = isEnabled && !isLoading;

    return Tooltip(
      message: _tooltip,
      child: SizedBox(
        width: width,
        height: height,
        child: OutlinedButton(
          onPressed: isButtonEnabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            backgroundColor: isDark
                ? AppColors.darkSurface
                : AppColors.lightSurface,
            foregroundColor: iconColor,
            disabledForegroundColor: iconColor.withValues(alpha: 0.5),
            side: BorderSide(color: borderColor),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: EdgeInsets.zero,
          ),
          child: isLoading
              ? SizedBox(
                  height: 19,
                  width: 19,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.deepEmerald,
                    ),
                  ),
                )
              : _buildProviderIcon(iconColor),
        ),
      ),
    );
  }
}
