import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/in_app_banner.dart';
import '../../../routing/route_paths.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../events/data/journal_repository.dart';
import '../../events/domain/event.dart';
import '../../events/domain/journal.dart';
import '../../events/domain/participant.dart';
import '../domain/reward_milestone.dart';
import 'reward_progress_bar.dart';

/// Home's compact view of the reward progress. Tapping it opens the Rewards
/// tab. Also fires an [InAppBanner] the moment the player's points cross a
/// milestone while the app is open.
class RewardProgressTile extends StatefulWidget {
  const RewardProgressTile({super.key, required this.event, required this.participant});

  final Event event;
  final Participant? participant;

  @override
  State<RewardProgressTile> createState() => _RewardProgressTileState();
}

class _RewardProgressTileState extends State<RewardProgressTile> {
  late Stream<List<Journal>> _journals;

  /// Milestones already reached when last built; null until the first
  /// complete reading, so opening the app doesn't announce old prizes.
  Set<int>? _reachedPercents;

  @override
  void initState() {
    super.initState();
    _journals = context.read<JournalRepository>().watchJournals(widget.event.id);
  }

  @override
  void didUpdateWidget(RewardProgressTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.event.id != widget.event.id) {
      _journals = context.read<JournalRepository>().watchJournals(widget.event.id);
      _reachedPercents = null;
    }
  }

  void _announceNewMilestones(RewardProgress progress) {
    if (widget.participant == null) return;
    final reached = progress.reached.map((m) => m.percent).toSet();
    final previous = _reachedPercents;
    _reachedPercents = reached;
    if (previous == null) return;
    final fresh = progress.reached.where((m) => !previous.contains(m.percent)).toList();
    if (fresh.isEmpty) return;
    final milestone = fresh.last;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      InAppBanner.show(
        context,
        title: 'Prize unlocked: ${milestone.title}',
        body: 'You collected ${milestone.percent}% of the points. Open Rewards to collect it.',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Journal>>(
      stream: _journals,
      builder: (context, snapshot) {
        final journals = snapshot.data;
        if (journals == null) return const SizedBox.shrink();
        final progress = RewardProgress.fromJournals(
          earnedPoints: widget.participant?.totalPoints ?? 0,
          journals: journals,
          milestones: widget.event.rewards,
        );
        if (progress.possiblePoints <= 0) return const SizedBox.shrink();
        _announceNewMilestones(progress);
        final next = progress.next;
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm12),
          child: AppCard(
            onTap: () => context.go(RoutePaths.rewards),
            padding: const EdgeInsets.fromLTRB(AppSpacing.sm16, AppSpacing.sm12, AppSpacing.sm16, AppSpacing.xs8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.emoji_events_outlined, size: 18, color: AppColors.gold),
                    const SizedBox(width: AppSpacing.xs8),
                    Expanded(
                      child: Text(
                        next == null ? 'All prizes unlocked' : 'Next: ${next.title}',
                        style: AppTypography.body(fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${progress.earnedPoints} / ${progress.possiblePoints} pts',
                      style: AppTypography.body(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.gold),
                    ),
                    const Icon(Icons.chevron_right, size: 20, color: AppColors.creamDim),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs6),
                RewardProgressBar(progress: progress, showLabels: false, trackHeight: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}
