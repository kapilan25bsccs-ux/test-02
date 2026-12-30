import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

class CreateCircleScreen extends ConsumerStatefulWidget {
  const CreateCircleScreen({super.key});

  @override
  ConsumerState<CreateCircleScreen> createState() => _CreateCircleScreenState();
}

class _CreateCircleScreenState extends ConsumerState<CreateCircleScreen> {
  static const _classOptions = <String>[
    AppConstants.allClassesLabel,
    ...AppConstants.yearLevels,
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sectionController = TextEditingController();
  final _scheduleController = TextEditingController();
  final _descriptionController = TextEditingController();

  late String _selectedSubjectId;
  late String _selectedClassLevel;
  int _maxMembers = 12;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).currentUser;
    if (user != null &&
        user.selectedSubjects.isNotEmpty &&
        SubjectCatalog.findById(user.selectedSubjects.first) != null) {
      _selectedSubjectId = user.selectedSubjects.first;
    } else {
      _selectedSubjectId = SubjectCatalog.all.first.id;
    }

    _selectedClassLevel = user != null && _classOptions.contains(user.yearLevel)
        ? user.yearLevel
        : AppConstants.allClassesLabel;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sectionController.dispose();
    _scheduleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(authProvider).currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to create a group.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(circlesProvider.notifier).createCircle(
            name: _nameController.text,
            subjectId: _selectedSubjectId,
            classLevel: _selectedClassLevel,
            sectionLabel: _sectionController.text,
            description: _descriptionController.text,
            meetingSchedule: _scheduleController.text,
            maxMembers: _maxMembers,
            creatorId: user.id,
            creatorName: user.fullName,
          );

      await ref.read(pointsLedgerProvider.notifier).awardPoints(
            studentId: user.id,
            studentName: user.fullName,
            reason: PointAwardReason.circleCreated,
            description: 'Created study circle "${_nameController.text.trim()}"',
          );

      if (mounted) {
        showPointsAwardedSnackBar(
          context,
          points: PointAwardReason.circleCreated.defaultPoints,
          message: 'Created "${_nameController.text.trim()}"!',
        );
        context.pop();
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final selectedSubject = SubjectCatalog.findById(_selectedSubjectId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Study Circle'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spacingMd,
                AppConstants.spacingSm,
                AppConstants.spacingMd,
                AppConstants.spacingXl,
              ),
              children: [
                // Preview chip banner showing chosen subject icon.
                if (selectedSubject != null)
                  Container(
                    padding: const EdgeInsets.all(AppConstants.spacingMd),
                    decoration: BoxDecoration(
                      color: selectedSubject.accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusLg,
                      ),
                      border: Border.all(
                        color:
                            selectedSubject.accentColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: selectedSubject.accentColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            selectedSubject.icon,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selectedSubject.name,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '$_selectedClassLevel • Up to $_maxMembers members',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppConstants.spacingMd),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Group Details',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _nameController,
                        enabled: !_isSaving,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Group Name',
                          hintText: 'e.g. Midterm Algorithms Prep',
                          prefixIcon: Icon(Icons.groups_rounded),
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please enter a group name';
                          }
                          if (trimmed.length < 3) {
                            return 'Name must be at least 3 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedSubjectId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Subject',
                          prefixIcon: Icon(Icons.menu_book_rounded),
                        ),
                        items: [
                          for (final subject in SubjectCatalog.all)
                            DropdownMenuItem(
                              value: subject.id,
                              child: Row(
                                children: [
                                  Icon(
                                    subject.icon,
                                    size: 18,
                                    color: subject.accentColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      subject.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _selectedSubjectId = value);
                                }
                              },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedClassLevel,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Class / Year Level',
                          prefixIcon: Icon(Icons.school_outlined),
                        ),
                        items: [
                          for (final option in _classOptions)
                            DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _selectedClassLevel = value);
                                }
                              },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _sectionController,
                        enabled: !_isSaving,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Class Code / Section (optional)',
                          hintText: 'e.g. CS-301 or Sec A',
                          prefixIcon: Icon(Icons.tag_rounded),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _scheduleController,
                        enabled: !_isSaving,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Meeting Schedule',
                          hintText: 'e.g. Tue & Thu, 5:30 PM',
                          prefixIcon: Icon(Icons.schedule_rounded),
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please enter when your group meets';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _descriptionController,
                        enabled: !_isSaving,
                        maxLines: 3,
                        maxLength: 220,
                        decoration: const InputDecoration(
                          labelText: 'Description & Goals',
                          hintText:
                              'What topics will you cover? Who should join?',
                          alignLabelWithHint: true,
                          prefixIcon: Icon(Icons.notes_rounded),
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please add a short description';
                          }
                          if (trimmed.length < 10) {
                            return 'Description must be at least 10 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      Row(
                        children: [
                          Text(
                            'Max Members',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '$_maxMembers students',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _maxMembers.toDouble(),
                        min: 4,
                        max: 30,
                        divisions: 26,
                        label: '$_maxMembers',
                        onChanged: _isSaving
                            ? null
                            : (value) =>
                                setState(() => _maxMembers = value.round()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingLg),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _submit,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.group_add_rounded),
                  label: const Text('Create Group'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
