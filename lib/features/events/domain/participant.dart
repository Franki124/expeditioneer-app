import 'package:cloud_firestore/cloud_firestore.dart';

class Participant {
  const Participant({
    required this.uid,
    required this.displayName,
    required this.joinedAt,
    required this.collectedCount,
    this.lastScanAt,
    this.completedAt,
    this.totalPoints = 0,
    this.bonusPoints = 0,
    this.rewardsClaimed = const {},
  });

  final String uid;
  final String displayName;
  final DateTime joinedAt;
  final int collectedCount;
  final DateTime? lastScanAt;
  final DateTime? completedAt;
  final int totalPoints;
  final int bonusPoints;

  /// Milestone percents (50 / 80 / 100) whose prize staff have handed over,
  /// marked in the admin console.
  final Set<int> rewardsClaimed;

  factory Participant.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Participant(
      uid: doc.id,
      displayName: data['displayName'] as String? ?? 'Wanderer',
      joinedAt: (data['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      collectedCount: (data['collectedCount'] as num?)?.toInt() ?? 0,
      lastScanAt: (data['lastScanAt'] as Timestamp?)?.toDate(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      totalPoints: (data['totalPoints'] as num?)?.toInt() ?? 0,
      bonusPoints: (data['bonusPoints'] as num?)?.toInt() ?? 0,
      rewardsClaimed: ((data['rewardsClaimed'] as List?) ?? const []).whereType<num>().map((n) => n.toInt()).toSet(),
    );
  }
}
