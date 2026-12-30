import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/leaderboard/data/kudos_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/materials/domain/models/study_material.dart';
import 'package:study_circle/features/materials/presentation/providers/materials_provider.dart';
import 'package:study_circle/features/materials/presentation/widgets/material_viewer_sheet.dart';
import 'package:study_circle/features/notes/presentation/providers/notes_provider.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Organizes study documents and note attachments into collapsible subject folders.
class StudyMaterialsScreen extends ConsumerStatefulWidget {
  const StudyMaterialsScreen({super.key});

  @override
  ConsumerState<StudyMaterialsScreen> createState() =>
      _StudyMaterialsScreenState();
}

class _StudyMaterialsScreenState extends ConsumerState<StudyMaterialsScreen> {
  final _searchController = TextEditingController();
  String? _selectedSubjectId;
  MaterialKind? _selectedKind;
  bool _savedOnly = false;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(StudyMaterial material, String userId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Document?'),
        content: Text('Remove "${material.title}" from Study Materials?'),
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

    if (confirmed != true || !mounted) return;

    await ref.read(materialsProvider.notifier).deleteMaterial(
          materialId: material.id,
          userId: userId,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${material.title}"')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final materials = ref.watch(materialsProvider);
    final notesWithAttachments = ref
        .watch(notesProvider)
        .where((n) => n.hasAttachment)
        .toList();
    final user = ref.watch(authProvider).currentUser;

    final query = _searchQuery.trim().toLowerCase();

    final filteredMaterials = materials.where((mat) {
      if (_selectedSubjectId != null && mat.subjectId != _selectedSubjectId) {
        return false;
      }
      if (_selectedKind != null && mat.kind != _selectedKind) {
        return false;
      }
      if (_savedOnly && !mat.isBookmarked) {
        return false;
      }
      if (query.isNotEmpty) {
        final subjectName = mat.subject?.name.toLowerCase() ?? '';
        final matches = mat.title.toLowerCase().contains(query) ||
            mat.description.toLowerCase().contains(query) ||
            mat.fileName.toLowerCase().contains(query) ||
            mat.uploadedByName.toLowerCase().contains(query) ||
            subjectName.contains(query);
        if (!matches) return false;
      }
      return true;
    }).toList();

    // Group documents by subject ID in SubjectCatalog order.
    final grouped = <String, List<StudyMaterial>>{};
    for (final mat in filteredMaterials) {
      grouped.putIfAbsent(mat.subjectId, () => []).add(mat);
    }

    // Group note attachments by subject ID (shown as linked docs when not filtering by saved-only).
    final attachmentsBySubject = <String, int>{};
    if (!_savedOnly) {
      for (final note in notesWithAttachments) {
        if (_selectedSubjectId != null &&
            note.subjectId != _selectedSubjectId) {
          continue;
        }
        attachmentsBySubject[note.subjectId] =
            (attachmentsBySubject[note.subjectId] ?? 0) + 1;
      }
    }

    final orderedSubjects = SubjectCatalog.all
        .where((s) => grouped.containsKey(s.id))
        .toList();

    final savedCount = materials.where((m) => m.isBookmarked).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Materials'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingSm),
            child: TextButton.icon(
              onPressed: () => context.push(
                AppRoutes.addMaterialPath(subjectId: _selectedSubjectId),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add'),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(
          AppRoutes.addMaterialPath(subjectId: _selectedSubjectId),
        ),
        icon: const Icon(Icons.upload_file_rounded),
        label: const Text('Add Document'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              96,
            ),
            children: [
              // Summary strip.
              Row(
                children: [
                  Expanded(
                    child: _SummaryMiniCard(
                      icon: Icons.folder_copy_rounded,
                      label: 'Subjects',
                      value: '${orderedSubjects.length}',
                      color: const Color(0xFF4F46E5),
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: _SummaryMiniCard(
                      icon: Icons.description_rounded,
                      label: 'Documents',
                      value: '${filteredMaterials.length}',
                      color: const Color(0xFF0D9488),
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: _SummaryMiniCard(
                      icon: Icons.bookmark_rounded,
                      label: 'Saved',
                      value: '$savedCount',
                      color: const Color(0xFFD97706),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Search bar.
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Search documents by title, file, or subject...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Subject folder chips.
              Text(
                'Subjects',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppConstants.spacingXs),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: SubjectCatalog.all.length + 1,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppConstants.spacingSm),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ChoiceChip(
                        label: const Text('All Subjects'),
                        selected: _selectedSubjectId == null,
                        onSelected: (_) =>
                            setState(() => _selectedSubjectId = null),
                      );
                    }
                    final subject = SubjectCatalog.all[index - 1];
                    final isSelected = _selectedSubjectId == subject.id;
                    return ChoiceChip(
                      avatar: Icon(
                        subject.icon,
                        size: 16,
                        color: isSelected
                            ? colorScheme.onSecondaryContainer
                            : subject.accentColor,
                      ),
                      label: Text(subject.name),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          _selectedSubjectId = isSelected ? null : subject.id;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              // Document type & Saved toggle chips.
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    FilterChip(
                      avatar: Icon(
                        _savedOnly
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 16,
                      ),
                      label: Text('Saved ($savedCount)'),
                      selected: _savedOnly,
                      onSelected: (selected) =>
                          setState(() => _savedOnly = selected),
                    ),
                    const SizedBox(width: AppConstants.spacingSm),
                    for (final kind in MaterialKind.values) ...[
                      ChoiceChip(
                        avatar: Icon(
                          kind.icon,
                          size: 16,
                          color: _selectedKind == kind
                              ? colorScheme.onSecondaryContainer
                              : kind.color,
                        ),
                        label: Text(kind.label),
                        selected: _selectedKind == kind,
                        onSelected: (_) {
                          setState(() {
                            _selectedKind =
                                _selectedKind == kind ? null : kind;
                          });
                        },
                      ),
                      const SizedBox(width: AppConstants.spacingSm),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Reset filters link when active.
              if (_selectedSubjectId != null ||
                  _selectedKind != null ||
                  _savedOnly ||
                  _searchQuery.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppConstants.spacingXs),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _selectedSubjectId = null;
                          _selectedKind = null;
                          _savedOnly = false;
                          _searchQuery = '';
                        });
                      },
                      child: const Text('Reset filters'),
                    ),
                  ),
                ),
              // Subject-grouped document folders.
              if (orderedSubjects.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppConstants.spacingLg,
                  ),
                  child: EmptyStateView(
                    icon: Icons.folder_open_rounded,
                    title: 'No Matching Documents',
                    message:
                        'Try adjusting your filters or upload a new document to organize under a subject.',
                    action: FilledButton.icon(
                      onPressed: () => context.push(
                        AppRoutes.addMaterialPath(
                          subjectId: _selectedSubjectId,
                        ),
                      ),
                      icon: const Icon(Icons.upload_file_rounded),
                      label: const Text('Add Document'),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < orderedSubjects.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppConstants.spacingMd),
                      _SubjectFolderSection(
                        subject: orderedSubjects[i],
                        documents: grouped[orderedSubjects[i].id]!,
                        linkedNoteCount:
                            attachmentsBySubject[orderedSubjects[i].id] ?? 0,
                        currentUserId: user?.id,
                        onOpenDocument: (doc) => showMaterialViewerSheet(
                          context,
                          material: doc,
                          isOwner: doc.isOwner(user?.id),
                          onToggleBookmark: () => ref
                              .read(materialsProvider.notifier)
                              .toggleBookmark(doc.id),
                          onMarkHelpful: user != null && !doc.isOwner(user.id)
                              ? () async {
                                  await ref
                                      .read(kudosProvider.notifier)
                                      .giveHelpfulVote(doc.uploadedById);
                                  await ref
                                      .read(pointsLedgerProvider.notifier)
                                      .awardPoints(
                                        studentId: doc.uploadedById,
                                        studentName: doc.uploadedByName,
                                        reason:
                                            PointAwardReason.peerHelpfulVote,
                                        description:
                                            'Marked "${doc.title}" helpful',
                                      );
                                  if (context.mounted) {
                                    showPointsAwardedSnackBar(
                                      context,
                                      points: PointAwardReason
                                          .peerHelpfulVote.defaultPoints,
                                      message:
                                          'Awarded helpful points to ${doc.uploadedByName}!',
                                    );
                                  }
                                }
                              : null,
                          onDelete: user != null && doc.isOwner(user.id)
                              ? () => _confirmDelete(doc, user.id)
                              : null,
                        ),
                        onToggleBookmark: (doc) => ref
                            .read(materialsProvider.notifier)
                            .toggleBookmark(doc.id),
                        onOpenSharedNotes: () => context.push(AppRoutes.notes),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  const _SummaryMiniCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingSm,
        vertical: 12,
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectFolderSection extends StatelessWidget {
  const _SubjectFolderSection({
    required this.subject,
    required this.documents,
    required this.linkedNoteCount,
    required this.currentUserId,
    required this.onOpenDocument,
    required this.onToggleBookmark,
    required this.onOpenSharedNotes,
  });

  final StudySubject subject;
  final List<StudyMaterial> documents;
  final int linkedNoteCount;
  final String? currentUserId;
  final ValueChanged<StudyMaterial> onOpenDocument;
  final ValueChanged<StudyMaterial> onToggleBookmark;
  final VoidCallback onOpenSharedNotes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = subject.accentColor;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingMd,
            vertical: 4,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppConstants.spacingMd,
            0,
            AppConstants.spacingMd,
            AppConstants.spacingSm,
          ),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.26 : 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(subject.icon, color: accent, size: 22),
          ),
          title: Text(
            subject.name,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            '${documents.length} ${documents.length == 1 ? 'document' : 'documents'} • ${subject.category}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          children: [
            for (var i = 0; i < documents.length; i++) ...[
              const Divider(height: 1),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                onTap: () => onOpenDocument(documents[i]),
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: documents[i].kind.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    documents[i].kind.icon,
                    color: documents[i].kind.color,
                    size: 20,
                  ),
                ),
                title: Text(
                  documents[i].title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${documents[i].kind.label} • ${documents[i].fileSizeLabel} • ${documents[i].uploadedByName}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  tooltip: documents[i].isBookmarked
                      ? 'Remove bookmark'
                      : 'Bookmark document',
                  onPressed: () => onToggleBookmark(documents[i]),
                  icon: Icon(
                    documents[i].isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: documents[i].isBookmarked
                        ? const Color(0xFFD97706)
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            if (linkedNoteCount > 0) ...[
              const Divider(height: 1),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 2),
                onTap: onOpenSharedNotes,
                leading: Icon(
                  Icons.auto_stories_rounded,
                  size: 18,
                  color: accent,
                ),
                title: Text(
                  '$linkedNoteCount more in Shared Notes',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: accent,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
