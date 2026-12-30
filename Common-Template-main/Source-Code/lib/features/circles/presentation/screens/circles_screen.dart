import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/circles/data/circles_repository.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/circles/presentation/widgets/study_circle_card.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

enum _CircleViewScope { all, forYou, myCircles }

class CirclesScreen extends ConsumerStatefulWidget {
  const CirclesScreen({super.key});

  @override
  ConsumerState<CirclesScreen> createState() => _CirclesScreenState();
}

class _CirclesScreenState extends ConsumerState<CirclesScreen> {
  static const _classFilters = <String>[
    'All',
    AppConstants.allClassesLabel,
    ...AppConstants.yearLevels,
  ];

  final _searchController = TextEditingController();
  _CircleViewScope _scope = _CircleViewScope.all;
  String? _selectedSubjectId;
  String _selectedClass = 'All';
  String _searchQuery = '';
  bool _availableOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<StudyCircle> _filterCircles(
    List<StudyCircle> circles, {
    required String? userId,
    required List<String> userSubjects,
    required String? userYearLevel,
  }) {
    final query = _searchQuery.trim().toLowerCase();

    return circles.where((circle) {
      if (_scope == _CircleViewScope.myCircles && !circle.isMember(userId)) {
        return false;
      }

      if (_scope == _CircleViewScope.forYou) {
        final matchesSubject = userSubjects.contains(circle.subjectId);
        final matchesClass = circle.classLevel == AppConstants.allClassesLabel ||
            (userYearLevel != null && circle.classLevel == userYearLevel);
        if (!matchesSubject && !matchesClass) return false;
      }

      if (_selectedSubjectId != null &&
          circle.subjectId != _selectedSubjectId) {
        return false;
      }

      if (_selectedClass != 'All' && circle.classLevel != _selectedClass) {
        return false;
      }

      if (_availableOnly && (circle.isMember(userId) || circle.isFull)) {
        return false;
      }

      if (query.isNotEmpty) {
        final subjectName = circle.subject?.name.toLowerCase() ?? '';
        final matchesQuery = circle.name.toLowerCase().contains(query) ||
            circle.description.toLowerCase().contains(query) ||
            circle.sectionLabel.toLowerCase().contains(query) ||
            circle.classLevel.toLowerCase().contains(query) ||
            subjectName.contains(query);
        if (!matchesQuery) return false;
      }

      return true;
    }).toList();
  }

  Future<void> _toggleMembership(StudyCircle circle, String userId) async {
    final wasMember = circle.isMember(userId);
    try {
      await ref.read(circlesProvider.notifier).toggleMembership(
            circleId: circle.id,
            userId: userId,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              wasMember
                  ? 'Left "${circle.name}"'
                  : 'Joined "${circle.name}"!',
            ),
          ),
        );
      }
    } on CircleException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  Future<void> _confirmDelete(StudyCircle circle, String userId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Study Circle?'),
        content: Text(
          'This will permanently remove "${circle.name}" from this device.',
        ),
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

    await ref.read(circlesProvider.notifier).deleteCircle(
          circleId: circle.id,
          userId: userId,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${circle.name}"')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final circles = ref.watch(circlesProvider);
    final user = ref.watch(authProvider).currentUser;

    final filtered = _filterCircles(
      circles,
      userId: user?.id,
      userSubjects: user?.selectedSubjects ?? const [],
      userYearLevel: user?.yearLevel,
    );

    final joinedCount = circles.where((c) => c.isMember(user?.id)).length;
    final availableCount =
        circles.where((c) => !c.isMember(user?.id) && !c.isFull).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Circles'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppConstants.spacingSm),
            child: TextButton.icon(
              onPressed: () => context.push(AppRoutes.createCircle),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New'),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.createCircle),
        icon: const Icon(Icons.group_add_rounded),
        label: const Text('Create Group'),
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
              // View scope switcher.
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<_CircleViewScope>(
                  segments: [
                    ButtonSegment(
                      value: _CircleViewScope.all,
                      label: Text('All (${circles.length})'),
                    ),
                    const ButtonSegment(
                      value: _CircleViewScope.forYou,
                      label: Text('For You'),
                    ),
                    ButtonSegment(
                      value: _CircleViewScope.myCircles,
                      label: Text('Joined ($joinedCount)'),
                    ),
                  ],
                  selected: {_scope},
                  onSelectionChanged: (selection) {
                    setState(() => _scope = selection.first);
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Search bar.
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Search groups by name, subject, or class code...',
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
              // Subject filter row with icons.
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
                          _selectedSubjectId =
                              isSelected ? null : subject.id;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              // Class / Year level filter row.
              Text(
                'Filter by Class',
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
                  itemCount: _classFilters.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppConstants.spacingSm),
                  itemBuilder: (context, index) {
                    final classFilter = _classFilters[index];
                    final isSelected = _selectedClass == classFilter;
                    return ChoiceChip(
                      label: Text(classFilter),
                      selected: isSelected,
                      onSelected: (_) =>
                          setState(() => _selectedClass = classFilter),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Active count & reset option.
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${filtered.length} ${filtered.length == 1 ? 'group' : 'groups'}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: AppConstants.spacingSm),
                      FilterChip(
                        label: Text('Available ($availableCount)'),
                        selected: _availableOnly,
                        onSelected: (selected) {
                          setState(() => _availableOnly = selected);
                        },
                      ),
                    ],
                  ),
                  if (_selectedSubjectId != null ||
                      _selectedClass != 'All' ||
                      _availableOnly ||
                      _searchQuery.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _selectedSubjectId = null;
                          _selectedClass = 'All';
                          _availableOnly = false;
                          _searchQuery = '';
                        });
                      },
                      child: const Text('Reset filters'),
                    ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingSm),
              // Circle cards or empty state.
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppConstants.spacingLg,
                  ),
                  child: EmptyStateView(
                    icon: Icons.groups_rounded,
                    title: _scope == _CircleViewScope.myCircles
                        ? 'No Joined Circles Yet'
                        : 'No Matching Study Circles',
                    message: _scope == _CircleViewScope.myCircles
                        ? 'Join an existing circle or create your own group '
                            'for your subject and class.'
                        : 'Try clearing a filter or start a new study group '
                            'for this subject and class.',
                    action: FilledButton.icon(
                      onPressed: () => context.push(AppRoutes.createCircle),
                      icon: const Icon(Icons.group_add_rounded),
                      label: const Text('Create Group'),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppConstants.spacingMd),
                      StudyCircleCard(
                        circle: filtered[i],
                        isMember: filtered[i].isMember(user?.id),
                        isCreator: filtered[i].isCreator(user?.id),
                        onTap: () => context.push(
                          AppRoutes.circleDetailPath(filtered[i].id),
                        ),
                        onChatTap: () => context.push(
                          AppRoutes.circleChatPath(filtered[i].id),
                        ),
                        onToggleMembership: user == null
                            ? () {}
                            : () => _toggleMembership(filtered[i], user.id),
                        onDelete: user != null && filtered[i].isCreator(user.id)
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
