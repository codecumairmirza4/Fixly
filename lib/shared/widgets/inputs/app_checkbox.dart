
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class AppCheckbox extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final double fontSize;

  const AppCheckbox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final textColor =
        isDark ? AppColors.darkText : AppColors.lightText;

    final borderColor = isDark
        ? AppColors.darkSecondaryText.withValues(alpha: 0.5)
        : AppColors.lightSecondaryText.withValues(alpha: 0.5);

    final isEnabled = onChanged != null;

    void toggleValue() {
      if (isEnabled) {
        onChanged!(!value);
      }
    }

    return InkWell(
      onTap: isEnabled ? toggleValue : null,
      borderRadius: BorderRadius.circular(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: value,
            onChanged: onChanged == null
                ? null
                : (newValue) {
                    onChanged!(newValue ?? false);
                  },
            activeColor: AppColors.deepEmerald,
            checkColor: Colors.white,
            side: BorderSide(
              color: borderColor,
              width: 1.5,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w500,
                color: isEnabled
                    ? textColor
                    : textColor.withValues(alpha: 0.45),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
