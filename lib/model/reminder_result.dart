/// What came of a nudge ("Skub") or a fine reminder ("Påmind").
class ReminderResult {
  /// When the last reminder went out: this one, or the earlier one that is
  /// still too recent.
  final DateTime sentAt;

  /// False when somebody already sent one a moment ago, so none was sent.
  final bool wasSent;

  const ReminderResult({required this.sentAt, required this.wasSent});
}
