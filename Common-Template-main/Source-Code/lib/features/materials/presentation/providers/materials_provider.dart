import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/features/materials/data/materials_repository.dart';
import 'package:study_circle/features/materials/domain/models/study_material.dart';

/// Holds all subject-organized study materials and exposes upload/bookmark/delete.
class MaterialsNotifier extends Notifier<List<StudyMaterial>> {
  @override
  List<StudyMaterial> build() {
    final repository = ref.watch(materialsRepositoryProvider);
    return repository.loadMaterials();
  }

  Future<StudyMaterial> addMaterial({
    required String subjectId,
    required String title,
    required String description,
    required MaterialKind kind,
    required String fileName,
    required String uploadedById,
    required String uploadedByName,
    int fileSizeBytes = 0,
    String fileExtension = '',
    String? fileBase64,
  }) async {
    final created = await ref.read(materialsRepositoryProvider).addMaterial(
          subjectId: subjectId,
          title: title,
          description: description,
          kind: kind,
          fileName: fileName,
          uploadedById: uploadedById,
          uploadedByName: uploadedByName,
          fileSizeBytes: fileSizeBytes,
          fileExtension: fileExtension,
          fileBase64: fileBase64,
        );
    state = [created, ...state];
    return created;
  }

  Future<void> toggleBookmark(String materialId) async {
    final updated =
        await ref.read(materialsRepositoryProvider).toggleBookmark(materialId);
    state = updated;
  }

  Future<void> deleteMaterial({
    required String materialId,
    required String userId,
  }) async {
    final updated = await ref.read(materialsRepositoryProvider).deleteMaterial(
          materialId: materialId,
          userId: userId,
        );
    state = updated;
  }
}

final materialsProvider =
    NotifierProvider<MaterialsNotifier, List<StudyMaterial>>(
  MaterialsNotifier.new,
);
