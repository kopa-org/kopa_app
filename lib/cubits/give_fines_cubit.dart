import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/model/create_user_fine_command.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/player_line.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/repository/users_repository.dart';

enum GiveFinesStatus { loading, ready, failure }

/// One type of fine that has been given, and to whom.
class GivenFines extends Equatable {
  final FineTypeDetails type;
  final List<UserDetails> players;

  /// The fines the server made, for "Fortryd".
  final List<int> ids;

  const GivenFines({
    required this.type,
    required this.players,
    required this.ids,
  });

  int get amount => type.defaultAmount * players.length;

  @override
  List<Object?> get props => [type, players, ids];
}

class GiveFinesState extends Equatable {
  final GiveFinesStatus status;
  final List<FineTypeDetails> types;

  /// By the line they play in, goalkeepers first.
  final List<UserDetails> squad;

  /// Started matches the fines can be linked to, newest first.
  final List<MatchDetails> matches;
  final MatchDetails? match;

  /// The type whose players are being picked.
  final int? openId;

  /// Chosen players per fine type, in the order they were picked.
  final Map<int, List<int>> selected;

  /// An optional note per fine type.
  final Map<int, String> notes;
  final bool saving;

  /// What has been given since the page opened, or since the last "Fortryd".
  final List<GivenFines> given;

  /// Everything chosen has been given.
  final bool done;

  const GiveFinesState({
    this.status = GiveFinesStatus.loading,
    this.types = const [],
    this.squad = const [],
    this.matches = const [],
    this.match,
    this.openId,
    this.selected = const {},
    this.notes = const {},
    this.saving = false,
    this.given = const [],
    this.done = false,
  });

  int get count => selected.values.fold(0, (sum, ids) => sum + ids.length);

  int get total => types.fold(
        0,
        (sum, type) => sum + type.defaultAmount * playersOf(type.id).length,
      );

  int get givenCount => given.fold(0, (sum, fine) => sum + fine.players.length);

  int get givenTotal => given.fold(0, (sum, fine) => sum + fine.amount);

  List<UserDetails> playersOf(int typeId) => [
        for (final id in selected[typeId] ?? const <int>[])
          ...squad.where((user) => user.id == id),
      ];

  GiveFinesState copyWith({
    GiveFinesStatus? status,
    List<FineTypeDetails>? types,
    List<UserDetails>? squad,
    List<MatchDetails>? matches,
    MatchDetails? Function()? match,
    int? Function()? openId,
    Map<int, List<int>>? selected,
    Map<int, String>? notes,
    bool? saving,
    List<GivenFines>? given,
    bool? done,
  }) =>
      GiveFinesState(
        status: status ?? this.status,
        types: types ?? this.types,
        squad: squad ?? this.squad,
        matches: matches ?? this.matches,
        match: match == null ? this.match : match(),
        openId: openId == null ? this.openId : openId(),
        selected: selected ?? this.selected,
        notes: notes ?? this.notes,
        saving: saving ?? this.saving,
        given: given ?? this.given,
        done: done ?? this.done,
      );

  @override
  List<Object?> get props => [
        status,
        types,
        squad,
        matches,
        match,
        openId,
        selected,
        notes,
        saving,
        given,
        done,
      ];
}

/// "Giv bøder": pick one or more fines, pick who gets each, give them all at
/// once, and take them back if it was a mistake.
class GiveFinesCubit extends Cubit<GiveFinesState> {
  GiveFinesCubit({
    Future<List<FineTypeDetails>> Function()? loadTypes,
    Future<List<UserDetails>> Function()? loadSquad,
    Future<List<MatchDetails>> Function()? loadMatches,
    Future<List<int>> Function(List<CreateUserFineCommand> fines)? give,
    Future<void> Function(int fineId)? delete,
    DateTime Function()? now,
  })  : _loadTypes = loadTypes ?? FinesRepository.getFineTypes,
        _loadSquad = loadSquad ?? UsersRepository.getSquad,
        _loadMatches = loadMatches ?? MatchRepository.getMatchSummaries,
        _give = give ?? FinesRepository.addFineForUsers,
        _delete = delete ?? FinesRepository.deleteUserFine,
        _now = now ?? DateTime.now,
        super(const GiveFinesState());

  final Future<List<FineTypeDetails>> Function() _loadTypes;
  final Future<List<UserDetails>> Function() _loadSquad;
  final Future<List<MatchDetails>> Function() _loadMatches;
  final Future<List<int>> Function(List<CreateUserFineCommand> fines) _give;
  final Future<void> Function(int fineId) _delete;
  final DateTime Function() _now;

  Future<void> load() async {
    emit(state.copyWith(status: GiveFinesStatus.loading));
    try {
      final (types, squad, matches) =
          await (_loadTypes(), _loadSquad(), _startedMatches()).wait;
      if (isClosed) return;
      // Fines are usually given right after a match, so suggest that one.
      final latest = matches.firstOrNull;
      final recent = latest != null &&
          _now().difference(latest.date) < const Duration(days: 3);
      emit(state.copyWith(
        status: GiveFinesStatus.ready,
        types: types,
        squad: _byLine(squad),
        matches: matches,
        match: () => recent ? latest : null,
      ));
    } catch (_) {
      if (!isClosed) emit(state.copyWith(status: GiveFinesStatus.failure));
    }
  }

