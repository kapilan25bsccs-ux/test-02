import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/app/app.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/core/widgets/study_circle_logo.dart';

void main() {
  testWidgets(
      'StudyCircle splash transitions to modern home with working navigation',
      (WidgetTester tester) async {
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

    expect(find.text('Keep your momentum going'), findsOneWidget);
    expect(find.text('Explore Features'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);

    final verticalScroll = find.byType(Scrollable).first;

    // Scroll to Today's Study Plan and toggle a task interactively.
    await tester.scrollUntilVisible(
      find.text('Complete matrix practice set'),
      200,
      scrollable: verticalScroll,
    );
    await tester.ensureVisible(find.text('Complete matrix practice set'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete matrix practice set'));
    await tester.pumpAndSettle();

    // Scroll back up to verify live Hero & stat updates and test Planner/Notes navigation.
    await tester.scrollUntilVisible(
      find.text('2 of 3 study tasks completed today'),
      -200,
      scrollable: verticalScroll,
    );
    expect(find.text('2 of 3 study tasks completed today'), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);

    // Navigate to Planner via pushed route and return.
    await tester.scrollUntilVisible(
      find.text('Study Planner'),
      200,
      scrollable: verticalScroll,
    );
    await tester.ensureVisible(find.text('Study Planner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study Planner'));
    await tester.pumpAndSettle();
    expect(find.text('Plan Your Study Week'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Navigate to Shared Notes via pushed route and return.
    await tester.ensureVisible(find.text('Shared Notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shared Notes'));
    await tester.pumpAndSettle();
    expect(find.text('Shared Study Library'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Navigate through bottom navigation shell branches.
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
