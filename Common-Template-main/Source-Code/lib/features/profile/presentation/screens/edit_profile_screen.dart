import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/utils/form_validators.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/profile/presentation/widgets/photo_picker_sheet.dart';
import 'package:study_circle/features/profile/presentation/widgets/profile_avatar.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _studentIdController;
  late final TextEditingController _phoneController;
  late final TextEditingController _universityController;
  late final TextEditingController _bioController;

  late String _selectedDepartment;
  late String _selectedYear;
  late Set<String> _selectedInterests;
  String? _photoBase64;
  bool _photoChanged = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).currentUser;
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _studentIdController = TextEditingController(text: user?.studentId ?? '');
    _phoneController = TextEditingController(text: user?.phoneNumber ?? '');
    _universityController = TextEditingController(text: user?.university ?? '');
    _bioController = TextEditingController(text: user?.bio ?? '');

    _selectedDepartment = AppConstants.departments.contains(user?.department)
        ? user!.department
        : AppConstants.departments.first;
    _selectedYear = AppConstants.yearLevels.contains(user?.yearLevel)
        ? user!.yearLevel
        : AppConstants.yearLevels.first;
    _selectedInterests = Set<String>.from(user?.interests ?? const []);
    _photoBase64 = user?.photoBase64;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _studentIdController.dispose();
    _phoneController.dispose();
    _universityController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Uint8List? get _currentPhotoBytes {
    final encoded = _photoBase64;
    if (encoded == null || encoded.isEmpty) return null;
    try {
      return base64Decode(encoded);
    } on FormatException {
      return null;
    }
  }

  Future<void> _pickPhoto() async {
    final selection = await showProfilePhotoPicker(
      context,
      hasExistingPhoto: _currentPhotoBytes != null,
    );
    if (selection == null) return;

    setState(() {
      _photoChanged = true;
      _photoBase64 = selection.removed ? null : selection.photoBase64;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(authProvider.notifier).updateProfile(
          fullName: _nameController.text,
          department: _selectedDepartment,
          yearLevel: _selectedYear,
          studentId: _studentIdController.text,
          phoneNumber: _phoneController.text,
          university: _universityController.text,
          bio: _bioController.text,
          interests: _selectedInterests.toList()..sort(),
          photoBase64: _photoBase64,
          updatePhoto: _photoChanged,
        );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully')),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.currentUser;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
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
                // Profile photo editor.
                SectionCard(
                  child: Column(
                    children: [
                      ProfileAvatar(
                        initials: user?.initials ?? 'S',
                        photoBytes: _currentPhotoBytes,
                        radius: 48,
                        onEditTap: _pickPhoto,
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      Wrap(
                        spacing: AppConstants.spacingSm,
                        runSpacing: AppConstants.spacingSm,
                        alignment: WrapAlignment.center,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: authState.isLoading ? null : _pickPhoto,
                            icon: const Icon(
                              Icons.add_a_photo_outlined,
                              size: 18,
                            ),
                            label: const Text('Change Photo'),
                          ),
                          if (_currentPhotoBytes != null)
                            TextButton.icon(
                              onPressed: authState.isLoading
                                  ? null
                                  : () {
                                      setState(() {
                                        _photoChanged = true;
                                        _photoBase64 = null;
                                      });
                                    },
                              style: TextButton.styleFrom(
                                foregroundColor: colorScheme.error,
                              ),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                              ),
                              label: const Text('Remove'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                // Personal info form.
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Personal Details',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _nameController,
                        enabled: !authState.isLoading,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: FormValidators.fullName,
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        initialValue: user?.email ?? '',
                        enabled: false,
                        decoration: const InputDecoration(
                          labelText: 'Student Email (read-only)',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _studentIdController,
                        enabled: !authState.isLoading,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Student ID (optional)',
                          hintText: 'e.g. CS2024-042',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: FormValidators.optionalStudentId,
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _phoneController,
                        enabled: !authState.isLoading,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number (optional)',
                          hintText: 'e.g. +91 98765 43210',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: FormValidators.optionalPhone,
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _universityController,
                        enabled: !authState.isLoading,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'University / College (optional)',
                          prefixIcon: Icon(Icons.account_balance_outlined),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedDepartment,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Department',
                          prefixIcon: Icon(Icons.school_outlined),
                        ),
                        items: [
                          for (final dept in AppConstants.departments)
                            DropdownMenuItem(value: dept, child: Text(dept)),
                        ],
                        onChanged: authState.isLoading
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _selectedDepartment = value);
                                }
                              },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedYear,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Year of Study',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                        items: [
                          for (final year in AppConstants.yearLevels)
                            DropdownMenuItem(value: year, child: Text(year)),
                        ],
                        onChanged: authState.isLoading
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _selectedYear = value);
                                }
                              },
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      TextFormField(
                        controller: _bioController,
                        enabled: !authState.isLoading,
                        maxLines: 3,
                        maxLength: 200,
                        decoration: const InputDecoration(
                          labelText: 'About & Study Goals (optional)',
                          hintText:
                              'Tell study partners what you are working on...',
                          alignLabelWithHint: true,
                          prefixIcon: Icon(Icons.notes_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                // Study interests selector.
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Study Interests',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingXs),
                      Text(
                        'Pick topics you want to collaborate on.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      Wrap(
                        spacing: AppConstants.spacingSm,
                        runSpacing: AppConstants.spacingSm,
                        children: [
                          for (final topic in AppConstants.studyInterests)
                            FilterChip(
                              label: Text(topic),
                              selected: _selectedInterests.contains(topic),
                              onSelected: authState.isLoading
                                  ? null
                                  : (selected) {
                                      setState(() {
                                        if (selected) {
                                          _selectedInterests.add(topic);
                                        } else {
                                          _selectedInterests.remove(topic);
                                        }
                                      });
                                    },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingLg),
                FilledButton.icon(
                  onPressed: authState.isLoading ? null : _save,
                  icon: authState.isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_rounded),
                  label: const Text('Save Changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
