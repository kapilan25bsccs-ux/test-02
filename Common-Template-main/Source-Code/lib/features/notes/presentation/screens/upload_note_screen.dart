import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/notes/presentation/providers/notes_provider.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Screen allowing students to compose and upload a study note with an optional attachment.
class UploadNoteScreen extends ConsumerStatefulWidget {
  const UploadNoteScreen({
    super.key,
    this.initialCircleId,
  });

  final String? initialCircleId;

  @override
  ConsumerState<UploadNoteScreen> createState() => _UploadNoteScreenState();
}

class _UploadNoteScreenState extends ConsumerState<UploadNoteScreen> {
  static const int _maxInlineBytes = 1500 * 1024; // ~1.5 MB safe for local storage
  static const List<String> _allowedExtensions = [
    'pdf',
    'txt',
    'md',
    'doc',
    'docx',
    'png',
    'jpg',
    'jpeg',
    'webp',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _tagsController = TextEditingController();

  String? _selectedCircleId;
  String? _attachmentName;
  String? _attachmentType;
  int? _attachmentSizeBytes;
  String? _attachmentBase64;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final circles = ref.read(circlesProvider);
    if (widget.initialCircleId != null &&
        circles.any((c) => c.id == widget.initialCircleId)) {
      _selectedCircleId = widget.initialCircleId;
    } else if (circles.isNotEmpty) {
      _selectedCircleId = circles.first.id;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
      );
      if (file == null) return;

      final size = await file.length();
      String? encoded;
      if (size != null && size <= _maxInlineBytes) {
        final bytes = await file.readAsBytes();
        encoded = base64Encode(bytes);
      } else if (size == null) {
        final bytes = await file.readAsBytes();
        if (bytes.length <= _maxInlineBytes) {
          encoded = base64Encode(bytes);
        }
      }

      if (!mounted) return;
      setState(() {
        _attachmentName = file.name;
        _attachmentType = file.extension?.toLowerCase();
        _attachmentSizeBytes = size;
        _attachmentBase64 = encoded;
      });

      if (encoded == null) {
        messenger?.showSnackBar(
          const SnackBar(
            content: Text(
              'Attached file info saved (inline preview skipped over 1.5 MB).',
            ),
          ),
        );
      }
    } on PlatformException catch (e) {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(e.message ?? 'Could not open file picker.'),
        ),
      );
    }
  }

  void _removeAttachment() {
    setState(() {
      _attachmentName = null;
      _attachmentType = null;
      _attachmentSizeBytes = null;
      _attachmentBase64 = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(authProvider).currentUser;
    final circles = ref.read(circlesProvider);
    if (user == null || _selectedCircleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a study circle first.')),
      );
      return;
    }

    StudyCircle? targetCircle;
    for (final c in circles) {
      if (c.id == _selectedCircleId) {
        targetCircle = c;
        break;
      }
    }

    final tags = _tagsController.text
        .split(',')
        .map((t) => t.trim().replaceAll('#', ''))
        .where((t) => t.isNotEmpty)
        .toList();

    setState(() => _isSaving = true);
    try {
      await ref.read(notesProvider.notifier).addNote(
            circleId: _selectedCircleId!,
            subjectId: targetCircle?.subjectId ?? SubjectCatalog.all.first.id,
            title: _titleController.text,
            content: _contentController.text,
            authorId: user.id,
            authorName: user.fullName,
            tags: tags,
            attachmentName: _attachmentName,
            attachmentType: _attachmentType,
            attachmentSizeBytes: _attachmentSizeBytes,
            attachmentBase64: _attachmentBase64,
          );

      await ref.read(pointsLedgerProvider.notifier).awardPoints(
            studentId: user.id,
            studentName: user.fullName,
            reason: PointAwardReason.noteShared,
            description: 'Shared note "${_titleController.text.trim()}"',
          );

      if (mounted) {
        showPointsAwardedSnackBar(
          context,
          points: PointAwardReason.noteShared.defaultPoints,
          message: 'Shared "${_titleController.text.trim()}"!',
        );
        context.pop();
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  String _formatBytes(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final circles = ref.watch(circlesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Study Note'),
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
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Note Details',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _titleController,
                        enabled: !_isSaving,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Note Title',
                          hintText: 'e.g. Chapter 4 Key Formulas',
                          prefixIcon: Icon(Icons.title_rounded),
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please enter a note title';
                          }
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
                          labelText: 'Share With Study Circle',
                          prefixIcon: Icon(Icons.groups_rounded),
                        ),
                        items: [
                          for (final circle in circles)
                            DropdownMenuItem(
                              value: circle.id,
                              child: Row(
                                children: [
                                  Icon(
                                    circle.subject?.icon ??
                                        Icons.menu_book_rounded,
                                    size: 18,
                                    color: circle.subject?.accentColor ??
                                        colorScheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${circle.name} (${circle.classLevel})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                        onChanged: _isSaving
                            ? null
                            : (value) =>
                                setState(() => _selectedCircleId = value),
                        validator: (value) =>
                            value == null ? 'Select a study circle' : null,
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _contentController,
                        enabled: !_isSaving,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Note Content',
                          hintText:
                              'Write your summary, key takeaways, formulas, or links...',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please write note content';
                          }
                          if (trimmed.length < 10) {
                            return 'Please add at least 10 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _tagsController,
                        enabled: !_isSaving,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Tags (optional, comma-separated)',
                          hintText: 'e.g. midterm, formulas, recap',
                          prefixIcon: Icon(Icons.tag_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                // File / image attachment card.
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Attachment (optional)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingXs),
                      Text(
                        'Attach a PDF, Markdown, text, document, or image.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      if (_attachmentName != null)
                        Container(
                          padding: const EdgeInsets.all(AppConstants.spacingSm),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer.withValues(
                              alpha: 0.55,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusMd,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.attach_file_rounded),
                              const SizedBox(width: AppConstants.spacingSm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _attachmentName!,
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (_formatBytes(_attachmentSizeBytes)
                                        .isNotEmpty)
                                      Text(
                                        _formatBytes(_attachmentSizeBytes),
                                        style: theme.textTheme.labelSmall,
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove attachment',
                                onPressed: _removeAttachment,
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        )
                      else
                        OutlinedButton.icon(
                          onPressed: _isSaving ? null : _pickAttachment,
                          icon: const Icon(Icons.upload_file_rounded),
                          label: const Text('Choose File to Attach'),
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
                      : const Icon(Icons.cloud_upload_rounded),
                  label: const Text('Upload Note'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
