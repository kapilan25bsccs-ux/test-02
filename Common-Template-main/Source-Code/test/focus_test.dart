import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_circle/core/storage/local_storage_service.dart';
import 'package:study_circle/features/focus/presentation/screens/focus_screen.dart';

void main() {
  testWidgets('FocusScreen renders Pomodoro timer, switches presets, starts and resets',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: FocusScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Focus Timer'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);

    // Switch to 15m Sprint preset.
    await tester.tap(find.text('15m Sprint'));
    await tester.pumpAndSettle();
    expect(find.text('15:00'), findsOneWidget);

    // Start timer, advance 2 seconds, verify countdown decrements.
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('14:58'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);

    // Reset timer back to 15:00.
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('15:00'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);

    // Switch to 5m Break preset.
    await tester.tap(find.text('5m Break'));
    await tester.pumpAndSettle();
    expect(find.text('05:00'), findsOneWidget);
    expect(find.text('Short Break'), findsOneWidget);
  });
}
