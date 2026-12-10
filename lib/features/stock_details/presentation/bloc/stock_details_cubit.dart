import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/models/ui_message.dart';
import 'package:stock_trader/core/result.dart';
import 'package:stock_trader/features/holdings/data/models/holding.dart';
import 'package:stock_trader/features/holdings/data/repositories/holdings_repository.dart';
import 'package:stock_trader/features/watchlist/data/models/watchlist.dart';
import 'package:stock_trader/features/watchlist/data/repositories/watchlist_repository.dart';

import 'stock_details_state.dart';

/// ViewModel for the stock details screen: chart range, the user's position
/// in the stock, and which watchlists contain it (the bookmark button).
///
/// Live prices are not copied in here. The page reads them from the global
/// `QuotesCubit` through per-symbol selectors, like every other screen.
class StockDetailsCubit extends Cubit<StockDetailsState> {
  StockDetailsCubit({
    required String symbol,
    required MarketDataRepository market,
    required WatchlistRepository watchlists,
    required HoldingsRepository holdings,
  }) : _watchlists = watchlists,
       super(
         StockDetailsState(
           symbol: symbol,
           stock: market.stock(symbol).valueOrNull,
         ),
       ) {
    _watchlistSub = watchlists.watchWatchlists().listen((result) {
      switch (result) {
        case Ok(value: final lists):
          emit(state.copyWith(watchlists: lists));
        case Err(:final failure):
          _error(failure);
      }
    });
    _holdingsSub = holdings.watchHoldings().listen((result) {
      switch (result) {
        case Ok(value: final all):
          Holding? mine;
          for (final h in all) {
            if (h.symbol == symbol) mine = h;
          }
          emit(state.copyWith(holding: () => mine));
        case Err(:final failure):
          _error(failure);
      }
    });
  }

  final WatchlistRepository _watchlists;
  late final StreamSubscription<Result<List<Watchlist>>> _watchlistSub;
  late final StreamSubscription<Result<List<Holding>>> _holdingsSub;
  int _messageId = 0;

  void selectRange(ChartRange range) => emit(state.copyWith(range: range));

  /// Adds the stock to [watchlist], or removes it if it is already there.
  Future<void> toggleWatchlist(Watchlist watchlist) async {
    final symbol = state.symbol;
    final contains = watchlist.symbols.contains(symbol);
    final result = contains
        ? await _watchlists.removeStock(watchlist.id, symbol)
        : await _watchlists.addStock(watchlist.id, symbol);
    if (isClosed) return;
    switch (result) {
      case Ok():
        _info(
          contains
              ? 'Removed $symbol from ${watchlist.name}'
              : 'Added $symbol to ${watchlist.name}',
        );
      case Err(:final failure):
        _error(failure);
    }
  }

  void _error(Failure failure) =>
      emit(state.copyWith(message: UiMessage(++_messageId, failure.message)));

  void _info(String text) => emit(
    state.copyWith(message: UiMessage(++_messageId, text, isError: false)),
  );

  @override
  Future<void> close() async {
    await _watchlistSub.cancel();
    await _holdingsSub.cancel();
    return super.close();
  }
}
