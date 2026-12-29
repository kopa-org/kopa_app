import 'package:equatable/equatable.dart';
import 'package:kopa/component/home/home_schedule.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/season_wrapped.dart';
import 'package:kopa/model/statistics.dart';
import 'package:kopa/model/dbu_standings.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/repository/team_dbu_repository.dart';

enum HomeStatus { initial, loading, loaded, failure }

const Object _unset = Object();

class HomeState extends Equatable {
  final HomeStatus status;
  final MatchDetails? lastMatch;
  final List<MatchDetails> matches;

  /// The event picked in the week strip; null shows the next one.
  final int? selectedEventId;

  /// Events loaded with who is coming, which the match list leaves out.
  final Map<int, MatchDetails> eventDetails;

  /// The team's players, loaded only when nobody signs up ("Træneren
  /// udtager") and the squad itself is who can come.
  final List<UserDetails> squad;

  /// The season's played matches with everyone's goals, votes and cards.
  final List<MatchLogEntry> matchLog;

  /// The signed-in player's In form points match by match. Null when the
  /// team does not have In form.
  final InFormPlayerBreakdown? inForm;
  final StatisticsResponse? statistics;
  final FineBoxDetails? fineBox;
  final DbuStandings? dbuStandings;
  final String? errorMessage;

  /// The event whose answer is being saved.
  final int? savingEventId;

  /// Goes up each time an answer could not be saved, so the page can say so.
  final int answerFailures;

  /// Whether the next DBU season is published. Only loaded once nothing is
  /// left on the schedule, so the home screen can show the season-over state.
  final DbuSeasonOutlook? seasonOutlook;
  final bool isCheckingSeasonOutlook;

  /// The ended season's Wrapped story, and whether this device has opened it.
  final SeasonWrapped? seasonWrapped;
  final bool? hasSeenSeasonWrapped;
  final bool isLoadingSeasonWrapped;

  /// Players waiting for the team owner to approve their join request.
  final int pendingJoinRequests;

  const HomeState({
    this.status = HomeStatus.initial,
    this.lastMatch,
    this.matches = const [],
    this.selectedEventId,
    this.eventDetails = const {},
    this.squad = const [],
    this.matchLog = const [],
    this.inForm,
    this.statistics,
    this.fineBox,
    this.dbuStandings,
    this.errorMessage,
    this.savingEventId,
    this.answerFailures = 0,
    this.seasonOutlook,
    this.isCheckingSeasonOutlook = false,
    this.seasonWrapped,
    this.hasSeenSeasonWrapped,
    this.isLoadingSeasonWrapped = false,
    this.pendingJoinRequests = 0,
  });

  HomeState copyWith({
    HomeStatus? status,
    Object? lastMatch = _unset,
    List<MatchDetails>? matches,
    int? selectedEventId,
    Map<int, MatchDetails>? eventDetails,
    List<UserDetails>? squad,
    List<MatchLogEntry>? matchLog,
    Object? inForm = _unset,
    Object? statistics = _unset,
    Object? fineBox = _unset,
    Object? dbuStandings = _unset,
    Object? errorMessage = _unset,
    Object? savingEventId = _unset,
    int? answerFailures,
    Object? seasonOutlook = _unset,
    bool? isCheckingSeasonOutlook,
    Object? seasonWrapped = _unset,
    Object? hasSeenSeasonWrapped = _unset,
    bool? isLoadingSeasonWrapped,
    int? pendingJoinRequests,
  }) {
    return HomeState(
      status: status ?? this.status,
      lastMatch:
          lastMatch == _unset ? this.lastMatch : lastMatch as MatchDetails?,
      matches: matches ?? this.matches,
      selectedEventId: selectedEventId ?? this.selectedEventId,
      eventDetails: eventDetails ?? this.eventDetails,
      squad: squad ?? this.squad,
      matchLog: matchLog ?? this.matchLog,
      inForm: inForm == _unset ? this.inForm : inForm as InFormPlayerBreakdown?,
      statistics: statistics == _unset
          ? this.statistics
          : statistics as StatisticsResponse?,
      fineBox: fineBox == _unset ? this.fineBox : fineBox as FineBoxDetails?,
      dbuStandings: dbuStandings == _unset
          ? this.dbuStandings
          : dbuStandings as DbuStandings?,
      errorMessage:
          errorMessage == _unset ? this.errorMessage : errorMessage as String?,
      savingEventId:
          savingEventId == _unset ? this.savingEventId : savingEventId as int?,
      answerFailures: answerFailures ?? this.answerFailures,
      seasonOutlook: seasonOutlook == _unset
          ? this.seasonOutlook
          : seasonOutlook as DbuSeasonOutlook?,
      isCheckingSeasonOutlook:
          isCheckingSeasonOutlook ?? this.isCheckingSeasonOutlook,
      seasonWrapped: seasonWrapped == _unset
          ? this.seasonWrapped
          : seasonWrapped as SeasonWrapped?,
      hasSeenSeasonWrapped: hasSeenSeasonWrapped == _unset
          ? this.hasSeenSeasonWrapped
          : hasSeenSeasonWrapped as bool?,
      isLoadingSeasonWrapped:
          isLoadingSeasonWrapped ?? this.isLoadingSeasonWrapped,
      pendingJoinRequests: pendingJoinRequests ?? this.pendingJoinRequests,
    );
  }

  /// Events to come, with who is coming where that is loaded.
  List<MatchDetails> upcomingAt(DateTime now) => [
        for (final event in upcomingEvents(matches, now))
          eventDetails[event.id] ?? event,
      ];

  /// The event the big card shows.
  MatchDetails? selectedEventAt(DateTime now) {
    final upcoming = upcomingAt(now);
    for (final event in upcoming) {
      if (event.id == selectedEventId) return event;
    }
    return upcoming.isEmpty ? null : upcoming.first;
  }

  @override
  List<Object?> get props => [
        status,
        lastMatch,
        matches,
        selectedEventId,
        eventDetails,
        squad,
        matchLog,
        inForm,
        statistics,
        fineBox,
        dbuStandings,
        errorMessage,
        savingEventId,
        answerFailures,
        seasonOutlook,
        isCheckingSeasonOutlook,
        seasonWrapped,
        hasSeenSeasonWrapped,
        isLoadingSeasonWrapped,
        pendingJoinRequests,
      ];
}
