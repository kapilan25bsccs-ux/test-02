import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';

class CirclesScreen extends StatelessWidget {
  const CirclesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Circles'),
      ),
      body: const EmptyStateView(
        icon: Icons.groups_rounded,
        title: 'No Study Circles Yet',
        message: 'Create or join a study circle to share goals, notes, '
            'and progress with peers.',
      ),
    );
  }
}
