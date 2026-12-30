import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';

class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shared Notes'),
      ),
      body: const EmptyStateView(
        icon: Icons.auto_stories_rounded,
        title: 'Shared Study Library',
        message: 'Browse summaries, flashcards, and resources shared '
            'across your study circles.',
      ),
    );
  }
}
