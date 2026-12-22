
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class AppProviderCard extends StatelessWidget {
  final String name;
  final String profession;
  final double rating;
  final int reviewCount;
  final String location;
  final String? startingPrice;
  final String? imageUrl;
  final bool isVerified;
  final VoidCallback? onTap;

  const AppProviderCard({
    super.key,
    required this.name,
    required this.profession,
    required this.rating,
    required this.reviewCount,
    required this.location,
    this.startingPrice,
    this.imageUrl,
    this.isVerified = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? Colors.white12
                  : const Color(0xFFE5EAE8),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 29,
                    backgroundColor:
                        AppColors.deepEmerald.withValues(alpha: 0.10),
                    backgroundImage:
                        imageUrl != null && imageUrl!.isNotEmpty
                            ? NetworkImage(imageUrl!)
                            : null,
                    child: imageUrl == null || imageUrl!.isEmpty
                        ? const Icon(
                            Icons.person_outline_rounded,
                            size: 30,
                            color: AppColors.deepEmerald,
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          profession,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isVerified)
                    const Icon(
                      Icons.verified_rounded,
                      color: AppColors.deepEmerald,
                      size: 22,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    color: AppColors.champagneGold,
                    size: 19,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    rating.toStringAsFixed(1),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '($reviewCount reviews)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.location_on_outlined,
                    size: 17,
                    color: AppColors.deepEmerald,
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              if (startingPrice != null) ...[
                const SizedBox(height: 14),
                Divider(
                  height: 1,
                  color: isDark
                      ? Colors.white12
                      : const Color(0xFFE5EAE8),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Starting from',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      startingPrice!,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.deepEmerald,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
