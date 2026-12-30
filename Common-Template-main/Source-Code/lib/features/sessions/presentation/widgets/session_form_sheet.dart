import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/sessions/domain/models/group_session.dart';

/// Form payload returned by [showSessionFormSheet].
class SessionFormResult {
  const SessionFormResult({
    required this.circleId,
    required this.title,
    required this.description,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.locationOrLink,
  });

  final String circleId;
  final String title;
  final String description;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String locationOrLink;
}

/// Opens a modal bottom sheet to schedule a new group study session or edit an existing one,
/// complete with interactive Date Picker and Time Picker controls.
Future<SessionFormResult?> showSessionFormSheet(
  BuildContext context, {
  GroupSession? existingSession,
  String? defaultCircleId,
}) {
  return showModalBottomSheet<SessionFormResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _SessionFormContent(
      existingSession: existingSession,
      defaultCircleId: defaultCircleId,
    ),
  );
}

class _SessionFormContent extends ConsumerStatefulWidget {
  const _SessionFormContent({
    this.existingSession,
    this.defaultCircleId,
  });

  final GroupSession? existingSession;
  final String? defaultCircleId;

  @override
  ConsumerState<_SessionFormContent> createState() =>
      _SessionFormContentState();
}

class _SessionFormContentState extends ConsumerState<_SessionFormContent> {
  static const _durationPresets = [30, 45, 60, 90, 120];
  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;

  String? _selectedCircleId;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late int _durationMinutes;

  bool get _isEditing => widget.existingSession != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSession;
    final circles = ref.read(circlesProvider);

    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');
    _locationController =
        TextEditingController(text: existing?.locationOrLink ?? '');

    if (existing != null && circles.any((c) => c.id == existing.circleId)) {
      _selectedCircleId = existing.circleId;
    } else if (widget.defaultCircleId != null &&
        circles.any((c) => c.id == widget.defaultCircleId)) {
      _selectedCircleId = widget.defaultCircleId;
    } else if (circles.isNotEmpty) {
      _selectedCircleId = circles.first.id;
    }

    if (existing != null) {
      _selectedDate = DateTime(
        existing.scheduledAt.year,
        existing.scheduledAt.month,
        existing.scheduledAt.day,
      );
      _selectedTime = TimeOfDay(
        hour: existing.scheduledAt.hour,
        minute: existing.scheduledAt.minute,
      );
      _durationMinutes = existing.durationMinutes;
    } else {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      _selectedDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
      _selectedTime = const TimeOfDay(hour: 18, minute: 0);
      _durationMinutes = 60;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final initialDate =
        _selectedDate.isBefore(firstDate) ? firstDate : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 2, now.month, now.day),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  String _formatDate(DateTime date) =>
      '${_monthNames[date.month - 1]} ${date.day}, ${date.year}';

  String _formatDuration(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  void _submit() {
    if (!_formKey.currentState!.validate() || _selectedCircleId == null) return;

    final scheduledAt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    Navigator.of(context).pop(
      SessionFormResult(
        circleId: _selectedCircleId!,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        scheduledAt: scheduledAt,
        durationMinutes: _durationMinutes,
        locationOrLink: _locationController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final circles = ref.watch(circlesProvider);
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
                  _isEditing ? 'Edit Group Session' : 'Schedule Group Session',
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
                    labelText: 'Session Title',
                    hintText: 'e.g. Midterm Review Sprint',
                    prefixIcon: Icon(Icons.event_note_rounded),
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) return 'Please enter a session title';
                    if (trimmed.length < 3) {
                      return 'Title must be at least 3 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppConstants.spacingMd),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCircleId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Study Circle',
                    prefixIcon: Icon(Icons.groups_rounded),
                  ),
                  items: [
                    for (final circle in circles)
                      DropdownMenuItem(
                        value: circle.id,
                        child: Row(
                          children: [
                            Icon(
                              circle.subject?.icon ?? Icons.menu_book_rounded,
                              size: 18,
                              color: circle.subject?.accentColor ??
                                  colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                circle.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _selectedCircleId = value),
                  validator: (value) =>
                      value == null ? 'Please select a study circle' : null,
                ),
                const SizedBox(height: AppConstants.spacingMd),
                // Date & Time selection row.
                Text(
                  'Date & Time',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingXs),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        style: OutlinedButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                        ),
                        icon: const Icon(Icons.calendar_today_rounded, size: 18),
                        label: Text(
                          _formatDate(_selectedDate),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppConstants.spacingSm),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickTime,
                        style: OutlinedButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                        ),
                        icon: const Icon(Icons.schedule_rounded, size: 18),
                        label: Text(
                          _selectedTime.format(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingMd),
                Text(
                  'Duration',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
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
                  controller: _locationController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Location or Meeting Link',
                    hintText: 'e.g. Library Room 204 or Google Meet',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a room or meeting link';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppConstants.spacingMd),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Agenda / Notes (optional)',
                    hintText: 'Topics to cover or prep work...',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingLg),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: Icon(
                    _isEditing ? Icons.save_rounded : Icons.event_available_rounded,
                  ),
                  label: Text(
                    _isEditing ? 'Save Changes' : 'Schedule Session',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
