class ExternalPlayerDetails {
  final int id;
  final int eventId;
  final String name;

  /// From the team's saved loan players; used to text the player.
  final String? phone;

  /// The team's saved loan player this one was added from.
  final int? savedPlayerId;
  final int? lineupSlot;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ExternalPlayerDetails({
    required this.id,
    required this.eventId,
    required this.name,
    this.phone,
    this.savedPlayerId,
    this.lineupSlot,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ExternalPlayerDetails.fromJson(Map<String, dynamic> json) {
    return ExternalPlayerDetails(
      id: json['id'],
      eventId: json['event_id'],
      name: json['name'],
      phone: _nonEmpty(json['phone']),
      savedPlayerId: json['saved_player_id'] as int?,
      lineupSlot: json['lineup_slot'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }
}

/// A loan player the team has used before, kept so they can be added to a
/// new match without typing them in again.
class SavedExternalPlayer {
  final int id;
  final String name;
  final String? phone;

  const SavedExternalPlayer({
    required this.id,
    required this.name,
    this.phone,
  });

  factory SavedExternalPlayer.fromJson(Map<String, dynamic> json) {
    return SavedExternalPlayer(
      id: json['id'] as int,
      name: json['name'] as String,
      phone: _nonEmpty(json['phone']),
    );
  }
}

String? _nonEmpty(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}
