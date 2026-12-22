
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final bool showTagline;
  final MainAxisAlignment alignment;

  const AppLogo({
    super.key,
    this.size = 72,
    this.showWordmark = true,
    this.showTagline = false,
    this.alignment = MainAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final textColor =
        isDark ? AppColors.darkText : AppColors.lightText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: alignment,
      children: [
        Container(
          height: size,
          width: size,
          decoration: BoxDecoration(
            color: AppColors.deepEmerald,
            borderRadius: BorderRadius.circular(size * 0.25),
          ),
          padding: EdgeInsets.all(size * 0.18),
          child: Image.asset(
            'assets/images/fixly_tools_white.png',
            fit: BoxFit.contain,
          ),
        ),

        if (showWordmark) ...[
          const SizedBox(height: 12),
          Text(
            'Fixly',
            style: TextStyle(
              fontSize: size * 0.38,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: textColor,
            ),
          ),
        ],

        if (showTagline) ...[
          const SizedBox(height: 5),
          Text(
            'Every Repair. One Place.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: size * 0.17,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.3,
              color: isDark
                  ? AppColors.darkSecondaryText
                  : AppColors.lightSecondaryText,
            ),
          ),
        ],
      ],
    );
  }
}
