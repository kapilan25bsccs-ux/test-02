import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/features/planner/domain/models/weekly_goal.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Form payload returned by [showGoalFormSheet].
class GoalFormResult {
  const GoalFormResult({
    required this.title,
    required this.subjectId,
    required this.targetValue,
    required this.completedValue,
    required this.unit,
    required this.notes,
  });

  final String title;
  final String subjectId;
  final int targetValue;
  final int completedValue;
  final GoalUnit unit;
  final String notes;
}

/// Opens a modal bottom sheet to **add** a new weekly goal or **edit** an existing one.
Future<GoalFormResult?> showGoalFormSheet(
  BuildContext context, {
  WeeklyGoal? existingGoal,
  String? defaultSubjectId,
}) {
  return showModalBottomSheet<GoalFormResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _GoalFormContent(
      existingGoal: existingGoal,
      defaultSubjectId: defaultSubjectId,
    ),
  );
}

class _GoalFormContent extends StatefulWidget {
  const _GoalFormContent({
    this.existingGoal,
    this.defaultSubjectId,
  });

  final WeeklyGoal? existingGoal;
  final String? defaultSubjectId;

  @override
  State<_GoalFormContent> createState() => _GoalFormContentState();
}

class _GoalFormContentState extends State<_GoalFormContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _targetController;
  late final TextEditingController _completedController;
  late final TextEditingController _notesController;

  late String _selectedSubjectId;
  late GoalUnit _selectedUnit;

  bool get _isEditing => widget.existingGoal != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingGoal;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _targetController = TextEditingController(
      text: (existing?.targetValue ?? 5).toString(),
    );
    _completedController = TextEditingController(
      text: (existing?.completedValue ?? 0).toString(),
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');

    if (existing != null && SubjectCatalog.findById(existing.subjectId) != null) {
      _selectedSubjectId = existing.subjectId;
    } else if (widget.defaultSubjectId != null &&
        SubjectCatalog.findById(widget.defaultSubjectId!) != null) {
      _selectedSubjectId = widget.defaultSubjectId!;
    } else {
      _selectedSubjectId = SubjectCatalog.all.first.id;
    }

    _selectedUnit = existing?.unit ?? GoalUnit.hours;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _completedController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final target = int.parse(_targetController.text.trim());
    final completedRaw = int.tryParse(_completedController.text.trim()) ?? 0;

    Navigator.of(context).pop(
      GoalFormResult(
        title: _titleController.text.trim(),
        subjectId: _selectedSubjectId,
        targetValue: target,
        completedValue: completedRaw.clamp(0, target),
        unit: _selectedUnit,
        notes: _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spacingLg,
            AppConstants.spacingXs,
            AppConstants.spacingLg,
            AppConstants.spacingLg,
          ),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing ? 'Edit Weekly Goal' : 'Add Weekly Goal',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                TextFormField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Goal Title',
                    hintText: 'e.g. Finish 8 calculus problems',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) return 'Please enter a goal title';
                    if (trimmed.length < 3) {
                      return 'Title must be at least 3 characters';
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
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedSubjectId = value);
                    }
                  },
                ),
                const SizedBox(height: AppConstants.spacingMd),
                Text(
                  'Unit',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingXs),
                Wrap(
                  spacing: AppConstants.spacingSm,
                  runSpacing: AppConstants.spacingXs,
                  children: [
                    for (final unit in GoalUnit.values)
                      ChoiceChip(
                        avatar: Icon(unit.icon, size: 15),
                        label: Text(unit.label),
                        selected: _selectedUnit == unit,
                        onSelected: (_) => setState(() => _selectedUnit = unit),
                      ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingMd),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _targetController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Weekly Target (${_selectedUnit.label})',
                          prefixIcon: const Icon(Icons.track_changes_rounded),
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 1) {
                            return 'Enter 1 or more';
                          }
                          if (parsed > 500) {
                            return 'Max 500';
                          }
                          return null;
                        },
                      ),
                    ),
                    if (_isEditing) ...[
                      const SizedBox(width: AppConstants.spacingSm),
                      Expanded(
                        child: TextFormField(
                          controller: _completedController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Completed',
                            prefixIcon: Icon(Icons.check_circle_outline),
                          ),
                          validator: (value) {
                            final parsed = int.tryParse(value?.trim() ?? '');
                            if (parsed == null || parsed < 0) {
                              return 'Enter 0+';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppConstants.spacingMd),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'Any reminders or milestones...',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingLg),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: Icon(_isEditing ? Icons.save_rounded : Icons.add_rounded),
                  label: Text(_isEditing ? 'Save Changes' : 'Add Goal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
