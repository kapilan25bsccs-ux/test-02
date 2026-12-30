import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';

/// Result returned from [showProfilePhotoPicker].
class ProfilePhotoSelection {
  const ProfilePhotoSelection({
    this.photoBase64,
    this.removed = false,
  });

  final String? photoBase64;
  final bool removed;
}

/// Opens a bottom sheet letting the student pick a new photo from gallery/camera
/// or remove their current photo. Returns `null` if cancelled.
Future<ProfilePhotoSelection?> showProfilePhotoPicker(
  BuildContext context, {
  required bool hasExistingPhoto,
}) async {
  return showModalBottomSheet<ProfilePhotoSelection>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppConstants.spacingMd),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingMd,
                  vertical: AppConstants.spacingXs,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Profile Photo',
                    style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () => _pickAndPop(
                  sheetContext,
                  source: ImageSource.gallery,
                ),
              ),
              if (!kIsWeb)
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Take a Photo'),
                  onTap: () => _pickAndPop(
                    sheetContext,
                    source: ImageSource.camera,
                  ),
                ),
              if (hasExistingPhoto)
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                  title: Text(
                    'Remove Current Photo',
                    style: TextStyle(
                      color: Theme.of(sheetContext).colorScheme.error,
                    ),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(
                    const ProfilePhotoSelection(removed: true),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> _pickAndPop(
  BuildContext context, {
  required ImageSource source,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final navigator = Navigator.of(context);

  try {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 75,
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    final encoded = base64Encode(bytes);
    if (context.mounted) {
      navigator.pop(ProfilePhotoSelection(photoBase64: encoded));
    }
  } on PlatformException catch (e) {
    if (context.mounted) {
      navigator.pop();
    }
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          e.message ?? 'Could not access the selected image source.',
        ),
      ),
    );
  }
}
