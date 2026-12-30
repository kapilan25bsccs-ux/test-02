import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/app/app.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/core/widgets/study_circle_logo.dart';
import 'package:study_circle/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:study_circle/features/profile/presentation/screens/profile_screen.dart';

void main() {
  testWidgets(
      'StudyCircle splash -> register -> home -> logout -> login flow',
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

    // 1. Splash screen renders first.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(StudyCircleLogo), findsOneWidget);
    expect(find.text(AppConstants.appName), findsOneWidget);

    // 2. Unauthenticated splash transitions to Login screen.
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);

    // Empty login shows validation errors.
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your student email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);

    // 3. Navigate to Registration screen and create a student account.
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Join StudyCircle as a student'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full Name'),
      'Priya Sharma',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Student Email'),
      'priya@university.edu',
    );

    await tester.ensureVisible(
      find.widgetWithText(DropdownButtonFormField<String>, 'Department'),
    );
    await tester.tap(
      find.widgetWithText(DropdownButtonFormField<String>, 'Department'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Computer Science').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.widgetWithText(DropdownButtonFormField<String>, 'Year of Study'),
    );
    await tester.tap(
      find.widgetWithText(DropdownButtonFormField<String>, 'Year of Study'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('3rd Year').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.widgetWithText(TextFormField, 'Password'),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'StudyPass12!',
    );
    await tester.pumpAndSettle();
    expect(find.text('Strong'), findsOneWidget);

    await tester.ensureVisible(
      find.widgetWithText(TextFormField, 'Confirm Password'),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm Password'),
      'StudyPass12!',
    );

    final createAccountButton =
        find.widgetWithText(FilledButton, 'Create Account');
    await tester.ensureVisible(createAccountButton);
    await tester.pumpAndSettle();
    await tester.tap(createAccountButton);
    await tester.pumpAndSettle();

    // 4. Personalized Home screen loads.
    expect(find.text('Hi, Priya!'), findsOneWidget);
    expect(find.text('Keep your momentum going'), findsOneWidget);

    final verticalScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Complete matrix practice set'),
      200,
      scrollable: verticalScroll,
    );
    await tester.ensureVisible(find.text('Complete matrix practice set'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete matrix practice set'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('2 of 3 study tasks completed today'),
      -200,
      scrollable: verticalScroll,
    );
    expect(find.text('2 of 3 study tasks completed today'), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);

    // 5. Verify Student Profile, Edit Profile, theme switch, and Sign Out.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Student Profile'), findsOneWidget);
    expect(find.text('Priya Sharma'), findsOneWidget);
    expect(find.text('Computer Science'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Edit Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Profile'), findsOneWidget);

    final editScroll = find
        .descendant(
          of: find.byType(EditProfileScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.widgetWithText(TextFormField, 'Student ID (optional)'),
      200,
      scrollable: editScroll,
    );
    await tester.ensureVisible(
      find.widgetWithText(TextFormField, 'Student ID (optional)'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Student ID (optional)'),
      'CS2024-042',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone Number (optional)'),
      '+91 98765 43210',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Algorithms'),
      250,
      scrollable: editScroll,
    );
    final algorithmsChip = find.descendant(
      of: find.byType(EditProfileScreen),
      matching: find.widgetWithText(FilterChip, 'Algorithms'),
    );
    final editPosition = tester.state<ScrollableState>(editScroll).position;
    editPosition.jumpTo(editPosition.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(algorithmsChip);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Save Changes'),
      200,
      scrollable: editScroll,
    );
    final saveButton = find.text('Save Changes');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    final profileScroll = find
        .descendant(
          of: find.byType(ProfileScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('ID: CS2024-042'),
      -200,
      scrollable: profileScroll,
    );
    expect(find.text('ID: CS2024-042'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('+91 98765 43210'),
      200,
      scrollable: profileScroll,
    );
    expect(find.text('+91 98765 43210'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Algorithms'),
      200,
      scrollable: profileScroll,
    );
    expect(find.text('Algorithms'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Dark'),
      200,
      scrollable: profileScroll,
    );
    await tester.ensureVisible(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(prefs.getString(AppConstants.themeModeKey), ThemeMode.dark.name);

    await tester.scrollUntilVisible(
      find.text('Sign Out'),
      200,
      scrollable: profileScroll,
    );
    await tester.ensureVisible(find.text('Sign Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);

    // 6. Test invalid login shows error, then valid login succeeds.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Student Email'),
      'priya@university.edu',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'WrongPass1',
    );
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid email or password.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'StudyPass12!',
    );
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Hi, Priya!'), findsOneWidget);
  });
}
