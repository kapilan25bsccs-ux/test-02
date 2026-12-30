import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/theme/app_colors.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/circles/presentation/providers/chat_provider.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/leaderboard/data/kudos_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/helpfulness_entry.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/materials/presentation/providers/materials_provider.dart';
import 'package:study_circle/features/notes/presentation/providers/notes_provider.dart';
import 'package:study_circle/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:study_circle/features/sessions/presentation/providers/sessions_provider.dart';

/// Ranks students by helpfulness points earned through sharing notes, materials,
/// hosting sessions, group discussions, and receiving peer endorsements.
class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final user = ref.watch(authProvider).currentUser;
    final notes = ref.watch(notesProvider);
    final materials = ref.watch(materialsProvider);
    final sessions = ref.watch(sessionsProvider);
    final circles = ref.watch(circlesProvider);
    final chatThreads = ref.watch(chatProvider);
    final extraKudos = ref.watch(kudosProvider);
    final awards = ref.watch(pointsLedgerProvider);
    final bonusPoints =
        ref.read(pointsLedgerProvider.notifier).bonusPointsByStudent();

    final rankings = HelpfulnessCalculator.buildRankings(
      currentUser: user,
      notes: notes,
      materials: materials,
      sessions: sessions,
      circles: circles,
      chatThreads: chatThreads,
      extraKudos: extraKudos,
      extraBonusPoints: bonusPoints,
    );

    final topThree = rankings.take(3).toList();
    StudentHelpfulnessEntry? currentUserEntry;
    for (final entry in rankings) {
      if (entry.isCurrentUser) {
        currentUserEntry = entry;
        break;
      }
    }

    final heroGradient = isDark
        ? const [
            AppColors.splashStartDark,
            AppColors.splashMidDark,
            AppColors.splashEndDark,
          ]
        : const [
            AppColors.splashStartLight,
            AppColors.splashMidLight,
            AppColors.splashEndLight,
          ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Helpfulness Ranking'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              AppConstants.spacingXl,
            ),
            children: [
              // Top-3 podium hero card.
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spacingMd,
                  AppConstants.spacingLg,
                  AppConstants.spacingMd,
                  AppConstants.spacingMd,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: heroGradient,
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.emoji_events_rounded,
                          color: Color(0xFFFCD34D),
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Top Helpers Leaderboard',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ranked by helpfulness points earned in StudyCircle',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.84),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    if (topThree.length >= 3)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: _PodiumColumn(
                              entry: topThree[1],
                              placeLabel: '#2',
                              accent: const Color(0xFFCBD5E1),
                              barHeight: 62,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PodiumColumn(
                              entry: topThree[0],
                              placeLabel: '#1',
                              accent: const Color(0xFFFCD34D),
                              barHeight: 92,
                              isChampion: true,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PodiumColumn(
                              entry: topThree[2],
                              placeLabel: '#3',
                              accent: const Color(0xFFFDBA74),
                              barHeight: 48,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              // Signed-in student's rank highlight card.
              if (currentUserEntry != null) ...[
                const SizedBox(height: AppConstants.spacingMd),
                SectionCard(
                  padding: const EdgeInsets.all(AppConstants.spacingMd),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '#${currentUserEntry.rank}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppConstants.spacingMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your Current Standing',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              currentUserEntry.breakdownSummary,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${currentUserEntry.totalPoints} pts',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spacingMd),
              // Transparent point legend.
              SectionCard(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How Helpfulness Points Are Earned',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    const Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _PointPill(
                          label: 'Host Session +${HelpfulnessWeights.sessionHosted}',
                        ),
                        _PointPill(
                          label: 'Upload Doc +${HelpfulnessWeights.materialUploaded}',
                        ),
                        _PointPill(
                          label: 'Share Note +${HelpfulnessWeights.noteShared}',
                        ),
                        _PointPill(
                          label: 'Create Circle +${HelpfulnessWeights.circleCreated}',
                        ),
                        _PointPill(
                          label: 'Complete Goal +${HelpfulnessWeights.goalCompleted}',
                        ),
                        _PointPill(
                          label: 'Finish Quiz +${HelpfulnessWeights.quizCompleted}',
                        ),
                        _PointPill(
                          label: 'Daily Activity +${HelpfulnessWeights.activityCompleted}',
                        ),
                        _PointPill(
                          label: 'Peer Kudos +${HelpfulnessWeights.peerHelpfulVote}',
                        ),
                        _PointPill(
                          label: 'Chat Message +${HelpfulnessWeights.chatMessage}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingLg),
              Text(
                'All Students (${rankings.length})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              for (var i = 0; i < rankings.length; i++) ...[
                if (i > 0) const SizedBox(height: AppConstants.spacingSm),
                _RankingCard(
                  entry: rankings[i],
                  onGiveHelpful: rankings[i].isCurrentUser
                      ? null
                      : () async {
                          await ref
                              .read(kudosProvider.notifier)
                              .giveHelpfulVote(rankings[i].studentId);
                          await ref
                              .read(pointsLedgerProvider.notifier)
                              .awardPoints(
                                studentId: rankings[i].studentId,
                                studentName: rankings[i].fullName,
                                reason: PointAwardReason.peerHelpfulVote,
                                description: 'Received helpful peer kudos',
                              );
                          if (context.mounted) {
                            showPointsAwardedSnackBar(
                              context,
                              points: HelpfulnessWeights.peerHelpfulVote,
                              message:
                                  'Awarded helpful points to ${rankings[i].fullName}!',
                            );
                          }
                        },
                ),
              ],
              if (awards.isNotEmpty) ...[
                const SizedBox(height: AppConstants.spacingLg),
                Text(
                  'Recent Point Awards',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingSm),
                SectionCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingMd,
                    vertical: AppConstants.spacingSm,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < awards.take(8).length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        _PointAwardRow(award: awards[i]),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PointAwardRow extends StatelessWidget {
  const _PointAwardRow({required this.award});

  final PointAward award;

  String _formatAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tone = award.reason.color;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(award.reason.icon, color: tone, size: 19),
          ),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  award.studentName,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${award.description} • ${_formatAgo(award.awardedAt)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '+${award.points} pts',
            style: theme.textTheme.labelLarge?.copyWith(
              color: tone,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.entry,
    required this.placeLabel,
    required this.accent,
    required this.barHeight,
    this.isChampion = false,
  });

  final StudentHelpfulnessEntry entry;
  final String placeLabel;
  final Color accent;
  final double barHeight;
  final bool isChampion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isChampion)
          const Icon(
            Icons.workspace_premium_rounded,
            color: Color(0xFFFCD34D),
            size: 24,
          ),
        const SizedBox(height: 2),
        ProfileAvatar(
          initials: entry.initials,
          photoBytes: entry.photoBytes,
          radius: isChampion ? 28 : 23,
        ),
        const SizedBox(height: 6),
        Text(
          entry.fullName.split(' ').first,
          style: theme.textTheme.labelMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          '${entry.totalPoints} pts',
          style: theme.textTheme.labelSmall?.copyWith(
            color: accent,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: barHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.24),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(color: accent.withValues(alpha: 0.6)),
          ),
          child: Text(
            placeLabel,
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _PointPill extends StatelessWidget {
  const _PointPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}

class _RankingCard extends StatelessWidget {
  const _RankingCard({
    required this.entry,
    this.onGiveHelpful,
  });

  final StudentHelpfulnessEntry entry;
  final VoidCallback? onGiveHelpful;

  Color _rankColor(int rank, ColorScheme scheme) {
    return switch (rank) {
      1 => const Color(0xFFD97706),
      2 => const Color(0xFF64748B),
      3 => const Color(0xFFB45309),
      _ => scheme.onSurfaceVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final (tierLabel, tierColor) = entry.tierBadge;
    final rankTone = _rankColor(entry.rank, colorScheme);

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        side: BorderSide(
          color: entry.isCurrentUser
              ? colorScheme.primary
              : colorScheme.outlineVariant,
          width: entry.isCurrentUser ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 30,
              child: Text(
                '#${entry.rank}',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: rankTone,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ProfileAvatar(
              initials: entry.initials,
              photoBytes: entry.photoBytes,
              radius: 22,
              showBorder: false,
            ),
            const SizedBox(width: AppConstants.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          entry.displayName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tierColor.withValues(
                            alpha: isDark ? 0.24 : 0.12,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tierLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isDark ? Colors.white : tierColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${entry.department} • ${entry.yearLevel}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.breakdownSummary,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppConstants.spacingSm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${entry.totalPoints} pts',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: rankTone,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (onGiveHelpful != null) ...[
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: onGiveHelpful,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.thumb_up_alt_outlined, size: 14),
                    label: const Text('Helpful'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
