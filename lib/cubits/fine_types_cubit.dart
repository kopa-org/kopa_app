import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/repository/fines_repository.dart';

enum FineTypesStatus { loading, loaded, failure }

/// Something that could not be saved, for the page to tell about.
enum FineTypesError { price, inUse, delete, create, exists }

class FineTypesState extends Equatable {
  final FineTypesStatus status;

  /// With the prices on screen, which may still be on their way to the server.
  final List<FineTypeDetails> types;

  /// The type whose price is being changed.
  final int? openId;

  /// The form for a new type is open.
  final bool adding;
  final bool saving;

  /// The type just deleted, while it can be brought back.
  final FineTypeDetails? deleted;

  const FineTypesState({
    this.status = FineTypesStatus.loading,
    this.types = const [],
    this.openId,
    this.adding = false,
    this.saving = false,
    this.deleted,
  });

  FineTypesState copyWith({
    FineTypesStatus? status,
    List<FineTypeDetails>? types,
    int? Function()? openId,
    bool? adding,
    bool? saving,
    FineTypeDetails? Function()? deleted,
  }) =>
      FineTypesState(
        status: status ?? this.status,
        types: types ?? this.types,
        openId: openId == null ? this.openId : openId(),
        adding: adding ?? this.adding,
        saving: saving ?? this.saving,
        deleted: deleted == null ? this.deleted : deleted(),
      );

  @override
  List<Object?> get props => [status, types, openId, adding, saving, deleted];
}

/// The team's fine types: change a price, add one, delete one and regret it.
class FineTypesCubit extends Cubit<FineTypesState> {
  FineTypesCubit({
    required this.onFailure,
    this.onAmountSaved,
    bool startAdding = false,
    Future<List<FineTypeDetails>> Function()? load,
    Future<void> Function(int id, int amount)? saveAmount,
    Future<void> Function(String title, String amount)? create,
    Future<void> Function(int id)? delete,
    this.saveDelay = const Duration(milliseconds: 600),
  })  : _load = load ?? FinesRepository.getFineTypes,
        _saveAmount = saveAmount ?? FinesRepository.updateFineTypeAmount,
        _create = create ?? FinesRepository.createFineType,
        _delete = delete ?? FinesRepository.deleteFineType,
        super(FineTypesState(adding: startAdding));

  final void Function(FineTypesError error) onFailure;
  final void Function()? onAmountSaved;
  final Future<List<FineTypeDetails>> Function() _load;
  final Future<void> Function(int id, int amount) _saveAmount;
  final Future<void> Function(String title, String amount) _create;
  final Future<void> Function(int id) _delete;

  /// Several taps on "+" become one request.
  final Duration saveDelay;

  /// Prices the server has, prices it should get, and what is under way.
  final _saved = <int, int>{};
  final _wanted = <int, int>{};
  final _timers = <int, Timer>{};
  final _saving = <int>{};

  Future<void> load() async {
    if (state.types.isEmpty) {
      emit(state.copyWith(status: FineTypesStatus.loading));
    }
    try {
      final types = await _load();
      if (isClosed) return;
      for (final type in types) {
        _saved[type.id] = type.defaultAmount;
      }
      emit(state.copyWith(
        status: FineTypesStatus.loaded,
        types: [
          for (final type in types)
            type.withAmount(_wanted[type.id] ?? type.defaultAmount),
        ],
      ));
    } catch (_) {
      if (isClosed || state.types.isNotEmpty) return;
      emit(state.copyWith(status: FineTypesStatus.failure));
    }
  }

  /// Opens a type to change its price, or closes it again.
  void toggle(int id) {
    final open = state.openId;
    if (open != null) unawaited(_flush(open));
    emit(state.copyWith(
      openId: () => open == id ? null : id,
      adding: false,
    ));
  }

  void setAmount(int id, int amount) {
    _wanted[id] = amount;
    _showAmount(id, amount);
    _timers.remove(id)?.cancel();
    _timers[id] = Timer(saveDelay, () => _flush(id));
  }

  void _showAmount(int id, int amount) => emit(state.copyWith(types: [
        for (final type in state.types)
          type.id == id ? type.withAmount(amount) : type,
      ]));

  /// Saves the price now. One request at a time per type, so the last price
  /// chosen is also the last one saved.
  Future<void> _flush(int id) async {
    _timers.remove(id)?.cancel();
    if (_saving.contains(id)) return;
    _saving.add(id);
    try {
      while (_wanted[id] != null && _wanted[id] != _saved[id]) {
        final amount = _wanted[id]!;
        await _saveAmount(id, amount);
        _saved[id] = amount;
        onAmountSaved?.call();
      }
      _wanted.remove(id);
    } catch (_) {
      _wanted.remove(id);
      _timers.remove(id)?.cancel();
      if (!isClosed) _showAmount(id, _saved[id]!);
      onFailure(FineTypesError.price);
    } finally {
      _saving.remove(id);
    }
  }

  void startAdding() {
    final open = state.openId;
    if (open != null) unawaited(_flush(open));
    emit(state.copyWith(
      adding: true,
      openId: () => null,
      deleted: () => null,
    ));
  }

  Future<bool> add(String title, int amount) async {
    final name = title.trim();
    if (name.isEmpty || state.saving) return false;
    if (state.types.any((t) => t.title.toLowerCase() == name.toLowerCase())) {
      onFailure(FineTypesError.exists);
      return false;
    }
    emit(state.copyWith(saving: true));
    try {
      await _create(name, '$amount');
    } catch (_) {
      if (!isClosed) emit(state.copyWith(saving: false));
      onFailure(FineTypesError.create);
      return false;
    }
    if (isClosed) return true;
    await load();
    if (!isClosed) emit(state.copyWith(saving: false, adding: false));
    return true;
  }

  /// Deletes a type nobody has a fine of. False when it could not.
  Future<bool> delete(FineTypeDetails type) async {
    if (state.saving) return false;
    _timers.remove(type.id)?.cancel();
    _wanted.remove(type.id);
    emit(state.copyWith(saving: true));
    try {
      await _delete(type.id);
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(saving: false));
        _showAmount(type.id, _saved[type.id] ?? type.defaultAmount);
      }
      onFailure(error is FineTypeInUseException
          ? FineTypesError.inUse
          : FineTypesError.delete);
      return false;
    }
    if (isClosed) return true;
    emit(state.copyWith(
      saving: false,
      types: [
        for (final other in state.types)
          if (other.id != type.id) other,
      ],
      openId: () => null,
      deleted: () => type,
    ));
    return true;
  }

  /// Brings the deleted type back. It had no fines, so a new one with the
  /// same name and price is the same thing.
  Future<void> undoDelete() async {
    final type = state.deleted;
    if (type == null || state.saving) return;
    emit(state.copyWith(saving: true));
    try {
      await _create(type.title, '${type.defaultAmount}');
    } catch (_) {
      if (!isClosed) emit(state.copyWith(saving: false));
      onFailure(FineTypesError.create);
      return;
    }
    if (isClosed) return;
    emit(state.copyWith(deleted: () => null));
    await load();
    if (!isClosed) emit(state.copyWith(saving: false));
  }

  @override
  Future<void> close() {
    // A price changed right before leaving is still saved.
    for (final id in _wanted.keys.toList()) {
      unawaited(_flush(id));
    }
    return super.close();
  }
}
