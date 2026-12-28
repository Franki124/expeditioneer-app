import 'package:expeditioneer_journal/features/events/data/participant_repository.dart';
import 'package:expeditioneer_journal/features/events/domain/display_name_suggestions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('displayNameCandidates', () {
    test('offers numbered and themed variants of the name', () {
      expect(displayNameCandidates('Anna'), [
        'Anna 2',
        'Anna the Pilgrim',
        'Anna 3',
        'Anna the Wanderer',
        'Anna 4',
        'Anna 7',
      ]);
    });

    test('tidies whitespace first', () {
      expect(displayNameCandidates('  Anna   Maria ').first, 'Anna Maria 2');
    });

    test('keeps every candidate within the length limit', () {
      final candidates = displayNameCandidates('A' * maxDisplayNameLength);
      expect(candidates, isNotEmpty);
      for (final candidate in candidates) {
        expect(candidate.length, lessThanOrEqualTo(maxDisplayNameLength));
      }
    });

    test('never suggests the taken name again', () {
      final base = 'Bartholomew Wanderer 2'; // 22 chars
      for (final candidate in displayNameCandidates(base)) {
        expect(normalizeDisplayName(candidate), isNot(normalizeDisplayName(base)));
      }
    });

    test('nothing for an empty name', () {
      expect(displayNameCandidates('   '), isEmpty);
    });
  });
}
