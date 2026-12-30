import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/materials/data/materials_repository.dart';
import 'package:study_circle/features/materials/domain/models/study_material.dart';
import 'package:study_circle/features/materials/presentation/screens/add_material_screen.dart';
import 'package:study_circle/features/materials/presentation/screens/study_materials_screen.dart';

void main() {
  group('MaterialsRepository', () {
    late SharedPreferences prefs;
    late MaterialsRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = MaterialsRepository(LocalStorageService(prefs));
    });

    test('loads seeded documents organized across subjects', () {
      final materials = repo.loadMaterials();
      expect(materials.length, greaterThanOrEqualTo(6));
      expect(materials.any((m) => m.subjectId == 'algorithms'), isTrue);
      expect(materials.any((m) => m.subjectId == 'mathematics'), isTrue);
    });

    test('adds, bookmarks, and enforces owner-only delete', () async {
      final created = await repo.addMaterial(
        subjectId: 'physics',
        title: 'Thermodynamics Formula Deck',
        description: 'Key laws and entropy derivations.',
        kind: MaterialKind.cheatSheet,
        fileName: 'thermo_cheatsheet.pdf',
        fileExtension: 'pdf',
        fileSizeBytes: 51200,
        uploadedById: 'u_priya',
        uploadedByName: 'Priya Sharma',
      );

      expect(repo.loadMaterials().first.id, created.id);

      final bookmarked = await repo.toggleBookmark(created.id);
      expect(
        bookmarked.firstWhere((m) => m.id == created.id).isBookmarked,
        isTrue,
      );

      expect(
        () => repo.deleteMaterial(materialId: created.id, userId: 'other_user'),
        throwsA(isA<MaterialException>()),
      );

      final afterDelete = await repo.deleteMaterial(
        materialId: created.id,
        userId: 'u_priya',
      );
      expect(afterDelete.any((m) => m.id == created.id), isFalse);
    });
  });

  testWidgets('StudyMaterialsScreen organizes by subject and opens viewer sheet',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: StudyMaterialsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Study Materials'), findsOneWidget);
    expect(find.text('Algorithms & DS'), findsWidgets);
    expect(find.text('Graph Algorithms Lecture Deck'), findsOneWidget);

    // Filter by Saved documents.
    await tester.tap(find.text('Saved (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Graph Algorithms Lecture Deck'), findsOneWidget);
    expect(find.text('Algorithms Midterm Past Paper (2025)'), findsNothing);

    // Tap a document to open the viewer sheet.
    await tester.tap(find.text('Graph Algorithms Lecture Deck'));
    await tester.pumpAndSettle();
    expect(find.text('graph_algorithms_slides.pdf'), findsOneWidget);
    expect(find.text('Remove Saved'), findsOneWidget);
  });

  testWidgets('AddMaterialScreen validates empty form before uploading', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await AuthRepository(LocalStorageService(prefs)).register(
      fullName: 'Priya Sharma',
      email: 'priya@university.edu',
      department: 'Computer Science',
      yearLevel: '3rd Year',
      password: 'StudyPass12!',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: AddMaterialScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final scroll = find
        .descendant(
          of: find.byType(AddMaterialScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    final pos = tester.state<ScrollableState>(scroll).position;
    pos.jumpTo(pos.maxScrollExtent);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Add Document'));
    await tester.pumpAndSettle();

    pos.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text('Please enter a document title'), findsOneWidget);
  });
}
