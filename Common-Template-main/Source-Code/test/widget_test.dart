import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/app/app.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/core/widgets/study_circle_logo.dart';

void main() {
  testWidgets('StudyCircle shows splash screen then navigates to home and tabs', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const StudyCircleApp(),
      ),
    );

    // Verify splash screen elements render first.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(StudyCircleLogo), findsOneWidget);
    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text(AppConstants.appTagline), findsOneWidget);
    expect(find.text('Preparing your workspace...'), findsOneWidget);

    // Advance past the splash duration and fade transition into Home.
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to ${AppConstants.appName}'), findsOneWidget);

    await tester.tap(find.text('Circles'));
    await tester.pumpAndSettle();
    expect(find.text('No Study Circles Yet'), findsOneWidget);

    await tester.tap(find.text('Focus'));
    await tester.pumpAndSettle();
    expect(find.text('Focus Timer'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(prefs.getString(AppConstants.themeModeKey), ThemeMode.dark.name);
  });
}
