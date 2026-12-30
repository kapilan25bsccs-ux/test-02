import 'package:material_ui/material_ui.dart';

/// Represents an academic subject a student can select in StudyCircle.
class StudySubject {
  const StudySubject({
    required this.id,
    required this.name,
    required this.category,
    required this.icon,
    required this.accentColor,
    required this.tagline,
  });

  final String id;
  final String name;
  final String category;
  final IconData icon;
  final Color accentColor;
  final String tagline;
}

/// Curated catalog of student subjects with distinct icons and accent colors.
abstract final class SubjectCatalog {
  static const List<String> categories = <String>[
    'All',
    'Computing',
    'STEM',
    'Design',
    'Business',
    'Humanities',
  ];

  static const List<StudySubject> all = <StudySubject>[
    StudySubject(
      id: 'algorithms',
      name: 'Algorithms & DS',
      category: 'Computing',
      icon: Icons.account_tree_rounded,
      accentColor: Color(0xFF4F46E5),
      tagline: 'Trees, graphs & complexity',
    ),
    StudySubject(
      id: 'ai_ml',
      name: 'AI & Machine Learning',
      category: 'Computing',
      icon: Icons.psychology_rounded,
      accentColor: Color(0xFF7C3AED),
      tagline: 'Models, neural nets & NLP',
    ),
    StudySubject(
      id: 'web_dev',
      name: 'Web Development',
      category: 'Computing',
      icon: Icons.language_rounded,
      accentColor: Color(0xFF0284C7),
      tagline: 'Frontend, APIs & full-stack',
    ),
    StudySubject(
      id: 'mobile_dev',
      name: 'Mobile Apps',
      category: 'Computing',
      icon: Icons.phone_android_rounded,
      accentColor: Color(0xFF0D9488),
      tagline: 'Flutter, Android & iOS',
    ),
    StudySubject(
      id: 'databases',
      name: 'Databases & SQL',
      category: 'Computing',
      icon: Icons.storage_rounded,
      accentColor: Color(0xFF2563EB),
      tagline: 'Schema, queries & indexing',
    ),
    StudySubject(
      id: 'cybersecurity',
      name: 'Cybersecurity',
      category: 'Computing',
      icon: Icons.shield_rounded,
      accentColor: Color(0xFFDC2626),
      tagline: 'Cryptography & defense',
    ),
    StudySubject(
      id: 'mathematics',
      name: 'Mathematics',
      category: 'STEM',
      icon: Icons.functions_rounded,
      accentColor: Color(0xFF0891B2),
      tagline: 'Calculus & linear algebra',
    ),
    StudySubject(
      id: 'physics',
      name: 'Physics',
      category: 'STEM',
      icon: Icons.science_rounded,
      accentColor: Color(0xFF4338CA),
      tagline: 'Mechanics, waves & optics',
    ),
    StudySubject(
      id: 'chemistry',
      name: 'Chemistry',
      category: 'STEM',
      icon: Icons.biotech_rounded,
      accentColor: Color(0xFF059669),
      tagline: 'Organic & physical chem',
    ),
    StudySubject(
      id: 'biology',
      name: 'Biology',
      category: 'STEM',
      icon: Icons.eco_rounded,
      accentColor: Color(0xFF16A34A),
      tagline: 'Genetics & cell systems',
    ),
    StudySubject(
      id: 'ui_ux',
      name: 'UI/UX Design',
      category: 'Design',
      icon: Icons.palette_rounded,
      accentColor: Color(0xFFE11D48),
      tagline: 'Wireframes & prototyping',
    ),
    StudySubject(
      id: 'media_arts',
      name: 'Digital Media',
      category: 'Design',
      icon: Icons.movie_creation_rounded,
      accentColor: Color(0xFFDB2777),
      tagline: 'Motion, audio & graphics',
    ),
    StudySubject(
      id: 'economics',
      name: 'Economics',
      category: 'Business',
      icon: Icons.trending_up_rounded,
      accentColor: Color(0xFFD97706),
      tagline: 'Micro, macro & markets',
    ),
    StudySubject(
      id: 'finance',
      name: 'Finance & Accounting',
      category: 'Business',
      icon: Icons.account_balance_rounded,
      accentColor: Color(0xFFCA8A04),
      tagline: 'Valuation & ledgers',
    ),
    StudySubject(
      id: 'literature',
      name: 'Literature',
      category: 'Humanities',
      icon: Icons.menu_book_rounded,
      accentColor: Color(0xFF9333EA),
      tagline: 'Classics, essays & rhetoric',
    ),
    StudySubject(
      id: 'history',
      name: 'History',
      category: 'Humanities',
      icon: Icons.history_edu_rounded,
      accentColor: Color(0xFFB45309),
      tagline: 'World events & archives',
    ),
  ];

  static StudySubject? findById(String id) {
    for (final subject in all) {
      if (subject.id == id) return subject;
    }
    return null;
  }

  static List<StudySubject> resolveIds(Iterable<String> ids) {
    final resolved = <StudySubject>[];
    for (final id in ids) {
      final subject = findById(id);
      if (subject != null) resolved.add(subject);
    }
    return resolved;
  }
}
