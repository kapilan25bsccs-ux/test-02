import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:study_circle/app/router/app_router.dart';
import 'package:study_circle/core/constants/app_constants.dart';
import 'package:study_circle/core/widgets/empty_state_view.dart';
import 'package:study_circle/features/auth/data/auth_repository.dart';
import 'package:study_circle/features/auth/presentation/providers/auth_provider.dart';
import 'package:study_circle/features/circles/domain/models/chat_message.dart';
import 'package:study_circle/features/circles/domain/models/circle_member_profile.dart';
import 'package:study_circle/features/circles/domain/models/study_circle.dart';
import 'package:study_circle/features/circles/presentation/providers/chat_provider.dart';
import 'package:study_circle/features/circles/presentation/providers/circles_provider.dart';
import 'package:study_circle/features/circles/presentation/widgets/member_profile_sheet.dart';
import 'package:study_circle/features/leaderboard/data/kudos_provider.dart';
import 'package:study_circle/features/leaderboard/data/points_ledger_provider.dart';
import 'package:study_circle/features/leaderboard/domain/models/point_award.dart';
import 'package:study_circle/features/profile/presentation/widgets/profile_avatar.dart';

/// Full group chat interface for a [StudyCircle].
class CircleChatScreen extends ConsumerStatefulWidget {
  const CircleChatScreen({
    super.key,
    required this.circleId,
  });

  final String circleId;

  @override
  ConsumerState<CircleChatScreen> createState() => _CircleChatScreenState();
}

class _CircleChatScreenState extends ConsumerState<CircleChatScreen> {
  static const _quickPrompts = <String>[
    'Ready to study!',
    'Can someone share notes?',
    'Joining at the scheduled time.',
  ];

  static const _sampleReplies = <String>[
    'Count me in! I will bring my summary notes too.',
    'Great question — let us walk through it together in the session.',
    'Thanks for checking in! See everyone shortly.',
  ];

  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  int _replyCursor = 0;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _send(StudyCircle circle, String senderId, String senderName) async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    setState(() {});

