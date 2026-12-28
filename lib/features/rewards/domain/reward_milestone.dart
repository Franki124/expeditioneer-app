import '../../events/domain/journal.dart';

/// One prize a player unlocks by collecting [percent]% of the points an
/// event offers. The percentages are fixed (50 / 80 / 100); the admin
/// console names the prizes per event in the event doc's `rewards` list.
class RewardMilestone {
  const RewardMilestone({required this.percent, required this.title, this.description = ''});

  final int percent;
  final String title;
  final String description;

  static const percents = [50, 80, 100];

  static const defaults = [
    RewardMilestone(percent: 50, title: 'First prize'),
    RewardMilestone(percent: 80, title: 'Second prize'),
    RewardMilestone(percent: 100, title: 'Third prize'),
  ];

  /// Reads an event doc's `rewards` field. Always returns the three
  /// milestones in order: a missing or blank entry falls back to its default
  /// name, so events created before rewards existed still work.
  static List<RewardMilestone> listFromData(Object? raw) {
    final entries = raw is List ? raw.whereType<Map>().toList() : const <Map>[];
    return [
      for (final fallback in defaults)
        () {
          final match = entries.where((e) => (e['percent'] as num?)?.toInt() == fallback.percent).firstOrNull;
          final title = (match?['title'] as String?)?.trim() ?? '';
          return RewardMilestone(
            percent: fallback.percent,
            title: title.isEmpty ? fallback.title : title,
            description: (match?['description'] as String?)?.trim() ?? '',
          );
        }(),
    ];
  }
}

/// How far a player is towards an event's reward milestones.
class RewardProgress {
  const RewardProgress({required this.earnedPoints, required this.possiblePoints, required this.milestones});

  /// Builds the progress for [earnedPoints] (the participant's
  /// `totalPoints`, admin bonus points included) against every point the
  /// event's quests offer. A quiz quest's `points` is already the sum of its
  /// questions' points, so summing quest points covers everything.
  factory RewardProgress.fromJournals({
    required int earnedPoints,
    required List<Journal> journals,
    required List<RewardMilestone> milestones,
  }) {
    return RewardProgress(
      earnedPoints: earnedPoints,
      possiblePoints: possiblePointsFor(journals),
      milestones: milestones,
    );
  }

  final int earnedPoints;
  final int possiblePoints;
  final List<RewardMilestone> milestones;

  static int possiblePointsFor(List<Journal> journals) =>
      journals.fold(0, (total, journal) => total + journal.points);

  /// 0.0 – 1.0. Bonus points can push the raw ratio past 1; it's capped.
  double get fraction {
    if (possiblePoints <= 0) return 0;
    return (earnedPoints / possiblePoints).clamp(0.0, 1.0);
  }

  bool isReached(RewardMilestone milestone) =>
      possiblePoints > 0 && earnedPoints * 100 >= milestone.percent * possiblePoints;

  List<RewardMilestone> get reached => milestones.where(isReached).toList();

  RewardMilestone? get next => milestones.where((m) => !isReached(m)).firstOrNull;

  /// Points still needed for [milestone], never negative.
  int pointsNeededFor(RewardMilestone milestone) {
    final target = (milestone.percent * possiblePoints / 100).ceil();
    return (target - earnedPoints).clamp(0, target);
  }
}
