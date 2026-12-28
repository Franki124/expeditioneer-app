import 'package:equatable/equatable.dart';

import '../domain/event.dart';

enum JoinCodeStatus {
  idle,
  validating,
  unknownCode,
  notActivated,
  closed,

  /// The code is valid and the player hasn't joined this event before: they
  /// pick the name other players of this event will see.
  choosingName,

  /// The name they picked was taken in this event (by someone who got there
  /// first). Back to choosing, with [JoinedEventState.nameSuggestions].
  nameTaken,
  success,
  error,
}

class JoinedEventState extends Equatable {
  const JoinedEventState({
    this.joinedEventId,
    this.joinCodeStatus = JoinCodeStatus.idle,
    this.pendingEvent,
    this.proposedName = '',
    this.nameSuggestions = const [],
  });

  final String? joinedEventId;
  final JoinCodeStatus joinCodeStatus;

  /// The event being joined while the player chooses a name for it.
  final Event? pendingEvent;

  /// The name to start the name step with: the profile name at first, or the
  /// name that just turned out to be taken.
  final String proposedName;

  /// Free names in [pendingEvent] to offer when [proposedName] is taken.
  final List<String> nameSuggestions;

  JoinedEventState copyWith({
    String? joinedEventId,
    JoinCodeStatus? joinCodeStatus,
    Event? pendingEvent,
    String? proposedName,
    List<String>? nameSuggestions,
  }) {
    return JoinedEventState(
      joinedEventId: joinedEventId ?? this.joinedEventId,
      joinCodeStatus: joinCodeStatus ?? this.joinCodeStatus,
      pendingEvent: pendingEvent ?? this.pendingEvent,
      proposedName: proposedName ?? this.proposedName,
      nameSuggestions: nameSuggestions ?? this.nameSuggestions,
    );
  }

  @override
  List<Object?> get props => [joinedEventId, joinCodeStatus, pendingEvent?.id, proposedName, nameSuggestions];
}
