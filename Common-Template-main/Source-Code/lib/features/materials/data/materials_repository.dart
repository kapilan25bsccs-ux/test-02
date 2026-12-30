import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/materials/domain/models/study_material.dart';

/// User-facing exception thrown for study material operations.
class MaterialException implements Exception {
  const MaterialException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Offline-first repository persisting subject-organized study documents.
class MaterialsRepository {
  MaterialsRepository(this._storage);

  final LocalStorageService _storage;

  List<StudyMaterial> loadMaterials() {
    final raw = _storage.getString(AppConstants.studyMaterialsKey);
    if (raw == null || raw.isEmpty) {
      return _seedMaterials();
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(StudyMaterial.fromJson)
          .toList()
        ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
    } on FormatException {
      return _seedMaterials();
    }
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
    final materials = loadMaterials();
    final created = StudyMaterial(
      id: _generateId(),
      subjectId: subjectId,
      title: title.trim(),
      description: description.trim(),
      kind: kind,
      fileName: fileName.trim(),
      uploadedById: uploadedById,
      uploadedByName: uploadedByName,
      uploadedAt: DateTime.now(),
      fileSizeBytes: fileSizeBytes,
      fileExtension: fileExtension,
      fileBase64: fileBase64,
    );

    final updated = [created, ...materials];
    await _saveAll(updated);
    return created;
  }

  Future<List<StudyMaterial>> toggleBookmark(String materialId) async {
    final materials = loadMaterials();
    final index = materials.indexWhere((m) => m.id == materialId);
    if (index == -1) return materials;

    materials[index] = materials[index].copyWith(
      isBookmarked: !materials[index].isBookmarked,
    );
    await _saveAll(materials);
    return materials;
  }

  Future<List<StudyMaterial>> deleteMaterial({
    required String materialId,
    required String userId,
  }) async {
    final materials = loadMaterials();
    final index = materials.indexWhere((m) => m.id == materialId);
    if (index == -1) return materials;

    if (materials[index].uploadedById != userId) {
      throw const MaterialException(
        'Only the uploader can delete this document.',
      );
    }

    materials.removeAt(index);
    await _saveAll(materials);
    return materials;
  }

  Future<void> _saveAll(List<StudyMaterial> materials) async {
    final encoded = jsonEncode(materials.map((m) => m.toJson()).toList());
    await _storage.setString(AppConstants.studyMaterialsKey, encoded);
  }

  String _generateId() {
    final random = Random.secure();
    final bytes = List<int>.generate(8, (_) => random.nextInt(256));
    return 'mat_${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  List<StudyMaterial> _seedMaterials() {
    final now = DateTime.now();
    return [
      StudyMaterial(
        id: 'seed_mat_1',
        subjectId: 'algorithms',
        title: 'Graph Algorithms Lecture Deck',
        description:
            'Complete slide deck covering BFS, DFS, topological sort, Dijkstra, and Bellman-Ford.',
        kind: MaterialKind.slides,
        fileName: 'graph_algorithms_slides.pdf',
        fileExtension: 'pdf',
        fileSizeBytes: 2450000,
        uploadedById: 'm1',
        uploadedByName: 'Aarav Mehta',
        uploadedAt: now.subtract(const Duration(hours: 6)),
        isBookmarked: true,
      ),
      StudyMaterial(
        id: 'seed_mat_2',
        subjectId: 'algorithms',
        title: 'Algorithms Midterm Past Paper (2025)',
        description:
            'Solved midterm question paper with time-complexity grading rubric.',
        kind: MaterialKind.pastPaper,
        fileName: 'algo_midterm_2025.pdf',
        fileExtension: 'pdf',
        fileSizeBytes: 420000,
        uploadedById: 'm7',
        uploadedByName: 'Ananya Das',
        uploadedAt: now.subtract(const Duration(days: 2)),
      ),
      StudyMaterial(
        id: 'seed_mat_3',
        subjectId: 'mathematics',
        title: 'Linear Algebra Quick Reference',
        description:
            'One-page cheat sheet for determinants, rank-nullity, orthogonality, and eigenvalues.',
        kind: MaterialKind.cheatSheet,
        fileName: 'linear_algebra_cheatsheet.pdf',
        fileExtension: 'pdf',
        fileSizeBytes: 185000,
        uploadedById: 'm2',
        uploadedByName: 'Neha Verma',
        uploadedAt: now.subtract(const Duration(hours: 14)),
        isBookmarked: true,
      ),
      StudyMaterial(
        id: 'seed_mat_4',
        subjectId: 'mathematics',
        title: 'Vector Spaces Problem Workbook',
        description:
            '25 practice exercises with step-by-step hints on basis and span.',
        kind: MaterialKind.pdf,
        fileName: 'vector_spaces_workbook.pdf',
        fileExtension: 'pdf',
        fileSizeBytes: 640000,
        uploadedById: 'm2',
        uploadedByName: 'Neha Verma',
        uploadedAt: now.subtract(const Duration(days: 3)),
      ),
      StudyMaterial(
        id: 'seed_mat_5',
        subjectId: 'ai_ml',
        title: 'Transformers & Attention Annotated Guide',
        description:
            'Illustrated walkthrough of scaled dot-product attention and positional encoding.',
        kind: MaterialKind.pdf,
        fileName: 'transformers_guide.pdf',
        fileExtension: 'pdf',
        fileSizeBytes: 1380000,
        uploadedById: 'm4',
        uploadedByName: 'Karthik Nair',
        uploadedAt: now.subtract(const Duration(days: 1)),
      ),
      StudyMaterial(
        id: 'seed_mat_6',
        subjectId: 'mobile_dev',
        title: 'Flutter Architecture Handbook',
        description:
            'Feature-first project layout, Riverpod 3 patterns, and GoRouter navigation tips.',
        kind: MaterialKind.document,
        fileName: 'flutter_architecture.md',
        fileExtension: 'md',
        fileSizeBytes: 42000,
        uploadedById: 'm5',
        uploadedByName: 'Divya Rao',
        uploadedAt: now.subtract(const Duration(days: 1, hours: 8)),
      ),
      StudyMaterial(
        id: 'seed_mat_7',
        subjectId: 'ui_ux',
        title: 'Material 3 Design Token Kit',
        description:
            'Typography scale, spacing grid, elevation guidelines, and WCAG contrast table.',
        kind: MaterialKind.slides,
        fileName: 'm3_design_tokens.pdf',
        fileExtension: 'pdf',
        fileSizeBytes: 890000,
        uploadedById: 'm3',
        uploadedByName: 'Riya Kapoor',
        uploadedAt: now.subtract(const Duration(days: 4)),
      ),
      StudyMaterial(
        id: 'seed_mat_8',
        subjectId: 'physics',
        title: 'Optics & Waves Lab Manual',
        description:
            'Experiment procedures, error analysis formulas, and sample observation tables.',
        kind: MaterialKind.pdf,
        fileName: 'optics_lab_manual.pdf',
        fileExtension: 'pdf',
        fileSizeBytes: 760000,
        uploadedById: 'm6',
        uploadedByName: 'Rohan Iyer',
        uploadedAt: now.subtract(const Duration(days: 5)),
      ),
    ];
  }
}

final materialsRepositoryProvider = Provider<MaterialsRepository>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return MaterialsRepository(storage);
});
