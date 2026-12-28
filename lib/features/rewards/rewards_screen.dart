import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/widgets/app_card.dart';
import '../../core/widgets/motion.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../auth/cubit/auth_cubit.dart';
import '../events/cubit/joined_event_cubit.dart';
import '../events/cubit/joined_event_state.dart';
import '../events/data/event_repository.dart';
import '../events/data/journal_repository.dart';
import '../events/data/participant_repository.dart';
import '../events/domain/event.dart';
import '../events/domain/journal.dart';
import '../events/domain/participant.dart';
import 'domain/reward_milestone.dart';
import 'widgets/reward_card.dart';
import 'widgets/reward_progress_bar.dart';

/// Replaces the old leaderboard: instead of ranking players against each
/// other, shows how many of the event's points this player has collected
/// and the prizes unlocked at 50 / 80 / 100%.
class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthCubit>().state.user?.uid;
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Rewards', style: AppTypography.display()),
              const SizedBox(height: AppSpacing.md20),
              Expanded(
                child: BlocBuilder<JoinedEventCubit, JoinedEventState>(
                  builder: (context, state) {
                    final eventId = state.joinedEventId;
                    if (eventId == null || uid == null) {
                      return const _Message('Join an event from Home to start collecting rewards.');
                    }
                    return _RewardsBody(eventId: eventId, uid: uid);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RewardsBody extends StatelessWidget {
  const _RewardsBody({required this.eventId, required this.uid});

  final String eventId;
  final String uid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Event?>(
      stream: context.read<EventRepository>().watchEvent(eventId),
      builder: (context, eventSnapshot) {
        final event = eventSnapshot.data;
        return StreamBuilder<List<Journal>>(
          stream: context.read<JournalRepository>().watchJournals(eventId),
          builder: (context, journalsSnapshot) {
            return StreamBuilder<Participant?>(
              stream: context.read<ParticipantRepository>().watchParticipant(eventId, uid),
              builder: (context, participantSnapshot) {
                if (event == null || !journalsSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.gold));
                }
                final participant = participantSnapshot.data;
                final progress = RewardProgress.fromJournals(
                  earnedPoints: participant?.totalPoints ?? 0,
                  journals: journalsSnapshot.data!,
                  milestones: event.rewards,
                );
                if (progress.possiblePoints <= 0) {
                  return const _Message('No quests have been added to this event yet.');
                }
                return FadeSlideIn(
                  child: ListView(
                    children: [
                      _SummaryCard(progress: progress, eventEnded: !event.isLive),
                      const SizedBox(height: AppSpacing.md24),
                      Text('PRIZES', style: AppTypography.label(fontSize: 12)),
                      const SizedBox(height: AppSpacing.sm12),
                      for (var i = 0; i < progress.milestones.length; i++)
                        RewardCard(
                          rank: i + 1,
                          milestone: progress.milestones[i],
                          progress: progress,
                          claimed: participant?.rewardsClaimed.contains(progress.milestones[i].percent) ?? false,
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.progress, required this.eventEnded});

  final RewardProgress progress;
  final bool eventEnded;

  @override
  Widget build(BuildContext context) {
    final next = progress.next;
    final percent = (progress.fraction * 100).floor();
    final String hint;
    if (next == null) {
      hint = 'Every prize unlocked. Well done, expeditioner!';
    } else {
      final needed = progress.pointsNeededFor(next);
      hint = '$needed more ${needed == 1 ? 'point' : 'points'} to unlock "${next.title}".';
    }
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$percent%', style: AppTypography.display(fontSize: 34, color: AppColors.gold)),
              const Spacer(),
              Text(
                '${progress.earnedPoints} / ${progress.possiblePoints} pts',
                style: AppTypography.body(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm12),
          RewardProgressBar(progress: progress),
          const SizedBox(height: AppSpacing.sm12),
          Text(hint, style: AppTypography.body(fontSize: 15, color: AppColors.creamDim)),
          if (eventEnded) ...[
            const SizedBox(height: AppSpacing.xs8),
            Text(
              'This event has ended. Unlocked prizes can still be collected from the staff.',
              style: AppTypography.body(fontSize: 14, color: AppColors.creamDim),
            ),
          ],
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(text, style: AppTypography.body(color: AppColors.creamDim), textAlign: TextAlign.center),
    );
  }
}
