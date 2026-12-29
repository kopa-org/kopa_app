import 'dart:convert';
import 'package:kopa/helpers/api_config.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/model/create_match_comand.dart';
import 'package:kopa/model/create_match_event_command.dart';
import 'package:kopa/model/event_type.dart';
import 'package:kopa/model/external_player_details.dart';
import 'package:kopa/model/register_for_unregister_from_match_command.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/reminder_result.dart';
import 'package:kopa/model/update_match_score_command.dart';
import 'package:kopa/services/api_client.dart';
import 'package:kopa/state/app_data_changes.dart';

class MatchRepository {
  static final _apiClient = ApiClient.shared;
  static Future<List<MatchDetails>>? _summaryRequest;
  static List<MatchDetails>? _summaryCache;
  static int _summaryGeneration = 0;

  static Future<List<MatchDetails>> getMatches({int? seasonId}) async {
    final url = _withSeason(Uri.parse('${ApiConfig.baseUrl}/match'), seasonId);
    final response = await _apiClient.get(url);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body)['matches'];
      return List<MatchDetails>.from(
        json.map((content) => MatchDetails.fromJson(content)),
      );
    } else if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else {
      throw Exception('Failed to fetch matches');
    }
  }

  /// Lists the team's events for the active season, or for [seasonId].
  ///
  /// Only the active season is cached; past seasons are fetched on demand so
  /// they never replace the cache other tabs rely on.
  static Future<List<MatchDetails>> getMatchSummaries({
    bool forceRefresh = false,
    int? seasonId,
  }) {
    if (seasonId != null) return _fetchMatchSummaries(seasonId: seasonId);

    final inFlight = _summaryRequest;
    if (inFlight != null) return inFlight;

    final cached = _summaryCache;
    if (!forceRefresh && cached != null) {
      return Future.value(cached);
    }

    final generation = _summaryGeneration;
    final request = _fetchMatchSummaries().then((matches) {
      final summaries = List<MatchDetails>.unmodifiable(matches);
      // A write since this request started makes its answer stale.
      if (generation == _summaryGeneration) _summaryCache = summaries;
      return summaries;
    });
    _summaryRequest = request;
    request.whenComplete(() {
      if (identical(_summaryRequest, request)) _summaryRequest = null;
    }).ignore();

    return request;
  }

  /// Drops the cached summaries, and any request already in flight, which
  /// may have been answered before the write landed.
  static void invalidateMatchSummaries() {
    _summaryGeneration++;
    _summaryCache = null;
    _summaryRequest = null;
  }

  /// Invalidates the cache and tells every listening cubit about [changes].
  static void _changed(List<AppDataChange> changes) {
    invalidateMatchSummaries();
    for (final change in changes) {
      AppDataChanges.notify(change);
    }
  }

  static Uri _withSeason(Uri url, int? seasonId) {
    if (seasonId == null) return url;
    return url.replace(queryParameters: {'season_id': '$seasonId'});
  }

  static Future<List<MatchDetails>> _fetchMatchSummaries({
    int? seasonId,
  }) async {
    final url = _withSeason(
      Uri.parse('${ApiConfig.baseUrl}/match/summaries'),
      seasonId,
    );
    final response = await _apiClient.get(url);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body)['matches'] as List<dynamic>;
      return json
          .map((content) => MatchDetails.fromJson(content))
          .toList(growable: false);
    } else if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else {
      // Keep the app usable while the client and API are on different
      // releases. The summary endpoint is an optimization; the existing
      // match endpoint remains the compatible source of truth.
      return getMatches(seasonId: seasonId);
    }
  }

  static Future<int> createMatch(
    String firstTeam,
    String secondTeam,
    DateTime date,
    String location,
    DateTime? meetingTime, {
    String? notes,
  }) async {
    return createEvent(
      type: KopaEventType.match,
      firstTeam: firstTeam,
      secondTeam: secondTeam,
      date: date,
      location: location,
      meetingTime: meetingTime,
      notes: notes,
    );
  }

  static Future<int> createTraining(
    DateTime date,
    String location, {
    String? category,
    String? notes,
  }) {
    return createEvent(
      type: KopaEventType.training,
      date: date,
      location: location,
      category: category,
      notes: notes,
    );
  }

  static Future<int> createEvent({
    required KopaEventType type,
    required DateTime date,
    required String location,
    String? firstTeam,
    String? secondTeam,
    DateTime? meetingTime,
    String? category,
    String? notes,
    List<DateTime>? occurrences,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match');

    final createEventCommand = CreateMatchCommand(
      firstTeam,
      secondTeam,
      location,
      meetingTime,
      date,
      notes,
      eventType: type,
      category: category,
      occurrences: occurrences,
    );

    final response = await _apiClient.postJson(
      url,
      body: createEventCommand.toJson(),
    );

    if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to create event');
    }

    final decodedJson = jsonDecode(response.body);
    _changed([AppDataChange.events]);

    return decodedJson['id'] ?? decodedJson['match']['id'];
  }

  static Future<void> updateTraining({
    required int id,
    required DateTime date,
    required String location,
    String? category,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/training/$id');
    final response = await _apiClient.patchJson(
      url,
      body: {
        'date': date.toUtc().toIso8601String(),
        'location': location,
        'category': category,
      },
    );

    if (response.statusCode == 200) {
      _changed([AppDataChange.events]);
      return;
    } else if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else {
      throw Exception('Failed to update training');
    }
  }

  static Future<void> deleteMatch(int id) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/$id');
    final response = await _apiClient.delete(url);

    if (response.statusCode == 200) {
      _changed([AppDataChange.events, AppDataChange.results]);
      return;
    } else if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else {
      throw Exception('Failed to delete match');
    }
  }

  static Future<MatchDetails> getMatch(int id) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/$id');
    final response = await _apiClient.get(url);

    if (response.statusCode == 200) {
      var json = jsonDecode(response.body)['match'];

      return MatchDetails.fromJson(json);
    } else if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else {
      throw Exception('Failed to fetch match');
    }
  }

  static Future<void> registerForMatch(int matchId) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/register');

    final command = RegisterForUnregisterFromEventCommand(
      eventId: matchId.toString(),
    );

    final response = await _apiClient.postJson(
      url,
      body: command.toJson(),
    );

    if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else if (response.statusCode != 200) {
      throw Exception('Failed to register for match');
    }

    _changed([AppDataChange.events]);
    return;
  }

  static Future<void> unregisterFromMatch(int matchId) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/unregister');

    final command = RegisterForUnregisterFromEventCommand(
      eventId: matchId.toString(),
    );

    final response = await _apiClient.postJson(
      url,
      body: command.toJson(),
    );

    if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else if (response.statusCode != 200) {
      throw Exception('Failed to unregister from match');
    }

    _changed([AppDataChange.events]);
    return;
  }

  static Future<void> updateMatchScore(
      int matchId, int homeTeamScore, int awayTeamScore) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/score');

    final command = UpdateMatchScoreCommand(
      eventId: matchId,
      homeTeamScore: homeTeamScore,
      awayTeamScore: awayTeamScore,
    );

    final response = await _apiClient.patchJson(
      url,
      body: command.toJson(),
    );

    if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else if (response.statusCode != 200) {
      throw Exception('Failed to upodate match score');
    }

    _changed([AppDataChange.results]);
  }

  static Future<void> updateMatchFormation(
      int matchId, String formation) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/formation');

    final response = await _apiClient.patchJson(
      url,
      body: {
        'event_id': matchId,
        'formation': formation,
      },
    );

    if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else if (response.statusCode != 200) {
      throw Exception('Failed to update match formation');
    }

    _changed([AppDataChange.events]);
  }

  static Future<MatchDetails> updateMatchLineup(
    int matchId,
    String formation,
    List<Map<String, dynamic>> lineup,
  ) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/lineup');

    final response = await _apiClient.patchJson(
      url,
      body: {
        'event_id': matchId,
        'formation': formation,
        'lineup': lineup,
      },
    );

    if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else if (response.statusCode != 200) {
      throw Exception('Failed to update match lineup');
    }

    final updatedMatch = jsonDecode(response.body)['match'];
    if (updatedMatch is! Map<String, dynamic>) {
      throw Exception('Updated match was not returned');
    }

    _changed([AppDataChange.events]);
    return MatchDetails.fromJson(updatedMatch);
  }

  static Future<MatchDetails> updateMatchLineupVisibility(
    int matchId,
    bool visible,
  ) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/lineup_visibility');

    final response = await _apiClient.patchJson(
      url,
      body: {
        'event_id': matchId,
        'lineup_visible': visible,
      },
    );

    if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else if (response.statusCode != 200) {
      throw Exception('Failed to update match lineup visibility');
    }

    final updatedMatch = jsonDecode(response.body)['match'];
    if (updatedMatch is! Map<String, dynamic>) {
      throw Exception('Updated match was not returned');
    }

    _changed([AppDataChange.events]);
    return MatchDetails.fromJson(updatedMatch);
  }

  static Future<void> updateAttendanceSelection(
    int matchId,
    int userId,
    bool isSelected,
  ) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/attendance_selection');

    final response = await _apiClient.patchJson(
      url,
      body: {
        'event_id': matchId,
        'user_id': userId,
        'is_selected': isSelected,
      },
    );

    if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else if (response.statusCode == 409 ||
        (response.statusCode == 404 &&
            response.body.contains('Attendance not found'))) {
      throw const PlayerWithdrewException();
    } else if (response.statusCode != 200) {
      throw Exception('Failed to update attendance selection');
    }

    _changed([AppDataChange.events]);
  }

  static Future<ExternalPlayerDetails> createExternalPlayer(
    int matchId,
    String name, {
    String? phone,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/external_player');
    final response = await _apiClient.postJson(
      url,
      body: {
        'event_id': matchId,
        'name': name,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
    );

    if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else if (response.statusCode != 201) {
      throw Exception('Failed to add external player');
    }

    final json = jsonDecode(response.body)['external_player'];
    if (json is! Map<String, dynamic>) {
      throw Exception('External player was not returned');
    }

    _changed([AppDataChange.events]);
    return ExternalPlayerDetails.fromJson(json);
  }

  /// Loan players the team has used before, most recently used first.
  static Future<List<SavedExternalPlayer>> getSavedExternalPlayers() async {
    final url = Uri.parse('${ApiConfig.baseUrl}/team/external_players');
    final response = await _apiClient.get(url);
    if (response.statusCode != 200) {
      throw Exception('Failed to fetch saved external players');
    }

    final players =
        jsonDecode(response.body)['external_players'] as List<dynamic>;
    return players
        .map((player) =>
            SavedExternalPlayer.fromJson(player as Map<String, dynamic>))
        .toList();
  }

  /// Removes a loan player from the team's saved list. Matches they played
  /// keep them.
  static Future<void> deleteSavedExternalPlayer(int savedPlayerId) async {
    final url =
        Uri.parse('${ApiConfig.baseUrl}/team/external_players/$savedPlayerId');
    final response = await _apiClient.delete(url);
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw Exception('Failed to delete saved external player');
    }
  }

  static Future<void> deleteExternalPlayer(int playerId) async {
    final url =
        Uri.parse('${ApiConfig.baseUrl}/match/external_player/$playerId');
    final response = await _apiClient.delete(url);
    if (response.statusCode == 409) {
      throw StateError('external_player_in_use');
    }
    if (response.statusCode != 200) {
      throw Exception('Failed to delete external player');
    }
    _changed([AppDataChange.events]);
  }

  static Future<List<int>> createMatchEvents(
      List<CreateMatchEventCommand> createMatchEventCommands) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/event');

    final response = await _apiClient.postJson(
      url,
      body: createMatchEventCommands.map((e) => e.toJson()).toList(),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to create match');
    }

    var jsonDecoded = jsonDecode(response.body);
    _changed([AppDataChange.results]);

    return _parseIds(jsonDecoded);
  }

  static Future<void> reorderMatchEvents(
    int eventId,
    List<int> matchEventIds,
  ) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/events/order');
    final response = await _apiClient.patchJson(
      url,
      body: {
        'event_id': eventId,
        'match_event_ids': matchEventIds,
      },
    );

    if (response.statusCode == 200) {
      _changed([AppDataChange.results]);
      return;
    } else if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else {
      throw Exception('Failed to reorder match events');
    }
  }

  static Future<bool> deleteMatchEvent(int matchEventId) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/match/event/$matchEventId');

    final response = await _apiClient.delete(url);

    if (response.statusCode == 200) {
      _changed([AppDataChange.results]);
      return true;
    } else if (response.statusCode == 401) {
      throw Exception('Unauthorized. Please log in again.');
    } else {
      throw Exception('Failed to delete match event');
    }
  }

  static List<int> _parseIds(dynamic decoded) {
    if (decoded == null) return const [];

    // { ids: [...] }
    if (decoded is Map<String, dynamic>) {
      if (decoded['ids'] is List) {
        return (decoded['ids'] as List).map(_toInt).toList();
      }
      if (decoded['id'] != null) {
        return [_toInt(decoded['id'])];
      }
      if (decoded['data'] is List) {
        final List data = decoded['data'];
        return data
            .whereType<Map>()
            .where((m) => m['id'] != null)
            .map((m) => _toInt(m['id']))
            .toList();
      }
    }

    // [ {id: 1}, {id: 2} ] or [1,2]
    if (decoded is List) {
      if (decoded.isEmpty) return const [];
      if (decoded.first is int || decoded.first is String) {
        return decoded.map(_toInt).toList();
      }
      return decoded
          .whereType<Map>()
          .where((m) => m['id'] != null)
          .map((m) => _toInt(m['id']))
          .toList();
    }

    return const [];
  }

  static int _toInt(dynamic v) => v is int ? v : int.parse(v.toString());

  /// "Skub": reminds the players who have not answered. Leaders only.
  static Future<ReminderResult> nudgePlayers(int matchId) async {
    final response = await _apiClient.postJson(
      Uri.parse('${ApiConfig.baseUrl}/match/$matchId/nudge'),
    );
    // 409: one was sent a moment ago, and the answer says when.
    if (response.statusCode != 200 && response.statusCode != 409) {
      throw Exception('Failed to send the reminder');
    }
    final sentAt = jsonDecode(response.body)['nudged_at'] as String;
    _changed(const [AppDataChange.events]);
    return ReminderResult(
      sentAt: DateHelper.parseServerTimestamp(sentAt),
      wasSent: response.statusCode == 200,
    );
  }
}

/// The player withdrew after the team was opened for picking.
class PlayerWithdrewException implements Exception {
  const PlayerWithdrewException();
}
