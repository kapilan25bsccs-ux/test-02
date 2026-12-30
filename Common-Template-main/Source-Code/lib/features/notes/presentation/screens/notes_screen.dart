import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/notes/domain/models/study_note.dart';
import 'package:study_circle/features/notes/presentation/providers/notes_provider.dart';
import 'package:study_circle/features/notes/presentation/widgets/study_note_card.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Shared study notes library supporting search, subject/circle filters, and uploads.
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({
    super.key,
    this.initialCircleId,
  });

  final String? initialCircleId;

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _searchController = TextEditingController();
  String? _selectedCircleId;
  String? _selectedSubjectId;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedCircleId = widget.initialCircleId;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(StudyNote note, String userId) async {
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

    if (confirmed != true || !mounted) return;

    await ref.read(notesProvider.notifier).deleteNote(
          noteId: note.id,
          userId: userId,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${note.title}"')),
      );
    }
  }

  void _openUpload() {
    final path = _selectedCircleId != null
        ? AppRoutes.uploadNotePath(circleId: _selectedCircleId)
        : AppRoutes.uploadNote;
    context.push(path);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final notes = ref.watch(notesProvider);
    final circles = ref.watch(circlesProvider);
    final user = ref.watch(authProvider).currentUser;

    final circleNames = {for (final c in circles) c.id: c.name};
    final query = _searchQuery.trim().toLowerCase();

    final filtered = notes.where((note) {
      if (_selectedCircleId != null && note.circleId != _selectedCircleId) {
        return false;
      }
      if (_selectedSubjectId != null && note.subjectId != _selectedSubjectId) {
        return false;
      }
      if (query.isNotEmpty) {
        final subjectName = note.subject?.name.toLowerCase() ?? '';
        final matches = note.title.toLowerCase().contains(query) ||
            note.content.toLowerCase().contains(query) ||
            note.authorName.toLowerCase().contains(query) ||
            subjectName.contains(query) ||
            note.tags.any((t) => t.toLowerCase().contains(query));
        if (!matches) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shared Notes'),
        actions: [
          IconButton(
            tooltip: 'Study Materials',
            onPressed: () => context.push(AppRoutes.materials),
            icon: const Icon(Icons.folder_copy_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingSm),
            child: TextButton.icon(
              onPressed: _openUpload,
              icon: const Icon(Icons.upload_rounded, size: 18),
              label: const Text('Upload'),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openUpload,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Upload Note'),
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
              // Search field.
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Search notes by title, tag, author, or subject...',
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
              // Subject icon filter chips.
              Text(
                'Filter by Subject',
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
              // Circle filter chips.
              Text(
                'Filter by Study Circle',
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
                  itemCount: circles.length + 1,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppConstants.spacingSm),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ChoiceChip(
                        label: const Text('All Circles'),
                        selected: _selectedCircleId == null,
                        onSelected: (_) =>
                            setState(() => _selectedCircleId = null),
                      );
                    }
                    final circle = circles[index - 1];
                    final isSelected = _selectedCircleId == circle.id;
                    return ChoiceChip(
                      label: Text(circle.name),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          _selectedCircleId = isSelected ? null : circle.id;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              Row(
                children: [
                  Text(
                    '${filtered.length} ${filtered.length == 1 ? 'note' : 'notes'} shared',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  if (_selectedCircleId != null ||
                      _selectedSubjectId != null ||
                      _searchQuery.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _selectedCircleId = null;
                          _selectedSubjectId = null;
                          _searchQuery = '';
                        });
                      },
                      child: const Text('Reset filters'),
                    ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingSm),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppConstants.spacingLg,
                  ),
                  child: EmptyStateView(
                    icon: Icons.auto_stories_rounded,
                    title: 'No Shared Notes Yet',
                    message:
                        'Upload your first summary, formula sheet, or file for your study circle.',
                    action: FilledButton.icon(
                      onPressed: _openUpload,
                      icon: const Icon(Icons.cloud_upload_rounded),
                      label: const Text('Upload Note'),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppConstants.spacingMd),
                      StudyNoteCard(
                        note: filtered[i],
                        circleName: circleNames[filtered[i].circleId],
                        isAuthor: filtered[i].isAuthor(user?.id),
                        onTap: () => context.push(
                          AppRoutes.noteDetailPath(filtered[i].id),
                        ),
                        onDelete:
                            user != null && filtered[i].isAuthor(user.id)
                                ? () => _confirmDelete(filtered[i], user.id)
                                : null,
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
