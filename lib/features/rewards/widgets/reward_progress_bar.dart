import 'package:flutter/material.dart';

import '../../../core/widgets/diamond_marker.dart';
import '../../../theme/colors.dart';
import '../../../theme/radii.dart';
import '../../../theme/typography.dart';
import '../domain/reward_milestone.dart';

/// A gold progress track with a diamond marker at each reward milestone
/// (50 / 80 / 100%). Reached markers fill and glow; the fill animates when
/// the player's points change.
class RewardProgressBar extends StatelessWidget {
  const RewardProgressBar({super.key, required this.progress, this.showLabels = true, this.trackHeight = 10});

  final RewardProgress progress;
  final bool showLabels;
  final double trackHeight;

  static const _markerSize = 18.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Inset the track by half a marker so the 100% diamond isn't clipped.
        const inset = _markerSize / 2 + 2;
        final trackWidth = constraints.maxWidth - inset * 2;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: _markerSize + 8,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    left: inset,
                    width: trackWidth,
                    child: Container(
                      height: trackHeight,
                      decoration: BoxDecoration(
                        color: AppColors.navyPanel2,
                        borderRadius: AppRadii.pillShape,
                        border: Border.all(color: AppColors.gold.withValues(alpha: 0.28)),
                      ),
                    ),
                  ),
                  Positioned(
                    left: inset,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: progress.fraction),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => Container(
                        width: trackWidth * value,
                        height: trackHeight,
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.pillShape,
                          gradient: const LinearGradient(colors: [AppColors.goldDim, AppColors.goldBright]),
                          boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 10)],
                        ),
                      ),
                    ),
                  ),
                  for (final milestone in progress.milestones)
                    Positioned(
                      left: inset + trackWidth * milestone.percent / 100 - _markerSize / 2,
                      child: DiamondMarker(
                        size: _markerSize,
                        filled: progress.isReached(milestone),
                        glow: progress.isReached(milestone),
                        borderColor: progress.isReached(milestone) ? AppColors.goldBright : AppColors.creamDim,
                        color: progress.isReached(milestone) ? AppColors.gold : AppColors.navyPanel2,
                      ),
                    ),
                ],
              ),
            ),
            if (showLabels)
              SizedBox(
                height: 20,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final milestone in progress.milestones)
                      Positioned(
                        left: inset + trackWidth * milestone.percent / 100 - 24,
                        width: 48,
                        child: Text(
                          '${milestone.percent}%',
                          textAlign: TextAlign.center,
                          style: AppTypography.body(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: progress.isReached(milestone) ? AppColors.gold : AppColors.creamDim,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
