import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';

class FocusScreen extends StatelessWidget {
  const FocusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus'),
      ),
      body: const EmptyStateView(
        icon: Icons.timer_rounded,
        title: 'Focus Timer',
        message: 'Deep work sessions and Pomodoro tracking will live here.',
      ),
    );
  }
}
