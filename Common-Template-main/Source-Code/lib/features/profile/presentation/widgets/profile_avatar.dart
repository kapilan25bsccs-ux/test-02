import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Displays a student's profile photo (from memory bytes) or fallback initials,
/// with an optional interactive camera badge for editing the photo.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    this.photoBytes,
    this.radius = 44,
    this.onEditTap,
    this.showBorder = true,
  });

  final String initials;
  final Uint8List? photoBytes;
  final double radius;
  final VoidCallback? onEditTap;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasPhoto = photoBytes != null && photoBytes!.isNotEmpty;

    final avatar = Container(
      padding: showBorder ? const EdgeInsets.all(3) : EdgeInsets.zero,
      decoration: showBorder
          ? BoxDecoration(
              shape: BoxShape.circle,
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            )
          : null,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: colorScheme.primaryContainer,
        backgroundImage: hasPhoto ? MemoryImage(photoBytes!) : null,
        child: hasPhoto
            ? null
            : Text(
                initials,
                style: TextStyle(
                  fontSize: radius * 0.62,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
      ),
    );

    if (onEditTap == null) return avatar;

    final badgeSize = (radius * 0.72).clamp(28.0, 36.0);
    return Semantics(
      button: true,
      label: 'Change profile photo',
      child: GestureDetector(
        onTap: onEditTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            avatar,
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: badgeSize,
                height: badgeSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colorScheme.primary,
                  border: Border.all(
                    color: colorScheme.surface,
                    width: 2.5,
                  ),
                ),
                child: Icon(
                  Icons.camera_alt_rounded,
                  size: badgeSize * 0.52,
                  color: colorScheme.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
