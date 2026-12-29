import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/fine_entry.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/model/reminder_result.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/state/app_data_changes.dart';

enum FineBoxStatus { initial, loading, loaded, failure }

class FineBoxState extends Equatable {
  final FineBoxStatus status;
  final FineBoxDetails? fineBox;
  final FineBoxStatus fineTypesStatus;
  final List<FineTypeDetails> fineTypes;

  /// Fines being marked paid or deleted right now.
  final Set<int> savingFineIds;

  /// Players a reminder is being sent to right now.
  final Set<int> remindingUserIds;

  /// Reminders sent from here that the fine box on screen does not show yet.
  final Map<int, DateTime> sentReminders;

  const FineBoxState({
    this.status = FineBoxStatus.initial,
    this.fineBox,
    this.fineTypesStatus = FineBoxStatus.initial,
    this.fineTypes = const [],
    this.savingFineIds = const {},
    this.remindingUserIds = const {},
    this.sentReminders = const {},
  });

  FineBoxState copyWith({
    FineBoxStatus? status,
    FineBoxDetails? fineBox,
    FineBoxStatus? fineTypesStatus,
    List<FineTypeDetails>? fineTypes,
    Set<int>? savingFineIds,
    Set<int>? remindingUserIds,
    Map<int, DateTime>? sentReminders,
  }) {
    return FineBoxState(
      status: status ?? this.status,
      fineBox: fineBox ?? this.fineBox,
      fineTypesStatus: fineTypesStatus ?? this.fineTypesStatus,
      fineTypes: fineTypes ?? this.fineTypes,
      savingFineIds: savingFineIds ?? this.savingFineIds,
      remindingUserIds: remindingUserIds ?? this.remindingUserIds,
      sentReminders: sentReminders ?? this.sentReminders,
    );
  }

  /// Whether [debt]'s player was reminded less than a day ago. The server
  /// refuses another reminder until then.
  bool wasReminded(PlayerDebt debt, DateTime now) {
    final sent = sentReminders[debt.user.id] ?? debt.remindedAt;
    return sent != null && now.difference(sent) < reminderCooldown;
  }

  static const reminderCooldown = Duration(hours: 24);

  @override
  List<Object?> get props => [
        status,
        fineBox,
        fineTypesStatus,
        fineTypes,
        savingFineIds,
        remindingUserIds,
        sentReminders,
      ];
}

/// The fine box and its fine types. The fine box tab stays alive in the
/// background, so [dataChanges] (by default every write in the app) keeps it
/// current when fines are given, paid or deleted anywhere, such as from a
/// match.
class FineBoxCubit extends Cubit<FineBoxState> {
  final Future<FineBoxDetails> Function() _loadFineBox;
  final Future<List<FineTypeDetails>> Function() _loadFineTypes;
  final Future<void> Function(List<int> fineIds) _markPaid;
  final Future<void> Function(int fineId) _deleteFine;
  final Future<ReminderResult> Function(int userId) _remindUser;
  late final AppDataChangeSubscription _dataChanges;

  /// Bumped per fetch, so a slow older response never overwrites a newer one.
  int _fineBoxGeneration = 0;
  int _fineTypesGeneration = 0;

  FineBoxCubit({
    Future<FineBoxDetails> Function()? loadFineBox,
    Future<List<FineTypeDetails>> Function()? loadFineTypes,
    Future<void> Function(List<int> fineIds)? markPaid,
    Future<void> Function(int fineId)? deleteFine,
    Future<ReminderResult> Function(int userId)? remindUser,
    Stream<AppDataChange>? dataChanges,
  })  : _loadFineBox = loadFineBox ?? FinesRepository.getFineBox,
        _loadFineTypes = loadFineTypes ?? FinesRepository.getFineTypes,
        _markPaid = markPaid ?? FinesRepository.markUserFinesPaid,
        _deleteFine = deleteFine ?? FinesRepository.deleteUserFine,
        _remindUser = remindUser ?? FinesRepository.remindUser,
        super(const FineBoxState()) {
    _dataChanges = AppDataChangeSubscription(
      kinds: const {AppDataChange.fines},
      changes: dataChanges,
      onChange: _refreshAfterDataChange,
    );
  }

