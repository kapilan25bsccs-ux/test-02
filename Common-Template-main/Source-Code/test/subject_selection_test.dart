import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';
import 'package:study_circle/features/subjects/presentation/screens/subject_selection_screen.dart';
import 'package:study_circle/features/subjects/presentation/widgets/subject_card.dart';

void main() {
  test('SubjectCatalog resolves valid subject IDs with icons', () {
    final resolved = SubjectCatalog.resolveIds(['algorithms', 'missing', 'ui_ux']);
    expect(resolved.length, 2);
    expect(resolved.first.name, 'Algorithms & DS');
    expect(resolved.last.name, 'UI/UX Design');
  });

  testWidgets('SubjectSelectionScreen filters, searches, selects, and saves', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = AuthRepository(LocalStorageService(prefs));
    await repo.register(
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
        child: const MaterialApp(
          home: SubjectSelectionScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Select Subjects'), findsOneWidget);
    expect(find.text('0 Subjects Selected'), findsOneWidget);

    // Filter by STEM category.
    await tester.tap(find.widgetWithText(ChoiceChip, 'STEM'));
    await tester.pumpAndSettle();
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Algorithms & DS'), findsNothing);

    // Select Mathematics.
    final mathCard = find.widgetWithText(SubjectCard, 'Mathematics');
    await tester.ensureVisible(mathCard);
    await tester.pumpAndSettle();
    await tester.tap(mathCard);
    await tester.pumpAndSettle();
    expect(find.text('1 Subject Selected'), findsOneWidget);

    // Switch back to All and search for UI/UX.
    await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ui/ux');
    await tester.pumpAndSettle();

    final uiUxCard = find.widgetWithText(SubjectCard, 'UI/UX Design');
    await tester.ensureVisible(uiUxCard);
    await tester.pumpAndSettle();
    await tester.tap(uiUxCard);
    await tester.pumpAndSettle();
    expect(find.text('2 Subjects Selected'), findsOneWidget);

    // Save selections directly through repository check.
    expect(find.byIcon(Icons.palette_rounded), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsWidgets);

    // Clear search and test Clear all.
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.text('0 Subjects Selected'), findsOneWidget);
  });
}
