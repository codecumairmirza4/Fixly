import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class AppRadioButton<T> extends StatelessWidget {
  final T value;
  final T groupValue;
  final ValueChanged<T?>? onChanged;
  final String label;
  final double fontSize;

  const AppRadioButton({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.label,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textColor = isDark ? AppColors.darkText : AppColors.lightText;

    final isEnabled = onChanged != null;

    return InkWell(
      onTap: isEnabled ? () => onChanged!(value) : null,
      borderRadius: BorderRadius.circular(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RadioGroup<T>(
            groupValue: groupValue,
            onChanged: (selectedValue) {
              onChanged?.call(selectedValue);
            },
            child: Radio<T>(
              value: value,
              activeColor: AppColors.deepEmerald,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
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