    await ref.read(chatProvider.notifier).sendMessage(
          circleId: circle.id,
          senderId: senderId,
          senderName: senderName,
          text: text,
        );
    await ref.read(pointsLedgerProvider.notifier).awardPoints(
          studentId: senderId,
          studentName: senderName,
          reason: PointAwardReason.chatMessage,
          description: 'Posted in "${circle.name}" chat',
        );
    _scrollToBottom();
  }

  Future<void> _simulateIncomingReply(
    StudyCircle circle,
    List<CircleMemberProfile> members,
    String currentUserId,
  ) async {
    final peer = members.firstWhere(
      (m) => m.id != currentUserId,
      orElse: () => CircleMemberProfile(
        id: 'peer_reply',
        fullName: circle.createdByName,
        department: 'Computer Science',
        yearLevel: circle.classLevel,
        isHost: true,
        isCurrentUser: false,
      ),
    );

    final replyText = _sampleReplies[_replyCursor % _sampleReplies.length];
    _replyCursor++;

    await ref.read(chatProvider.notifier).receiveMessage(
          circleId: circle.id,
          senderId: peer.id,
          senderName: peer.fullName,
          text: replyText,
        );
    _scrollToBottom();
  }

  Future<void> _confirmDeleteMessage(
    ChatMessage message,
    String userId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text('Remove this message from the group chat?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(chatProvider.notifier).deleteMessage(
            circleId: message.circleId,
            messageId: message.id,
            userId: userId,
          );
    }
  }

  String _formatTime(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final suffix = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }

  String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDay = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(messageDay).inDays;
    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    return '${date.day}/${date.month}/${date.year}';
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final circles = ref.watch(circlesProvider);
    final user = ref.watch(authProvider).currentUser;
    final authRepository = ref.watch(authRepositoryProvider);
    final allThreads = ref.watch(chatProvider);

    StudyCircle? circle;
    for (final item in circles) {
      if (item.id == widget.circleId) {
        circle = item;
        break;
      }
    }

    if (circle == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group Chat')),
        body: const EmptyStateView(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Group Not Found',
          message: 'This study circle may have been deleted.',
        ),
      );
    }

    final resolvedCircle = circle;
    final subject = resolvedCircle.subject;
    final accent = subject?.accentColor ?? colorScheme.primary;
    final isMember = resolvedCircle.isMember(user?.id);
    final messages = allThreads[resolvedCircle.id] ?? const [];
    final members = MemberProfileDirectory.resolveMembers(
      circle: resolvedCircle,
      currentUser: user,
      authRepository: authRepository,
    );
    final memberMap = {for (final m in members) m.id: m};

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () =>
              context.push(AppRoutes.circleMembersPath(resolvedCircle.id)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    subject?.icon ?? Icons.groups_rounded,
                    color: accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resolvedCircle.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${resolvedCircle.memberCount} members • Tap for roster',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Chat options',
            onSelected: (value) {
              if (value == 'members') {
                context.push(AppRoutes.circleMembersPath(resolvedCircle.id));
              } else if (value == 'details') {
                context.push(AppRoutes.circleDetailPath(resolvedCircle.id));
              } else if (value == 'simulate' && user != null) {
                _simulateIncomingReply(resolvedCircle, members, user.id);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'members',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.people_outline_rounded),
                  title: Text('View Members'),
                ),
              ),
              const PopupMenuItem(
                value: 'details',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('Group Details'),
                ),
              ),
              if (isMember && user != null)
                const PopupMenuItem(
                  value: 'simulate',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.mark_chat_unread_outlined),
                    title: Text('Receive sample reply'),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list.
          Expanded(
            child: messages.isEmpty
                ? const EmptyStateView(
                    icon: Icons.forum_outlined,
                    title: 'Start the Conversation',
                    message:
                        'Say hello to your study group, share notes, or plan your next session.',
                  )
                : Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.spacingMd,
                          vertical: AppConstants.spacingMd,
                        ),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final msg = messages[index];
                          final isOwn = user != null && msg.senderId == user.id;
                          final showDate = index == 0 ||
                              !_isSameDay(
                                messages[index - 1].sentAt,
                                msg.sentAt,
                              );
                          final showSender = !isOwn &&
                              (index == 0 ||
                                  showDate ||
                                  messages[index - 1].senderId != msg.senderId);
                          final senderProfile = memberMap[msg.senderId];

                          return Column(
                            children: [
                              if (showDate)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppConstants.spacingSm,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          colorScheme.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      _formatDateLabel(msg.sentAt),
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              _MessageBubble(
                                message: msg,
                                isOwn: isOwn,
                                accentColor: accent,
                                showSender: showSender,
                                timeLabel: _formatTime(msg.sentAt),
                                photoBytes: senderProfile?.photoBytes,
                                onAvatarTap: senderProfile != null
                                    ? () => showMemberProfileSheet(
                                          context,
                                          member: senderProfile,
                                          circle: resolvedCircle,
                                        )
                                    : null,
                                onMarkHelpful: !isOwn
                                    ? () async {
                                        await ref
                                            .read(kudosProvider.notifier)
                                            .giveHelpfulVote(msg.senderId);
                                        await ref
                                            .read(pointsLedgerProvider.notifier)
                                            .awardPoints(
                                              studentId: msg.senderId,
                                              studentName: msg.senderName,
                                              reason: PointAwardReason
                                                  .peerHelpfulVote,
                                              description:
                                                  'Helpful message in "${resolvedCircle.name}"',
                                            );
                                        if (context.mounted) {
                                          showPointsAwardedSnackBar(
                                            context,
                                            points: PointAwardReason
                                                .peerHelpfulVote.defaultPoints,
                                            message:
                                                'Helpful vote sent to ${msg.senderName}!',
                                          );
                                        }
                                      }
                                    : null,
                                onLongPress: isOwn
                                    ? () => _confirmDeleteMessage(msg, user.id)
                                    : null,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
          ),
          // Bottom area: composer for members, or Join banner for non-members.
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: user != null && isMember
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Quick study prompts row.
                            SizedBox(
                              height: 40,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppConstants.spacingMd,
                                  vertical: 4,
                                ),
                                itemCount: _quickPrompts.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 6),
                                itemBuilder: (context, index) {
                                  final prompt = _quickPrompts[index];
                                  return ActionChip(
                                    label: Text(
                                      prompt,
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () {
                                      _messageController.text = prompt;
                                      _messageController.selection =
                                          TextSelection.fromPosition(
                                        TextPosition(offset: prompt.length),
                                      );
                                      setState(() {});
                                    },
                                  );
                                },
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppConstants.spacingMd,
                                4,
                                AppConstants.spacingSm,
                                10,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _messageController,
                                      minLines: 1,
                                      maxLines: 4,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      onChanged: (_) => setState(() {}),
                                      onSubmitted: (_) => _send(
                                        resolvedCircle,
                                        user.id,
                                        user.fullName,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Message ${resolvedCircle.name}...',
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          borderSide: BorderSide(
                                            color: colorScheme.outlineVariant,
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          borderSide: BorderSide(
                                            color: colorScheme.outlineVariant,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton.filled(
                                    tooltip: 'Send message',
                                    style: IconButton.styleFrom(
                                      backgroundColor: accent,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.square(46),
                                    ),
                                    onPressed:
                                        _messageController.text.trim().isEmpty
                                            ? null
                                            : () => _send(
                                                  resolvedCircle,
                                                  user.id,
                                                  user.fullName,
                                                ),
                                    icon: const Icon(Icons.send_rounded),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : Padding(
                          padding: const EdgeInsets.all(AppConstants.spacingMd),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  resolvedCircle.isFull
                                      ? 'This group is full. You can browse messages in read-only mode.'
                                      : 'Join this study circle to send messages to the group.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              if (user != null && !resolvedCircle.isFull) ...[
                                const SizedBox(width: AppConstants.spacingMd),
                                FilledButton.icon(
                                  onPressed: () async {
                                    await ref
                                        .read(circlesProvider.notifier)
                                        .toggleMembership(
                                          circleId: resolvedCircle.id,
                                          userId: user.id,
                                        );
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: accent,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(
                                    Icons.group_add_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Join to Chat'),
                                ),
                              ],
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isOwn,
    required this.accentColor,
    required this.showSender,
    required this.timeLabel,
    this.photoBytes,
    this.onAvatarTap,
    this.onMarkHelpful,
    this.onLongPress,
  });

  final ChatMessage message;
  final bool isOwn;
  final Color accentColor;
  final bool showSender;
  final String timeLabel;
  final Uint8List? photoBytes;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onMarkHelpful;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        top: showSender ? 10 : 3,
        bottom: 2,
      ),
      child: Row(
        mainAxisAlignment:
            isOwn ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isOwn) ...[
            if (showSender)
              GestureDetector(
                onTap: onAvatarTap,
                child: ProfileAvatar(
                  initials: message.initials,
                  photoBytes: photoBytes,
                  radius: 16,
                  showBorder: false,
                ),
              )
            else
              const SizedBox(width: 32),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isOwn ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (showSender)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 3),
                    child: Text(
                      message.senderName,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                GestureDetector(
                  onLongPress: onLongPress,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isOwn
                          ? accentColor
                          : (isDark
                              ? colorScheme.surfaceContainerHigh
                              : colorScheme.surfaceContainerHighest),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isOwn ? 18 : 4),
                        bottomRight: Radius.circular(isOwn ? 4 : 18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: isOwn
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start,
                      children: [
                        Text(
                          message.text,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isOwn ? Colors.white : colorScheme.onSurface,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              timeLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                color: isOwn
                                    ? Colors.white.withValues(alpha: 0.78)
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (!isOwn && onMarkHelpful != null) ...[
                              const SizedBox(width: 8),
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: onMarkHelpful,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.thumb_up_alt_outlined,
                                        size: 12,
                                        color: accentColor,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        'Helpful',
                                        style:
                                            theme.textTheme.labelSmall?.copyWith(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: accentColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
