import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/theme/app_colors.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';
import 'package:study_circle/features/subjects/presentation/widgets/subject_card.dart';

class SubjectSelectionScreen extends ConsumerStatefulWidget {
  const SubjectSelectionScreen({super.key});

  @override
  ConsumerState<SubjectSelectionScreen> createState() =>
      _SubjectSelectionScreenState();
}

class _SubjectSelectionScreenState
    extends ConsumerState<SubjectSelectionScreen> {
  final _searchController = TextEditingController();
  late Set<String> _selectedIds;
  String _activeCategory = 'All';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).currentUser;
    _selectedIds = Set<String>.from(user?.selectedSubjects ?? const []);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<StudySubject> get _filteredSubjects {
    final query = _searchQuery.trim().toLowerCase();
    return SubjectCatalog.all.where((subject) {
      final matchesCategory =
          _activeCategory == 'All' || subject.category == _activeCategory;
      final matchesQuery = query.isEmpty ||
          subject.name.toLowerCase().contains(query) ||
          subject.category.toLowerCase().contains(query) ||
          subject.tagline.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  void _toggleSubject(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  Future<void> _save() async {
    final orderedIds = SubjectCatalog.all
        .where((s) => _selectedIds.contains(s.id))
        .map((s) => s.id)
        .toList();

    final success =
        await ref.read(authProvider.notifier).updateSubjects(orderedIds);

    if (success && mounted) {
      final count = orderedIds.length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count == 0
                ? 'Subjects cleared'
                : 'Saved $count selected ${count == 1 ? 'subject' : 'subjects'}',
          ),
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authProvider);
    final filtered = _filteredSubjects;

    final bannerGradient = isDark
        ? const [
            AppColors.splashStartDark,
            AppColors.splashMidDark,
            AppColors.splashEndDark,
          ]
        : const [
            AppColors.splashStartLight,
            AppColors.splashMidLight,
            AppColors.splashEndLight,
          ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Subjects'),
        actions: [
          if (_selectedIds.isNotEmpty)
            TextButton(
              onPressed: authState.isLoading
                  ? null
                  : () => setState(() => _selectedIds.clear()),
              child: const Text('Clear all'),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingMd,
                    AppConstants.spacingSm,
                    AppConstants.spacingMd,
                    AppConstants.spacingLg,
                  ),
                  children: [
                    // Hero intro banner.
                    Container(
                      padding: const EdgeInsets.all(AppConstants.spacingLg),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: bannerGradient,
                        ),
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusXl,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Personalize your subjects',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Pick the courses you are studying to match '
                                  'with the right circles and notes.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.86),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    // Search field.
                    TextField(
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _searchQuery = value),
                      decoration: InputDecoration(
                        hintText: 'Search subjects or categories...',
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
                    // Category filter bar.
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: SubjectCatalog.categories.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: AppConstants.spacingSm),
                        itemBuilder: (context, index) {
                          final category = SubjectCatalog.categories[index];
                          final isActive = _activeCategory == category;
                          return ChoiceChip(
                            label: Text(category),
                            selected: isActive,
                            onSelected: (_) =>
                                setState(() => _activeCategory = category),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    // Results count.
                    Row(
                      children: [
                        Text(
                          _activeCategory == 'All'
                              ? 'All Subjects (${filtered.length})'
                              : '$_activeCategory (${filtered.length})',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_selectedIds.length} selected',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    // Responsive icon-based subject grid.
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppConstants.spacingXl,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 42,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: AppConstants.spacingSm),
                            Text(
                              'No subjects match your search',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const spacing = AppConstants.spacingMd;
                          final columns = constraints.maxWidth >= 780
                              ? 4
                              : constraints.maxWidth >= 520
                                  ? 3
                                  : 2;
                          final cardWidth =
                              (constraints.maxWidth - spacing * (columns - 1)) /
                                  columns;

                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              for (final subject in filtered)
                                SizedBox(
                                  width: cardWidth,
                                  child: SubjectCard(
                                    subject: subject,
                                    isSelected:
                                        _selectedIds.contains(subject.id),
                                    onTap: () => _toggleSubject(subject.id),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          // Sticky bottom confirmation bar.
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spacingMd,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${_selectedIds.length} '
                                '${_selectedIds.length == 1 ? 'Subject' : 'Subjects'} Selected',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                _selectedIds.isEmpty
                                    ? 'Tap any subject card above to add'
                                    : 'Saved directly to your student profile',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingMd),
                        FilledButton.icon(
                          onPressed: authState.isLoading ? null : _save,
                          icon: authState.isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.check_rounded),
                          label: const Text('Save Subjects'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
