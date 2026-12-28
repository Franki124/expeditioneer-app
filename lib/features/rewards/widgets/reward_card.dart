import 'package:flutter/material.dart';

import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/diamond_marker.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../domain/reward_milestone.dart';

/// One prize row on the Rewards tab: locked (points still needed), unlocked
/// (show staff to collect) or collected (staff marked it handed over).
class RewardCard extends StatelessWidget {
  const RewardCard({
    super.key,
    required this.milestone,
    required this.progress,
    required this.claimed,
    required this.rank,
  });

  final RewardMilestone milestone;
  final RewardProgress progress;
  final bool claimed;

  /// 1-based position, shown inside the diamond (I / II / III).
  final int rank;

  static const _numerals = ['I', 'II', 'III', 'IV', 'V'];

  @override
  Widget build(BuildContext context) {
    final reached = progress.isReached(milestone);
    final String status;
    final Color statusColor;
    if (claimed) {
      status = 'Collected';
      statusColor = AppColors.success;
    } else if (reached) {
      status = 'Unlocked! Show this screen to the staff to collect your prize.';
      statusColor = AppColors.goldBright;
    } else {
      final needed = progress.pointsNeededFor(milestone);
      status = '$needed more ${needed == 1 ? 'point' : 'points'} to unlock';
      statusColor = AppColors.creamDim;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm12),
      child: AppCard(
        highlighted: reached && !claimed,
        child: Row(
          children: [
            DiamondMarker(
              size: 40,
              filled: reached,
              glow: reached && !claimed,
              child: Text(
                rank <= _numerals.length ? _numerals[rank - 1] : '$rank',
                style: AppTypography.display(
                  fontSize: 15,
                  color: reached ? AppColors.navyDeep : AppColors.creamDim,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${milestone.percent}% OF POINTS',
                    style: AppTypography.label(fontSize: 11, color: reached ? AppColors.gold : AppColors.creamDim),
                  ),
                  const SizedBox(height: AppSpacing.xs4),
                  Text(
                    milestone.title,
                    style: AppTypography.body(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: reached ? AppColors.cream : AppColors.creamDim,
                    ),
                  ),
                  if (milestone.description.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs4),
                    Text(milestone.description, style: AppTypography.body(fontSize: 14, color: AppColors.creamDim)),
                  ],
                  const SizedBox(height: AppSpacing.xs6),
                  Text(status, style: AppTypography.body(fontSize: 14, fontWeight: FontWeight.w600, color: statusColor)),
                ],
              ),
            ),
            if (claimed) ...[
              const SizedBox(width: AppSpacing.sm12),
              const Icon(Icons.check_circle, color: AppColors.success),
            ] else if (!reached) ...[
              const SizedBox(width: AppSpacing.sm12),
              const Icon(Icons.lock_outline, color: AppColors.creamDim, size: 20),
            ],
          ],
        ),
      ),
    );
  }
}