  void _refreshAfterDataChange() {
    if (isClosed) return;
    load(showLoading: false);
  }

  @override
  Future<void> close() async {
    await _dataChanges.cancel();
    return super.close();
  }

  Future<void> load({bool showLoading = true}) async {
    await Future.wait([
      loadFineBox(showLoading: showLoading),
      loadFineTypes(showLoading: showLoading),
    ]);
  }

  /// A quiet refresh ([showLoading] false) keeps the fine box on screen while
  /// it loads, and keeps it if the refresh fails.
  Future<void> loadFineBox({bool showLoading = true}) async {
    final generation = ++_fineBoxGeneration;
    bool isStale() => isClosed || generation != _fineBoxGeneration;

    if (showLoading || state.fineBox == null) {
      emit(state.copyWith(status: FineBoxStatus.loading));
    }
    try {
      final fineBox = await _loadFineBox();
      if (isStale()) return;
      emit(state.copyWith(
        status: FineBoxStatus.loaded,
        fineBox: fineBox,
        // Its fines say when each player was reminded.
        sentReminders: const {},
      ));
    } catch (_) {
      if (isStale()) return;
      if (!showLoading && state.fineBox != null) {
        emit(state.copyWith(status: FineBoxStatus.loaded));
        return;
      }
      emit(state.copyWith(status: FineBoxStatus.failure));
    }
  }

  Future<void> loadFineTypes({bool showLoading = true}) async {
    final generation = ++_fineTypesGeneration;
    bool isStale() => isClosed || generation != _fineTypesGeneration;
    final hasFineTypes = state.fineTypesStatus == FineBoxStatus.loaded;

    if (showLoading || !hasFineTypes) {
      emit(state.copyWith(fineTypesStatus: FineBoxStatus.loading));
    }
    try {
      final fineTypes = await _loadFineTypes();
      if (isStale()) return;
      emit(state.copyWith(
        fineTypesStatus: FineBoxStatus.loaded,
        fineTypes: fineTypes,
      ));
    } catch (_) {
      if (isStale()) return;
      if (!showLoading && hasFineTypes) return;
      emit(state.copyWith(fineTypesStatus: FineBoxStatus.failure));
    }
  }

  /// Marks other players' fines as paid. False when it could not be saved.
  Future<bool> markPaid(List<int> fineIds) =>
      _saveFines(fineIds, () => _markPaid(fineIds));

  /// Deletes a fine nobody has paid yet. False when it could not be deleted.
  Future<bool> deleteFine(int fineId) =>
      _saveFines([fineId], () => _deleteFine(fineId));

  Future<bool> _saveFines(
    List<int> fineIds,
    Future<void> Function() save,
  ) async {
    // A second tap while the first is on its way does nothing.
    if (fineIds.isEmpty || fineIds.any(state.savingFineIds.contains)) {
      return true;
    }
    emit(state.copyWith(savingFineIds: {...state.savingFineIds, ...fineIds}));
    var saved = true;
    try {
      await save();
      // Stay busy until the new status is on screen.
      if (!isClosed) await loadFineBox(showLoading: false);
    } catch (_) {
      saved = false;
    }
    if (!isClosed) {
      emit(state.copyWith(
        savingFineIds: state.savingFineIds.difference(fineIds.toSet()),
      ));
    }
    return saved;
  }

  /// Reminds a player of what they owe. False when it could not be sent; a
  /// reminder somebody else sent a moment ago counts as sent.
  Future<bool> remind(int userId) async {
    if (state.remindingUserIds.contains(userId)) return true;
    emit(state.copyWith(
      remindingUserIds: {...state.remindingUserIds, userId},
    ));
    DateTime? sentAt;
    try {
      sentAt = (await _remindUser(userId)).sentAt;
    } catch (_) {}
    if (isClosed) return sentAt != null;
    emit(state.copyWith(
      remindingUserIds: state.remindingUserIds.difference({userId}),
      sentReminders: {
        ...state.sentReminders,
        if (sentAt != null) userId: sentAt,
      },
    ));
    return sentAt != null;
  }
}
