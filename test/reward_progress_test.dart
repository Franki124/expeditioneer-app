import 'package:expeditioneer_journal/features/events/domain/journal.dart';
import 'package:expeditioneer_journal/features/rewards/domain/reward_milestone.dart';
import 'package:flutter_test/flutter_test.dart';

Journal _quest(String id, int points, {String type = QuestType.journal}) =>
    Journal(id: id, title: id, blurb: '', order: 0, artUrl: '', type: type, points: points);

void main() {
  final journals = [_quest('a', 10), _quest('b', 30), _quest('quiz', 60, type: QuestType.quiz)];

  RewardProgress progressFor(int earned) => RewardProgress.fromJournals(
        earnedPoints: earned,
        journals: journals,
        milestones: RewardMilestone.defaults,
      );

  test('possible points sum every quest, quizzes included', () {
    expect(progressFor(0).possiblePoints, 100);
  });

  test('milestones unlock at 50, 80 and 100 percent', () {
    expect(progressFor(49).reached, isEmpty);
    expect(progressFor(50).reached.map((m) => m.percent), [50]);
    expect(progressFor(80).reached.map((m) => m.percent), [50, 80]);
    expect(progressFor(100).reached.map((m) => m.percent), [50, 80, 100]);
    expect(progressFor(100).next, isNull);
  });

  test('points needed and fraction', () {
    final progress = progressFor(45);
    expect(progress.next!.percent, 50);
    expect(progress.pointsNeededFor(progress.next!), 5);
    expect(progressFor(150).fraction, 1.0);
  });

  test('odd totals round the target up', () {
    final progress = RewardProgress.fromJournals(
      earnedPoints: 7,
      journals: [_quest('a', 15)],
      milestones: RewardMilestone.defaults,
    );
    // 50% of 15 is 7.5, so 7 points is not enough.
    expect(progress.isReached(RewardMilestone.defaults.first), isFalse);
    expect(progress.pointsNeededFor(RewardMilestone.defaults.first), 1);
  });

  test('an event with no quests reaches nothing', () {
    final progress = RewardProgress.fromJournals(earnedPoints: 10, journals: const [], milestones: RewardMilestone.defaults);
    expect(progress.reached, isEmpty);
    expect(progress.fraction, 0);
  });

  test('rewards field falls back to default names', () {
    final milestones = RewardMilestone.listFromData([
      {'percent': 80, 'title': 'Monastery honey', 'description': 'A jar from the abbey shop'},
      {'percent': 100, 'title': '  '},
    ]);
    expect(milestones.map((m) => m.title), ['First prize', 'Monastery honey', 'Third prize']);
    expect(milestones[1].description, 'A jar from the abbey shop');
    expect(RewardMilestone.listFromData(null).length, 3);
  });
}
