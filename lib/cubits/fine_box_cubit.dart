import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/state/app_data_changes.dart';

enum FineBoxStatus { initial, loading, loaded, failure }

class FineBoxState extends Equatable {
  final FineBoxStatus status;
  final FineBoxDetails? fineBox;
  final FineBoxStatus fineTypesStatus;
  final List<FineTypeDetails> fineTypes;

  const FineBoxState({
    this.status = FineBoxStatus.initial,
    this.fineBox,
    this.fineTypesStatus = FineBoxStatus.initial,
    this.fineTypes = const [],
  });

  FineBoxState copyWith({
    FineBoxStatus? status,
    FineBoxDetails? fineBox,
    FineBoxStatus? fineTypesStatus,
    List<FineTypeDetails>? fineTypes,
  }) {
    return FineBoxState(
      status: status ?? this.status,
      fineBox: fineBox ?? this.fineBox,
      fineTypesStatus: fineTypesStatus ?? this.fineTypesStatus,
      fineTypes: fineTypes ?? this.fineTypes,
    );
  }

  @override
  List<Object?> get props => [status, fineBox, fineTypesStatus, fineTypes];
}

/// The fine box and its fine types. The fine box tab stays alive in the
/// background, so [dataChanges] (by default every write in the app) keeps it
/// current when fines are given, paid or deleted anywhere, such as from a
/// match.
class FineBoxCubit extends Cubit<FineBoxState> {
  final Future<FineBoxDetails> Function() _loadFineBox;
  final Future<List<FineTypeDetails>> Function() _loadFineTypes;
  late final AppDataChangeSubscription _dataChanges;

  /// Bumped per fetch, so a slow older response never overwrites a newer one.
  int _fineBoxGeneration = 0;
  int _fineTypesGeneration = 0;

  FineBoxCubit({
    Future<FineBoxDetails> Function()? loadFineBox,
    Future<List<FineTypeDetails>> Function()? loadFineTypes,
    Stream<AppDataChange>? dataChanges,
  })  : _loadFineBox = loadFineBox ?? FinesRepository.getFineBox,
        _loadFineTypes = loadFineTypes ?? FinesRepository.getFineTypes,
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
      emit(state.copyWith(status: FineBoxStatus.loaded, fineBox: fineBox));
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
}
