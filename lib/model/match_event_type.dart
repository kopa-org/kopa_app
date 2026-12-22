enum MatchEventType {
  goal,
  yellowCard,
  redCard,
  substitution,
  penaltyKick,

  /// A goal scored by the other team. It has no player.
  opponentGoal,
}

extension MatchEventTypeWire on MatchEventType {
  String get wire => const {
        MatchEventType.goal: 'GOAL',
        MatchEventType.yellowCard: 'YELLOW_CARD',
        MatchEventType.redCard: 'RED_CARD',
        MatchEventType.substitution: 'SUBSTITUTION',
        MatchEventType.penaltyKick: 'PENALTY_KICK',
        MatchEventType.opponentGoal: 'OPPONENT_GOAL',
      }[this]!;

  /// Whether the event is about one of the team's own players.
  bool get hasPlayer => this != MatchEventType.opponentGoal;

  /// Whether a second player can be added: the assist of a goal, or the
  /// player going off in a substitution.
  bool get hasSecondPlayer =>
      this == MatchEventType.goal || this == MatchEventType.substitution;

  /// A substitution needs both players; an assist is optional.
  bool get requiresSecondPlayer => this == MatchEventType.substitution;
}

/// The type for an API value, or null for one this app version does not know.
MatchEventType? matchEventTypeFromWire(Object? wire) {
  for (final type in MatchEventType.values) {
    if (type.wire == wire) return type;
  }
  return null;
}
