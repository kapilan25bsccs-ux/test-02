import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Planner'),
      ),
      body: const EmptyStateView(
        icon: Icons.event_note_rounded,
        title: 'Plan Your Study Week',
        message: 'Organize deadlines, milestones, and daily study tasks '
            'all in one place.',
      ),
    );
  }
}
