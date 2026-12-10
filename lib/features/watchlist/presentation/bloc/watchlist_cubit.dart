import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/models/ui_message.dart';
import 'package:stock_trader/core/result.dart';

import '../../data/models/watchlist.dart';
import '../../data/repositories/watchlist_repository.dart';
import 'watchlist_state.dart';

/// ViewModel for the Watchlist tab. The database stream is the truth; user
/// actions are written through the repository, and the screen updates when
/// the stream emits. Reordering and removing are the exceptions: they update
/// the screen at once (so a dragged row does not jump back and a swiped row
/// disappears) and then save, restoring the saved data if the save fails.
class WatchlistCubit extends Cubit<WatchlistState> {
  WatchlistCubit(this._repository) : super(const WatchlistState()) {
    _subscribe();
  }

  final WatchlistRepository _repository;
  StreamSubscription<Result<List<Watchlist>>>? _subscription;
  List<Watchlist> _saved = const [];
  int _messageId = 0;

  void _subscribe() {
    _subscription?.cancel();
    _subscription = _repository.watchWatchlists().listen(_onData);
  }

  /// Re-subscribe after a load failure.
  void retry() {
    emit(state.copyWith(status: WatchlistStatus.loading));
    _subscribe();
  }

  void _onData(Result<List<Watchlist>> result) {
    switch (result) {
      case Ok(value: final lists):
        _saved = lists;
        final stillExists = lists.any((w) => w.id == state.selectedId);
        emit(
          state.copyWith(
            status: WatchlistStatus.loaded,
            watchlists: lists,
            selectedId: () => stillExists
                ? state.selectedId
                : (lists.isEmpty ? null : lists.first.id),
            failureMessage: () => null,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            status: WatchlistStatus.failure,
            failureMessage: () => failure.message,
          ),
        );
    }
  }

  void selectWatchlist(int id) {
    if (state.watchlists.any((w) => w.id == id)) {
      emit(state.copyWith(selectedId: () => id));
    }
  }

  Future<void> createWatchlist(String name) async {
    final result = await _repository.createWatchlist(name);
    if (isClosed) return;
    switch (result) {
      case Ok(value: final id):
        // The new list may arrive from the stream before or after this line;
        // _onData keeps the selection as long as the id exists.
        emit(state.copyWith(selectedId: () => id));
        _info('Watchlist "${name.trim()}" created.');
      case Err(:final failure):
        _error(failure);
    }
  }

  Future<void> renameWatchlist(int id, String name) async {
    final result = await _repository.renameWatchlist(id, name);
    if (isClosed) return;
    if (result case Err(:final failure)) _error(failure);
  }

  Future<void> deleteWatchlist(int id) async {
    final result = await _repository.deleteWatchlist(id);
    if (isClosed) return;
    switch (result) {
      case Ok():
        _info('Watchlist deleted.');
      case Err(:final failure):
        _error(failure);
    }
  }

  Future<void> addStock(String symbol) async {
    final watchlist = state.selected;
    if (watchlist == null) return;
    final result = await _repository.addStock(watchlist.id, symbol);
    if (isClosed) return;
    if (result case Err(:final failure)) _error(failure);
  }

  /// Removes [symbol] from the screen at once (a swiped-away row must leave
  /// the tree in the same frame), then deletes it from the database.
  Future<void> removeStock(String symbol) async {
    final watchlist = state.selected;
    if (watchlist == null || !watchlist.symbols.contains(symbol)) return;
    _replaceSelected(
      watchlist.copyWith(
        symbols: [...watchlist.symbols.where((s) => s != symbol)],
      ),
    );
    final result = await _repository.removeStock(watchlist.id, symbol);
    if (isClosed) return;
    switch (result) {
      case Ok():
        _info('$symbol removed from ${watchlist.name}.');
      case Err(:final failure):
        emit(state.copyWith(watchlists: _saved));
        _error(failure);
    }
  }

  void _replaceSelected(Watchlist updated) => emit(
    state.copyWith(
      watchlists: [
        for (final w in state.watchlists) w.id == updated.id ? updated : w,
      ],
    ),
  );

  /// Moves [symbol] to [newIndex]. The gesture reports positions, but they
  /// are turned into a list of symbols straight away; identity is always
  /// the symbol.
  Future<void> moveStock(String symbol, int newIndex) async {
    final watchlist = state.selected;
    if (watchlist == null) return;
    final symbols = [...watchlist.symbols];
    if (!symbols.remove(symbol)) return;
    symbols.insert(newIndex.clamp(0, symbols.length), symbol);
    if (_sameOrder(symbols, watchlist.symbols)) return;

    _replaceSelected(watchlist.copyWith(symbols: symbols));

    final result = await _repository.reorderStocks(watchlist.id, symbols);
    if (isClosed) return;
    if (result case Err(:final failure)) {
      // Put the saved order back on screen.
      emit(state.copyWith(watchlists: _saved));
      _error(failure);
    }
  }

  static bool _sameOrder(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _error(Failure failure) =>
      emit(state.copyWith(message: UiMessage(++_messageId, failure.message)));

  void _info(String text) => emit(
    state.copyWith(message: UiMessage(++_messageId, text, isError: false)),
  );

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
