import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/materials/domain/models/study_material.dart';
import 'package:study_circle/features/materials/presentation/providers/materials_provider.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Form screen allowing students to upload a study document under a specific subject.
class AddMaterialScreen extends ConsumerStatefulWidget {
  const AddMaterialScreen({
    super.key,
    this.initialSubjectId,
  });

  final String? initialSubjectId;

  @override
  ConsumerState<AddMaterialScreen> createState() => _AddMaterialScreenState();
}

class _AddMaterialScreenState extends ConsumerState<AddMaterialScreen> {
  static const int _maxInlineBytes = 1500 * 1024;
  static const List<String> _allowedExtensions = [
    'pdf',
    'ppt',
    'pptx',
    'doc',
    'docx',
    'txt',
    'md',
    'png',
    'jpg',
    'jpeg',
    'webp',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _fileNameController = TextEditingController();

  late String _selectedSubjectId;
  MaterialKind _selectedKind = MaterialKind.pdf;
  int _fileSizeBytes = 0;
  String _fileExtension = 'pdf';
  String? _fileBase64;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).currentUser;
    if (widget.initialSubjectId != null &&
        SubjectCatalog.findById(widget.initialSubjectId!) != null) {
      _selectedSubjectId = widget.initialSubjectId!;
    } else if (user != null &&
        user.selectedSubjects.isNotEmpty &&
        SubjectCatalog.findById(user.selectedSubjects.first) != null) {
      _selectedSubjectId = user.selectedSubjects.first;
    } else {
      _selectedSubjectId = SubjectCatalog.all.first.id;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _fileNameController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
      );
      if (file == null) return;

      final size = await file.length();
      final ext = (file.extension ?? '').toLowerCase();
      String? encoded;
      if (size != null && size <= _maxInlineBytes) {
        encoded = base64Encode(await file.readAsBytes());
      } else if (size == null) {
        final bytes = await file.readAsBytes();
        if (bytes.length <= _maxInlineBytes) {
          encoded = base64Encode(bytes);
        }
      }

      if (!mounted) return;
      setState(() {
        _fileNameController.text = file.name;
        _fileExtension = ext;
        _fileSizeBytes = size ?? 0;
        _fileBase64 = encoded;
        if (ext == 'pdf') {
          _selectedKind = MaterialKind.pdf;
        } else if (ext == 'ppt' || ext == 'pptx') {
          _selectedKind = MaterialKind.slides;
        } else if (ext == 'png' ||
            ext == 'jpg' ||
            ext == 'jpeg' ||
            ext == 'webp') {
          _selectedKind = MaterialKind.image;
        } else {
          _selectedKind = MaterialKind.document;
        }
      });
    } on PlatformException catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not pick file.')),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(authProvider).currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to upload documents.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(materialsProvider.notifier).addMaterial(
            subjectId: _selectedSubjectId,
            title: _titleController.text,
            description: _descriptionController.text,
            kind: _selectedKind,
            fileName: _fileNameController.text,
            fileExtension: _fileExtension,
            fileSizeBytes: _fileSizeBytes,
            fileBase64: _fileBase64,
            uploadedById: user.id,
            uploadedByName: user.fullName,
          );

      await ref.read(pointsLedgerProvider.notifier).awardPoints(
            studentId: user.id,
            studentName: user.fullName,
            reason: PointAwardReason.materialUploaded,
            description: 'Uploaded "${_titleController.text.trim()}"',
          );

      if (mounted) {
        showPointsAwardedSnackBar(
          context,
          points: PointAwardReason.materialUploaded.defaultPoints,
          message: 'Uploaded "${_titleController.text.trim()}"!',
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Study Material'),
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
                        'Document Details',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _titleController,
                        enabled: !_isSaving,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Document Title',
                          hintText: 'e.g. Chapter 5 Lecture Slides',
                          prefixIcon: Icon(Icons.title_rounded),
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please enter a document title';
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
                          prefixIcon: Icon(Icons.folder_outlined),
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
                      Text(
                        'Document Type',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      Wrap(
                        spacing: AppConstants.spacingSm,
                        runSpacing: AppConstants.spacingSm,
                        children: [
                          for (final kind in MaterialKind.values)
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
                              onSelected: _isSaving
                                  ? null
                                  : (_) =>
                                      setState(() => _selectedKind = kind),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _descriptionController,
                        enabled: !_isSaving,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText:
                              'Briefly describe what topics this document covers...',
                          alignLabelWithHint: true,
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Please add a short description';
                          }
                          return null;
                        },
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
                        'File',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _fileNameController,
                        enabled: !_isSaving,
                        decoration: const InputDecoration(
                          labelText: 'File Name',
                          hintText: 'e.g. chapter5_slides.pdf',
                          prefixIcon: Icon(Icons.insert_drive_file_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please pick a file or enter a file name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      OutlinedButton.icon(
                        onPressed: _isSaving ? null : _pickFile,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: const Text('Browse Device Files'),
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
                  label: const Text('Add Document'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
