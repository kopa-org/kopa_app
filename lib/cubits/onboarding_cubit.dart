import 'package:kopa/l10n/current_l10n.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/repository/onboarding_repository.dart';
import 'package:kopa/utils/app_analytics.dart';

enum OnboardingStatus {
  initial,
  loading,
  success,
  failure,
  validated,
  waitingApproval
}

class OnboardingState extends Equatable {
  final OnboardingStatus status;
  final String? inviteToken;
  final String? email;
  final String? name;
  final int? teamId;
  final String? teamTitle;
  final String? teamLeaderName;
  final int? teamPlayerCount;
  final String? errorMessage;
  final String? joinToken; // Generic team join token for sharing
  final List<Map<String, dynamic>> searchResults;
  final int? pendingJoinRequestId;

  OnboardingState({
    this.status = OnboardingStatus.initial,
    this.inviteToken,
    this.email,
    this.name,
    this.teamId,
    this.teamTitle,
    this.teamLeaderName,
    this.teamPlayerCount,
    this.errorMessage,
    this.joinToken,
    this.searchResults = const [],
    this.pendingJoinRequestId,
  });

  OnboardingState copyWith({
    OnboardingStatus? status,
    Object? inviteToken = _unset,
    Object? email = _unset,
    Object? name = _unset,
    Object? teamId = _unset,
    Object? teamTitle = _unset,
    Object? teamLeaderName = _unset,
    Object? teamPlayerCount = _unset,
    Object? errorMessage = _unset,
    Object? joinToken = _unset,
    List<Map<String, dynamic>>? searchResults,
    Object? pendingJoinRequestId = _unset,
  }) {
    return OnboardingState(
      status: status ?? this.status,
      inviteToken:
          inviteToken == _unset ? this.inviteToken : inviteToken as String?,
      email: email == _unset ? this.email : email as String?,
      name: name == _unset ? this.name : name as String?,
      teamId: teamId == _unset ? this.teamId : teamId as int?,
      teamTitle: teamTitle == _unset ? this.teamTitle : teamTitle as String?,
      teamLeaderName: teamLeaderName == _unset
          ? this.teamLeaderName
          : teamLeaderName as String?,
      teamPlayerCount: teamPlayerCount == _unset
          ? this.teamPlayerCount
          : teamPlayerCount as int?,
      errorMessage:
          errorMessage == _unset ? this.errorMessage : errorMessage as String?,
      joinToken: joinToken == _unset ? this.joinToken : joinToken as String?,
      searchResults: searchResults ?? this.searchResults,
      pendingJoinRequestId: pendingJoinRequestId == _unset
          ? this.pendingJoinRequestId
          : pendingJoinRequestId as int?,
    );
  }

  @override
  List<Object?> get props => [
        status,
        inviteToken,
        email,
        name,
        teamId,
        teamTitle,
        teamLeaderName,
        teamPlayerCount,
        errorMessage,
        joinToken,
        searchResults,
        pendingJoinRequestId,
      ];
}

const Object _unset = Object();

class OnboardingCubit extends Cubit<OnboardingState> {
  final OnboardingRepository _repository;

  /// Counts searches, so a slow answer never replaces a newer one.
  int _searches = 0;

  OnboardingCubit(this._repository) : super(OnboardingState());

  Future<void> handleDeepLink(
    String token, {
    String? email,
    String? name,
    int? teamId,
    String? teamTitle,
  }) async {
    AppAnalytics.logEvent('onboarding_started');
    emit(state.copyWith(
      status: OnboardingStatus.loading,
      inviteToken: token,
      email: email,
      name: name,
      teamId: teamId,
      teamTitle: teamTitle,
    ));

    final result = await _repository.validateToken(token);

    if (result['valid'] == true) {
      emit(state.copyWith(
        status: OnboardingStatus.validated,
        email: result['email'] ?? email,
        name: result['name'] ?? name,
        teamId: result['team_id'] ?? teamId,
        teamTitle: result['team_title'] ?? teamTitle,
        teamPlayerCount: _playerCountFromJson(result['player_count']),
      ));
    } else {
      emit(state.copyWith(
        status: OnboardingStatus.failure,
        errorMessage: result['error'] ?? currentL10n.uiInvalidInvitation,
      ));
    }
  }

  Future<bool> joinTeamWithToken() async {
    if (state.inviteToken == null) return false;

    emit(state.copyWith(status: OnboardingStatus.loading));
    final result = await _repository.joinTeam(state.inviteToken!);

    if (result['success'] == true) {
      AppAnalytics.logEvent(
        'team_joined',
        parameters: AppAnalytics.teamContextParameters(teamId: state.teamId),
      );
      emit(state.copyWith(status: OnboardingStatus.success, inviteToken: null));
      return true;
    } else {
      emit(state.copyWith(
        status: OnboardingStatus.failure,
        errorMessage: result['error'],
      ));
      return false;
    }
  }

  Future<String?> fetchTeamJoinToken(int teamId) async {
    final result = await _repository.getJoinToken(teamId);
    if (result.containsKey('token')) {
      final token = result['token'] as String;
      emit(state.copyWith(joinToken: token, errorMessage: null));
      return token;
    }
    emit(state.copyWith(errorMessage: result['error']));
    return null;
  }

  Future<bool> updateTeamLogo({
    required int teamId,
    required TeamLogoDesign logoDesign,
  }) async {
    final result = await _repository.updateTeamLogo(
      teamId: teamId,
      logoDesign: logoDesign,
    );
    if (result['success'] == true) {
      emit(state.copyWith(status: OnboardingStatus.success));
      return true;
    }

    emit(state.copyWith(
      status: OnboardingStatus.failure,
      errorMessage: result['error'] ?? currentL10n.uiNetworkError,
    ));
    return false;
  }

