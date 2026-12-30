import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/features/daily_study/domain/models/daily_activity.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Form payload returned by [showActivityFormSheet].
class ActivityFormResult {
  const ActivityFormResult({
    required this.title,
    required this.subjectId,
    required this.startHour,
    required this.startMinute,
    required this.durationMinutes,
    required this.type,
    required this.notes,
  });

  final String title;
  final String subjectId;
  final int startHour;
  final int startMinute;
  final int durationMinutes;
  final ActivityType type;
  final String notes;
}

/// Opens a bottom sheet to create or edit a daily study activity.
Future<ActivityFormResult?> showActivityFormSheet(
  BuildContext context, {
  DailyActivity? existingActivity,
  String? defaultSubjectId,
}) {
  return showModalBottomSheet<ActivityFormResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _ActivityFormContent(
      existingActivity: existingActivity,
      defaultSubjectId: defaultSubjectId,
    ),
  );
}

class _ActivityFormContent extends StatefulWidget {
  const _ActivityFormContent({
    this.existingActivity,
    this.defaultSubjectId,
  });

  final DailyActivity? existingActivity;
  final String? defaultSubjectId;

  @override
  State<_ActivityFormContent> createState() => _ActivityFormContentState();
}

class _ActivityFormContentState extends State<_ActivityFormContent> {
  static const _durationPresets = [15, 30, 45, 60, 90, 120];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;

  late String _selectedSubjectId;
  late ActivityType _selectedType;
  late TimeOfDay _startTime;
  late int _durationMinutes;

  bool get _isEditing => widget.existingActivity != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingActivity;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');

    if (existing != null && SubjectCatalog.findById(existing.subjectId) != null) {
      _selectedSubjectId = existing.subjectId;
    } else if (widget.defaultSubjectId != null &&
        SubjectCatalog.findById(widget.defaultSubjectId!) != null) {
      _selectedSubjectId = widget.defaultSubjectId!;
    } else {
      _selectedSubjectId = SubjectCatalog.all.first.id;
    }

    _selectedType = existing?.type ?? ActivityType.practice;
    _startTime = existing != null
        ? TimeOfDay(hour: existing.startHour, minute: existing.startMinute)
        : const TimeOfDay(hour: 10, minute: 0);
    _durationMinutes = existing?.durationMinutes ?? 45;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null) {
      setState(() => _startTime = picked);
    }
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      ActivityFormResult(
        title: _titleController.text.trim(),
        subjectId: _selectedSubjectId,
        startHour: _startTime.hour,
        startMinute: _startTime.minute,
        durationMinutes: _durationMinutes,
        type: _selectedType,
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
                  _isEditing ? 'Edit Study Activity' : 'Add Daily Activity',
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
                    labelText: 'Activity Title',
                    hintText: 'e.g. Solve Chapter 3 practice set',
                    prefixIcon: Icon(Icons.task_alt_rounded),
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return 'Please enter an activity title';
                    }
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
                  'Activity Type',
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
                    for (final type in ActivityType.values)
                      ChoiceChip(
                        avatar: Icon(
                          type.icon,
                          size: 15,
                          color: _selectedType == type
                              ? theme.colorScheme.onSecondaryContainer
                              : type.color,
                        ),
                        label: Text(type.label),
                        selected: _selectedType == type,
                        onSelected: (_) => setState(() => _selectedType = type),
                      ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingMd),
                // Start time selector.
                OutlinedButton.icon(
                  onPressed: _pickTime,
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                  ),
                  icon: const Icon(Icons.schedule_rounded),
                  label: Text('Start Time: ${_startTime.format(context)}'),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                Text(
                  'Duration',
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
                    for (final mins in _durationPresets)
                      ChoiceChip(
                        label: Text(_formatDuration(mins)),
                        selected: _durationMinutes == mins,
                        onSelected: (_) =>
                            setState(() => _durationMinutes = mins),
                      ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingMd),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'Key topics or links for this session...',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingLg),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: Icon(_isEditing ? Icons.save_rounded : Icons.add_rounded),
                  label: Text(_isEditing ? 'Save Changes' : 'Add Activity'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
