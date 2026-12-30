import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/section_card.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/subjects/domain/models/study_subject.dart';

/// Interactive Pomodoro & Deep Work Focus Timer with subject tagging and points.
class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  static const _presets = <({String label, int minutes, bool isBreak})>[
    (label: '15m Sprint', minutes: 15, isBreak: false),
    (label: '25m Focus', minutes: 25, isBreak: false),
    (label: '45m Deep', minutes: 45, isBreak: false),
    (label: '5m Break', minutes: 5, isBreak: true),
  ];

  Timer? _timer;
  int _selectedPresetIndex = 1; // Default 25m Focus
  late int _totalSeconds;
  late int _remainingSeconds;
  bool _isRunning = false;
  int _completedSessions = 0;
  int _minutesFocusedToday = 0;
  late String _selectedSubjectId;

  @override
  void initState() {
    super.initState();
    _totalSeconds = _presets[_selectedPresetIndex].minutes * 60;
    _remainingSeconds = _totalSeconds;
    final user = ref.read(authProvider).currentUser;
    if (user != null &&
        user.selectedSubjects.isNotEmpty &&
        SubjectCatalog.findById(user.selectedSubjects.first) != null) {
      _selectedSubjectId = user.selectedSubjects.first;
    } else {
      _selectedSubjectId = SubjectCatalog.all.first.id;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _selectPreset(int index) {
    _timer?.cancel();
    setState(() {
      _selectedPresetIndex = index;
      _totalSeconds = _presets[index].minutes * 60;
      _remainingSeconds = _totalSeconds;
      _isRunning = false;
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }

    if (_remainingSeconds <= 0) {
      setState(() => _remainingSeconds = _totalSeconds);
    }

    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _completeSession();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _remainingSeconds = _totalSeconds;
    });
  }

  Future<void> _completeSession() async {
    final preset = _presets[_selectedPresetIndex];
    final subject = SubjectCatalog.findById(_selectedSubjectId);
    setState(() {
      _isRunning = false;
      _remainingSeconds = 0;
      if (!preset.isBreak) {
        _completedSessions++;
        _minutesFocusedToday += preset.minutes;
      }
    });

    if (!preset.isBreak) {
      final user = ref.read(authProvider).currentUser;
      if (user != null) {
        await ref.read(pointsLedgerProvider.notifier).awardPoints(
              studentId: user.id,
              studentName: user.fullName,
              reason: PointAwardReason.activityCompleted,
              description:
                  'Completed ${preset.minutes}m focus session (${subject?.name ?? 'Study'})',
            );
      }
      if (mounted) {
        showPointsAwardedSnackBar(
          context,
          points: PointAwardReason.activityCompleted.defaultPoints,
          message: '${preset.minutes}m focus session complete!',
        );
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('Break finished — ready for your next focus sprint!'),
          ),
        );
    }
  }

  String _formatClock(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final preset = _presets[_selectedPresetIndex];
    final subject = SubjectCatalog.findById(_selectedSubjectId);
    final accent = preset.isBreak
        ? const Color(0xFF0D9488)
        : (subject?.accentColor ?? colorScheme.primary);
    final progress = _totalSeconds == 0
        ? 0.0
        : ((_totalSeconds - _remainingSeconds) / _totalSeconds).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus Timer'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              AppConstants.spacingXl,
            ),
            children: [
              // Mode preset chips.
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingXs,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < _presets.length; i++)
                    ChoiceChip(
                      label: Text(_presets[i].label),
                      selected: _selectedPresetIndex == i,
                      onSelected: (_) => _selectPreset(i),
                    ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingLg),
              // Main countdown ring card.
              SectionCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingLg,
                  vertical: AppConstants.spacingXl,
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            preset.isBreak
                                ? Icons.coffee_rounded
                                : (subject?.icon ?? Icons.timer_rounded),
                            size: 16,
                            color: accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            preset.isBreak
                                ? 'Short Break'
                                : (subject?.name ?? 'Deep Focus'),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    SizedBox(
                      width: 224,
                      height: 224,
                      child: CustomPaint(
                        painter: _FocusRingPainter(
                          progress: progress,
                          trackColor: colorScheme.surfaceContainerHighest,
                          progressColor: accent,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatClock(_remainingSeconds),
                                style: theme.textTheme.displayMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -1,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _isRunning
                                    ? 'Stay focused...'
                                    : (_remainingSeconds == 0
                                        ? 'Session complete!'
                                        : 'Ready when you are'),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    // Primary controls.
                    Wrap(
                      spacing: AppConstants.spacingSm,
                      runSpacing: AppConstants.spacingSm,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _resetTimer,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Reset'),
                        ),
                        FilledButton.icon(
                          onPressed: _toggleTimer,
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 14,
                            ),
                          ),
                          icon: Icon(
                            _isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(_isRunning ? 'Pause' : 'Start'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              // Live session stats.
              Row(
                children: [
                  Expanded(
                    child: SectionCard(
                      padding: const EdgeInsets.all(AppConstants.spacingMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.check_circle_rounded, color: accent),
                          const SizedBox(height: 6),
                          Text(
                            '$_completedSessions',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Completed Sessions',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: SectionCard(
                      padding: const EdgeInsets.all(AppConstants.spacingMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            color: Color(0xFFD97706),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_minutesFocusedToday}m',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Focused Today',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (!preset.isBreak) ...[
                const SizedBox(height: AppConstants.spacingMd),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Focusing On',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedSubjectId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.menu_book_rounded),
                        ),
                        items: [
                          for (final item in SubjectCatalog.all)
                            DropdownMenuItem(
                              value: item.id,
                              child: Row(
                                children: [
                                  Icon(
                                    item.icon,
                                    size: 18,
                                    color: item.accentColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                        onChanged: _isRunning
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() => _selectedSubjectId = value);
                                }
                              },
                      ),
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

class _FocusRingPainter extends CustomPainter {
  const _FocusRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _FocusRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.trackColor != trackColor;
  }
}
