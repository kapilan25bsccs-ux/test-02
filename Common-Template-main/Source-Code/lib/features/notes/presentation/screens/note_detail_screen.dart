import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/leaderboard/data/kudos_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/notes/domain/models/study_note.dart';
import 'package:study_circle/features/notes/presentation/providers/notes_provider.dart';

/// Displays the full content, tags, and attachment preview of a [StudyNote].
class NoteDetailScreen extends ConsumerWidget {
  const NoteDetailScreen({
    super.key,
    required this.noteId,
  });

  final String noteId;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    StudyNote note,
    String userId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Note?'),
        content: Text('Remove "${note.title}" from Shared Notes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    await ref.read(notesProvider.notifier).deleteNote(
          noteId: note.id,
          userId: userId,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${note.title}"')),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final notes = ref.watch(notesProvider);
    final circles = ref.watch(circlesProvider);
    final user = ref.watch(authProvider).currentUser;

    StudyNote? note;
    for (final item in notes) {
      if (item.id == noteId) {
        note = item;
        break;
      }
    }

    if (note == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('View Note')),
        body: const EmptyStateView(
          icon: Icons.note_outlined,
          title: 'Note Not Found',
          message: 'This note may have been deleted by its author.',
        ),
      );
    }

    final resolvedNote = note;
    final subject = resolvedNote.subject;
    final accent = subject?.accentColor ?? colorScheme.primary;
    final isAuthor = resolvedNote.isAuthor(user?.id);

    StudyCircle? circle;
    for (final c in circles) {
      if (c.id == resolvedNote.circleId) {
        circle = c;
        break;
      }
    }

    final date = resolvedNote.createdAt;
    final formattedDate = '${date.day}/${date.month}/${date.year}';
    final attachmentBytes = resolvedNote.attachmentBytes;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Note'),
        actions: [
          if (isAuthor && user != null)
            IconButton(
              tooltip: 'Delete note',
              onPressed: () =>
                  _confirmDelete(context, ref, resolvedNote, user.id),
              icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
            ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              AppConstants.spacingXl,
            ),
            children: [
              // Subject-tinted header card.
              Container(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accent, accent.withValues(alpha: 0.78)],
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            subject?.icon ?? Icons.auto_stories_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                subject?.name ?? resolvedNote.subjectId,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (circle != null)
                                Text(
                                  circle.name,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.86),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    Text(
                      resolvedNote.title,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      'Shared by ${resolvedNote.authorName} • $formattedDate',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Main note content.
              SectionCard(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notes',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    SelectableText(
                      resolvedNote.content,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
                    ),
                  ],
                ),
              ),
              // Optional attachment viewer.
              if (resolvedNote.hasAttachment) ...[
                const SizedBox(height: AppConstants.spacingMd),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Attachment',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            resolvedNote.isImageAttachment
                                ? Icons.image_outlined
                                : resolvedNote.attachmentType?.toLowerCase() ==
                                        'pdf'
                                    ? Icons.picture_as_pdf_outlined
                                    : Icons.description_outlined,
                            color: accent,
                          ),
                        ),
                        title: Text(
                          resolvedNote.attachmentName!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          resolvedNote.attachmentSizeLabel.isNotEmpty
                              ? '${(resolvedNote.attachmentType ?? 'file').toUpperCase()} • ${resolvedNote.attachmentSizeLabel}'
                              : (resolvedNote.attachmentType ?? 'file')
                                  .toUpperCase(),
                        ),
                      ),
                      if (resolvedNote.isImageAttachment &&
                          attachmentBytes != null) ...[
                        const SizedBox(height: AppConstants.spacingSm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusMd,
                          ),
                          child: Image.memory(
                            attachmentBytes,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ] else if (resolvedNote.isTextAttachment &&
                          attachmentBytes != null) ...[
                        const SizedBox(height: AppConstants.spacingSm),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppConstants.spacingMd),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusMd,
                            ),
                          ),
                          child: SelectableText(
                            utf8.decode(attachmentBytes, allowMalformed: true),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (resolvedNote.tags.isNotEmpty) ...[
                const SizedBox(height: AppConstants.spacingMd),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tags',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      Wrap(
                        spacing: AppConstants.spacingSm,
                        runSpacing: AppConstants.spacingSm,
                        children: [
                          for (final tag in resolvedNote.tags)
                            Chip(
                              label: Text('#$tag'),
                              side: BorderSide.none,
                              backgroundColor:
                                  colorScheme.surfaceContainerHighest,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              if (!isAuthor && user != null) ...[
                const SizedBox(height: AppConstants.spacingMd),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    await ref
                        .read(kudosProvider.notifier)
                        .giveHelpfulVote(resolvedNote.authorId);
                    await ref.read(pointsLedgerProvider.notifier).awardPoints(
                          studentId: resolvedNote.authorId,
                          studentName: resolvedNote.authorName,
                          reason: PointAwardReason.peerHelpfulVote,
                          description:
                              'Marked note "${resolvedNote.title}" helpful',
                        );
                    if (context.mounted) {
                      showPointsAwardedSnackBar(
                        context,
                        points: PointAwardReason.peerHelpfulVote.defaultPoints,
                        message:
                            'Awarded helpful points to ${resolvedNote.authorName}!',
                      );
                    }
                  },
                  icon: const Icon(Icons.thumb_up_alt_outlined),
                  label: const Text('Mark Note Helpful (+10 pts)'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