  /// Picks up new types and prices, keeping what is already chosen.
  Future<void> reloadTypes() async {
    try {
      final types = await _loadTypes();
      if (isClosed) return;
      final ids = types.map((type) => type.id).toSet();
      emit(state.copyWith(
        types: types,
        openId: () => ids.contains(state.openId) ? state.openId : null,
        selected: {
          for (final MapEntry(:key, :value) in state.selected.entries)
            if (ids.contains(key)) key: value,
        },
      ));
    } catch (_) {
      // The types on screen still work.
    }
  }

  /// Linking a match is optional, so a failed lookup leaves the list empty.
  Future<List<MatchDetails>> _startedMatches() async {
    try {
      final now = _now();
      return (await _loadMatches())
          .where((match) => match.isMatch && match.date.isBefore(now))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
    } catch (_) {
      return const [];
    }
  }

  static List<UserDetails> _byLine(List<UserDetails> squad) {
    // Sorting in Dart may swap equal players, so keep their order by index.
    final order = [for (final (i, user) in squad.indexed) (i, user)]
      ..sort((a, b) {
        final byLine = PlayerLine.of(a.$2.position)
            .index
            .compareTo(PlayerLine.of(b.$2.position).index);
        return byLine != 0 ? byLine : a.$1.compareTo(b.$1);
      });
    return [for (final (_, user) in order) user];
  }

  void toggleType(int typeId) => emit(state.copyWith(
        openId: () => state.openId == typeId ? null : typeId,
      ));

  void togglePlayer(int typeId, int userId) {
    if (state.saving) return;
    final chosen = state.selected[typeId] ?? const <int>[];
    final next = chosen.contains(userId)
        ? [
            for (final id in chosen)
              if (id != userId) id,
          ]
        : [...chosen, userId];
    emit(state.copyWith(selected: {
      for (final MapEntry(:key, :value) in state.selected.entries)
        if (key != typeId) key: value,
      if (next.isNotEmpty) typeId: next,
    }));
  }

  void setMatch(MatchDetails? match) =>
      emit(state.copyWith(match: () => match));

  void setNote(int typeId, String note) =>
      emit(state.copyWith(notes: {...state.notes, typeId: note.trim()}));

  /// Gives everything chosen, one request per type of fine. A type that has
  /// been given is never sent again; the ones that failed stay chosen, so
  /// trying again sends only those. Returns the titles that failed.
  Future<List<String>> give() async {
    if (state.saving || state.count == 0) return const [];
    emit(state.copyWith(saving: true));

    final failed = <FineTypeDetails>[];
    for (final type in state.types) {
      final players = state.playersOf(type.id);
      if (players.isEmpty) continue;
      try {
        final ids = await _give([
          for (final player in players)
            CreateUserFineCommand(
              userId: '${player.id}',
              fineTypeId: '${type.id}',
              owedAmount: '${type.defaultAmount}',
              note: state.notes[type.id],
              matchId: state.match?.id,
            ),
        ]);
        if (isClosed) return const [];
        emit(state.copyWith(
          given: [
            ...state.given,
            GivenFines(type: type, players: players, ids: ids),
          ],
          selected: {...state.selected}..remove(type.id),
        ));
      } catch (_) {
        if (isClosed) return const [];
        failed.add(type);
      }
    }
    emit(state.copyWith(
      saving: false,
      done: failed.isEmpty,
      openId: () => failed.firstOrNull?.id,
    ));
    return [for (final type in failed) type.title];
  }

  /// Deletes what was just given and goes back with the same players chosen.
  /// False when some could not be deleted; those stay on the list.
  Future<bool> undo() async {
    if (state.saving) return true;
    emit(state.copyWith(saving: true));

    final left = <GivenFines>[];
    final selected = {...state.selected};
    for (final fines in state.given) {
      final leftIds = <int>[];
      for (final id in fines.ids) {
        try {
          await _delete(id);
        } catch (_) {
          leftIds.add(id);
        }
        if (isClosed) return leftIds.isEmpty;
      }
      // The server answers with the ids in the order the players were sent.
      final still = {
        for (final (i, id) in fines.ids.indexed)
          if (leftIds.contains(id) && i < fines.players.length)
            fines.players[i].id,
      };
      if (leftIds.isNotEmpty) {
        left.add(GivenFines(
          type: fines.type,
          players: [
            for (final player in fines.players)
              if (still.contains(player.id)) player,
          ],
          ids: leftIds,
        ));
      }
      final undone = [
        for (final player in fines.players)
          if (!still.contains(player.id)) player.id,
      ];
      if (undone.isNotEmpty) {
        selected[fines.type.id] = [...?selected[fines.type.id], ...undone];
      }
    }
    emit(state.copyWith(
      saving: false,
      given: left,
      selected: selected,
      done: left.isNotEmpty,
    ));
    return left.isEmpty;
  }
}
