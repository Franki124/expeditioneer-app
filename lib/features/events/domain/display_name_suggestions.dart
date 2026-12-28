/// Longest display name a player can pick for an event.
const int maxDisplayNameLength = 24;

/// Alternatives to offer when [base] is already taken in an event, best
/// first. The caller checks which of them are still free and shows the
/// first few. Pure so it can be unit tested.
List<String> displayNameCandidates(String base) {
  final trimmed = base.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (trimmed.isEmpty) return const [];

  String fit(String prefix, String suffix) {
    final room = maxDisplayNameLength - suffix.length;
    final head = prefix.length > room ? prefix.substring(0, room).trimRight() : prefix;
    return '$head$suffix';
  }

  final candidates = <String>[
    fit(trimmed, ' 2'),
    fit(trimmed, ' the Pilgrim'),
    fit(trimmed, ' 3'),
    fit(trimmed, ' the Wanderer'),
    fit(trimmed, ' 4'),
    fit(trimmed, ' 7'),
  ];
  // A long base can make two candidates collapse into the same string.
  final seen = <String>{};
  return [
    for (final candidate in candidates)
      if (candidate.toLowerCase() != trimmed.toLowerCase() && seen.add(candidate.toLowerCase())) candidate,
  ];
}
