import 'dart:convert';

import 'package:kopa/helpers/api_config.dart';
import 'package:kopa/model/add_user_to_team_command.dart';
import 'package:kopa/model/player_profile.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/services/api_client.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/state/app_data_changes.dart';

class UsersRepository {
  static final _apiClient = ApiClient.shared;

  static Future<List<UserDetails>> getSquad() async {
    final url = Uri.parse('${ApiConfig.baseUrl}/user/all');

    final response = await _apiClient.get(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch squad');
    }

    Iterable json = jsonDecode(response.body)['users'];

    return List<UserDetails>.from(
        json.map((content) => UserDetails.fromJson(content)));
  }

  static Future<UserDetails> updateTeamRole({
    required int teamId,
    required int userId,
    required bool isTeamLeader,
  }) async {
    final response = await _apiClient.patchJson(
      Uri.parse('${ApiConfig.baseUrl}/teams/$teamId/members/$userId/role'),
      body: {'is_team_leader': isTeamLeader},
    );
    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);
      if (body['error'] == 'last_team_leader') {
        throw const LastTeamLeaderException();
      }
      throw Exception('Failed to update team role');
    }
    return UserDetails.fromJson(jsonDecode(response.body)['user']);
  }

  /// Removes a player from the team (team leaders only).
  static Future<void> removeTeamMember({
    required int teamId,
    required int userId,
  }) async {
    final response = await _apiClient.delete(
      Uri.parse('${ApiConfig.baseUrl}/teams/$teamId/members/$userId'),
    );
    if (response.statusCode != 204) {
      throw Exception('Failed to remove team member');
    }
  }

  static Future<UserDetails> updateFineAdmin({
    required int teamId,
    required int userId,
    required bool isFineAdmin,
  }) async {
    final response = await _apiClient.patchJson(
      Uri.parse(
          '${ApiConfig.baseUrl}/teams/$teamId/members/$userId/fine_admin'),
      body: {'is_fine_admin': isFineAdmin},
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update fine admin');
    }
    return UserDetails.fromJson(jsonDecode(response.body)['user']);
  }

  /// Sets whether a team leader also plays matches (team leaders only).
  static Future<UserDetails> updatePlaysMatches({
    required int teamId,
    required int userId,
    required bool playsMatches,
  }) async {
    final response = await _apiClient.patchJson(
      Uri.parse(
          '${ApiConfig.baseUrl}/teams/$teamId/members/$userId/plays_matches'),
      body: {'plays_matches': playsMatches},
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update plays matches');
    }
    return UserDetails.fromJson(jsonDecode(response.body)['user']);
  }

  /// Saves which of the team's available features are switched off.
  static Future<TeamDetails> updateTeamFeatures({
    required int teamId,
    required List<String> disabledFeatures,
  }) async {
    final response = await _apiClient.patchJson(
      Uri.parse('${ApiConfig.baseUrl}/teams/$teamId/settings'),
      body: {'disabled_features': disabledFeatures},
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update team features');
    }
    return TeamDetails.fromJson(jsonDecode(response.body)['team']);
  }

  static Future<int> createPlayer(String name, String email) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/user');

    AddUserToTeamCommand addUserToTeamCommand =
        AddUserToTeamCommand(name, email, false);

    final response = await _apiClient.postJson(
      url,
      body: addUserToTeamCommand.toJson(),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to add user');
    }

    var json = jsonDecode(response.body);

    return json['id'];
  }

  static Future<void> syncDbuMatchProgram(
      Map<String, dynamic> dbuContext) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/team/calendar_url');

    final response = await _apiClient.postJson(
      url,
      body: {
        ..._dbuContextPayload(dbuContext),
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update DBU match program');
    }

    MatchRepository.invalidateMatchSummaries();
    AppDataChanges.notify(AppDataChange.seasons);
  }

  static Future<TeamDetails> updateTeamSettings({
    required int teamId,
    required int? defaultMeetingOffsetMinutes,
    required int? maxSignups,
    String? rsvpSelectionMode,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/teams/$teamId/settings');

    final response = await _apiClient.patchJson(
      url,
      body: {
        'default_meeting_offset_minutes': defaultMeetingOffsetMinutes,
        'max_signups': maxSignups,
        if (rsvpSelectionMode != null) 'rsvp_selection_mode': rsvpSelectionMode,
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Kunne ikke gemme mødetid.');
    }

    return TeamDetails.fromJson(jsonDecode(response.body)['team']);
  }

  static Map<String, dynamic> _dbuContextPayload(Map<String, dynamic> context) {
    final clubName = context['clubName'] ?? context['publicClubName'];
    final dbuTeamLabel = context['dbuTeamLabel'] ?? context['publicTeamLabel'];

    return {
      if (clubName != null) 'club_name': clubName,
      if (dbuTeamLabel != null) 'dbu_team_label': dbuTeamLabel,
      if (context['dbuTeamId'] != null) 'dbu_team_id': context['dbuTeamId'],
      if (context['dbuPoolId'] != null) 'dbu_pool_id': context['dbuPoolId'],
      if (context['season'] != null) 'season': context['season'],
      if (context['region'] != null) 'region': context['region'],
      if (context['seriesName'] != null) 'series_name': context['seriesName'],
    };
  }

  static Future<PlayerProfile> getPlayerProfile(int playerId) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/user/$playerId/profile');

    final response = await _apiClient.get(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch player profile');
    }

    final json = jsonDecode(response.body)['profile'];
    return PlayerProfile.fromJson(json);
  }

  static Future<UserDetails> updatePosition(String position) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/user/profile');

    final response = await _apiClient.patchJson(
      url,
      body: {'position': position},
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update position');
    }

    return UserDetails.fromJson(jsonDecode(response.body)['user']);
  }
}

class LastTeamLeaderException implements Exception {
  const LastTeamLeaderException();
}
