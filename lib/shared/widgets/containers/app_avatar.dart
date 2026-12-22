import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

const photoPrefix = 'data:image/jpeg;base64,';
const photoLimit = 32768;

class AppAvatar extends StatelessWidget {
  final String? imageUrl;
  final String? name;
  final double size;
  final bool showOnlineIndicator;
  final bool isOnline;
  final bool isVerified;

  const AppAvatar({
    super.key,
    this.imageUrl,
    this.name,
    this.size = 52,
    this.showOnlineIndicator = false,
    this.isOnline = false,
    this.isVerified = false,
  });

  String _getInitials() {
    final trimmedName = name?.trim() ?? '';

    if (trimmedName.isEmpty) return '';

    final parts = trimmedName.split(RegExp(r'\s+'));

    if (parts.length == 1) {
      return parts.first.characters.first.toUpperCase();
    }

    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Uint8List? bytes;
    final raw = imageUrl ?? '';
    if (raw.startsWith(photoPrefix) && raw.length <= photoLimit) {
      try {
        bytes = base64Decode(raw.substring(photoPrefix.length));
      } on FormatException {
        bytes = null;
      }
    }
    final url = Uri.tryParse(imageUrl?.trim() ?? '');
    final hasImage =
        url != null && url.scheme == 'https' && url.host.isNotEmpty;
    final initials = _getInitials();

    Widget fallbackAvatar() {
      return Container(
        color: theme.colorScheme.primary.withValues(alpha: 0.10),
        alignment: Alignment.center,
        child: initials.isEmpty
            ? Icon(
                Icons.person_outline_rounded,
                color: theme.colorScheme.primary,
              )
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  initials,
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontSize: size * 0.34,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipOval(
            child: SizedBox(
              width: size,
              height: size,
              child: bytes != null
                  ? Image.memory(
                      bytes,
                      cacheWidth: 192,
                      cacheHeight: 192,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallbackAvatar(),
                    )
                  : hasImage
                  ? Image.network(
                      url.toString(),
                      frameBuilder: (_, child, frame, _) =>
                          frame == null ? fallbackAvatar() : child,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return fallbackAvatar();
                      },
                    )
                  : fallbackAvatar(),
            ),
          ),

          if (showOnlineIndicator)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: size * 0.25,
                height: size * 0.25,
                decoration: BoxDecoration(
                  color: isOnline
                      ? AppColors.success
                      : theme.colorScheme.outline,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.scaffoldBackgroundColor,
                    width: 2,
                  ),
                ),
              ),
            ),

          if (isVerified)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                width: size * 0.32,
                height: size * 0.32,
                decoration: BoxDecoration(
                  color: AppColors.deepEmerald,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.scaffoldBackgroundColor,
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: size * 0.20,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
