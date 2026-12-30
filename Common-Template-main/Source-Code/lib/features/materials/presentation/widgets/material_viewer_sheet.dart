import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/features/materials/domain/models/study_material.dart';

/// Displays full document metadata, inline preview (images/text), bookmarking,
/// and uploader delete controls inside a modal bottom sheet.
Future<void> showMaterialViewerSheet(
  BuildContext context, {
  required StudyMaterial material,
  required bool isOwner,
  required VoidCallback onToggleBookmark,
  VoidCallback? onMarkHelpful,
  VoidCallback? onDelete,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final colorScheme = theme.colorScheme;
      final subject = material.subject;
      final accent = subject?.accentColor ?? colorScheme.primary;
      final bytes = material.fileBytes;
      final date = material.uploadedAt;
      final formattedDate = '${date.day}/${date.month}/${date.year}';

      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spacingLg,
            AppConstants.spacingXs,
            AppConstants.spacingLg,
            AppConstants.spacingLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: material.kind.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      material.kind.icon,
                      color: material.kind.color,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          material.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _SheetBadge(
                              label: subject?.name ?? material.subjectId,
                              color: accent,
                            ),
                            _SheetBadge(
                              label: material.kind.label,
                              color: material.kind.color,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingMd),
              Container(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.65,
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.insert_drive_file_outlined, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            material.fileName,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          material.fileSizeLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Uploaded by ${material.uploadedByName} • $formattedDate',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              Text(
                'Description',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                material.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              if (material.isImage && bytes != null) ...[
                const SizedBox(height: AppConstants.spacingMd),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  child: Image.memory(
                    bytes,
                    width: double.infinity,
                    fit: BoxFit.contain,
                  ),
                ),
              ] else if (material.isText && bytes != null) ...[
                const SizedBox(height: AppConstants.spacingMd),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppConstants.spacingMd),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                  child: SelectableText(
                    utf8.decode(bytes, allowMalformed: true),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spacingLg),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        onToggleBookmark();
                        Navigator.of(sheetContext).pop();
                      },
                      icon: Icon(
                        material.isBookmarked
                            ? Icons.bookmark_remove_rounded
                            : Icons.bookmark_add_outlined,
                      ),
                      label: Text(
                        material.isBookmarked ? 'Remove Saved' : 'Save Material',
                      ),
                    ),
                  ),
                  if (!isOwner && onMarkHelpful != null) ...[
                    const SizedBox(width: AppConstants.spacingSm),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        onMarkHelpful();
                      },
                      icon: const Icon(Icons.thumb_up_alt_outlined, size: 18),
                      label: const Text('Helpful'),
                    ),
                  ],
                  if (isOwner && onDelete != null) ...[
                    const SizedBox(width: AppConstants.spacingSm),
                    IconButton.outlined(
                      tooltip: 'Delete document',
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        onDelete();
                      },
                      style: IconButton.styleFrom(
                        foregroundColor: colorScheme.error,
                        side: BorderSide(
                          color: colorScheme.error.withValues(alpha: 0.5),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _SheetBadge extends StatelessWidget {
  const _SheetBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.24 : 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isDark ? Colors.white : color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