  Future<void> rotateTeamJoinToken(int teamId) async {
    final result = await _repository.rotateJoinToken(teamId);
    if (result.containsKey('token')) {
      emit(state.copyWith(joinToken: result['token']));
    }
  }

  Future<bool> createTeam({
    required String title,
    required int playerCount,
    TeamLogoDesign? logoDesign,
    Map<String, dynamic>? dbuContext,
    List<Map<String, dynamic>> standings = const [],
  }) async {
    emit(state.copyWith(status: OnboardingStatus.loading, errorMessage: null));
    final result = await _repository.createTeam(
      title: title,
      playerCount: playerCount,
      logoDesign: logoDesign,
      dbuContext: dbuContext,
      standings: standings,
    );

    if (result['success'] == true) {
      final team = result['team'] is Map<String, dynamic>
          ? result['team'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final teamId = _intFromJson(
        team['id'] ?? result['id'] ?? result['team_id'],
      );
      final teamTitle = _stringFromJson(
            team['title'] ?? result['title'] ?? result['team_title'],
          ) ??
          title;

      AppAnalytics.logEvent(
        'team_created',
        parameters: {
          ...AppAnalytics.teamContextParameters(teamId: teamId),
          'has_dbu_context': dbuContext == null ? 0 : 1,
        },
      );
      emit(state.copyWith(
        status: OnboardingStatus.success,
        teamId: teamId,
        teamTitle: teamTitle,
      ));
      return true;
    }

    emit(state.copyWith(
      status: OnboardingStatus.failure,
      errorMessage: result['error'] ?? currentL10n.uiCouldNotCreateTheTeam,
    ));
    return false;
  }

  int? _intFromJson(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }

  int? _playerCountFromJson(dynamic value) {
    final playerCount = _intFromJson(value);
    return playerCount == 7 || playerCount == 11 ? playerCount : null;
  }

  String? _stringFromJson(dynamic value) {
    if (value == null) return null;
    final stringValue = value.toString().trim();
    return stringValue.isEmpty ? null : stringValue;
  }

  Future<void> searchTeams(String query) async {
    final search = ++_searches;
    if (query.trim().length < 2) {
      emit(state.copyWith(
        status: OnboardingStatus.initial,
        searchResults: [],
      ));
      return;
    }

    emit(state.copyWith(status: OnboardingStatus.loading, errorMessage: null));
    final result = await _repository.searchTeams(query.trim());
    if (search != _searches) return;
    final teams = (result['teams'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();

    emit(state.copyWith(
      status: result.containsKey('error')
          ? OnboardingStatus.failure
          : OnboardingStatus.initial,
      searchResults: teams,
      errorMessage: result['error'],
    ));
  }

  Future<bool> requestToJoinTeam(int teamId, {String? teamName}) async {
    emit(state.copyWith(status: OnboardingStatus.loading, errorMessage: null));
    final result = await _repository.requestToJoinTeam(teamId);
    if (result['success'] == true) {
      AppAnalytics.logEvent(
        'team_join_requested',
        parameters: AppAnalytics.teamContextParameters(teamId: teamId),
      );
      final request = result['join_request'] as Map<String, dynamic>?;
      emit(state.copyWith(
        status: OnboardingStatus.waitingApproval,
        pendingJoinRequestId: request?['id'],
        // The router keeps the start flow open while the team is known.
        teamId: teamId,
        teamTitle: teamName,
      ));
      return true;
    }

    emit(state.copyWith(
      status: OnboardingStatus.failure,
      errorMessage: result['error'] ?? currentL10n.uiCouldNotSendTheRequest,
    ));
    return false;
  }

  Future<bool> restorePendingJoinRequest() async {
    emit(state.copyWith(errorMessage: null));
    final result = await _repository.getCurrentJoinRequest();
    if (result['success'] != true) {
      emit(state.copyWith(errorMessage: result['error']));
      return false;
    }

    final request = result['join_request'] as Map<String, dynamic>?;
    if (request == null || request['status'] != 'pending') {
      emit(state.copyWith(pendingJoinRequestId: null));
      return false;
    }

    emit(state.copyWith(
      status: OnboardingStatus.waitingApproval,
      pendingJoinRequestId: request['id'],
      teamId: request['team_id'],
      teamTitle: request['team_title'],
      teamLeaderName: request['leader_name'],
      teamPlayerCount: _playerCountFromJson(request['player_count']),
    ));
    return true;
  }

  /// Ends the wait once the team leader has answered: the player is on the
  /// team ([joined]), or is back to finding one.
  void settleJoinRequest({required bool joined}) {
    emit(state.copyWith(
      status: joined ? OnboardingStatus.success : OnboardingStatus.initial,
      pendingJoinRequestId: null,
      teamId: joined ? state.teamId : null,
      teamTitle: joined ? state.teamTitle : null,
      teamLeaderName: joined ? state.teamLeaderName : null,
      searchResults: const [],
      errorMessage: null,
    ));
  }

  Future<void> cancelPendingJoinRequest() async {
    final requestId = state.pendingJoinRequestId;
    if (requestId == null) return;

    emit(state.copyWith(status: OnboardingStatus.loading, errorMessage: null));
    final result = await _repository.cancelJoinRequest(requestId);
    if (result['success'] == true) {
      emit(state.copyWith(
        status: OnboardingStatus.initial,
        pendingJoinRequestId: null,
        teamId: null,
        teamTitle: null,
        teamLeaderName: null,
        searchResults: const [],
      ));
    } else {
      emit(state.copyWith(
        status: OnboardingStatus.failure,
        errorMessage: result['error'] ?? currentL10n.uiCouldNotCancelTheRequest,
      ));
    }
  }

  void clearOnboarding() {
    emit(OnboardingState());
  }
}
