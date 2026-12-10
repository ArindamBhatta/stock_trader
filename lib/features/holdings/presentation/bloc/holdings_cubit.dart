import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/market_data/quote.dart';
import 'package:stock_trader/core/result.dart';

import '../../data/models/holding.dart';
import '../../data/repositories/holdings_repository.dart';
import '../../domain/holdings_math.dart';
import 'holdings_state.dart';

/// ViewModel for the Holdings tab.
///
/// It combines holdings (database stream) with prices (central quotes) to
/// keep [HoldingsState.order] sorted. It sorts again on every tick, because
/// price moves can change the P&L or value order. Bloc skips an emit that
/// equals the current state, so the list only rebuilds when the order
/// really changes. The figures in each row update through their own
/// selectors.
class HoldingsCubit extends Cubit<HoldingsState> {
  HoldingsCubit(this._holdingsRepository, this._market)
    : _quotes = _market.snapshot,
      super(const HoldingsState()) {
    _subscribe();
    _quotesSub = _market.watchQuotes().listen((quotes) {
      _quotes = quotes;
      _resort();
    });
  }

  final HoldingsRepository _holdingsRepository;
  final MarketDataRepository _market;
  Map<String, Quote> _quotes;
  StreamSubscription<Result<List<Holding>>>? _holdingsSub;
  late final StreamSubscription<Map<String, Quote>> _quotesSub;

  void _subscribe() {
    _holdingsSub?.cancel();
    _holdingsSub = _holdingsRepository.watchHoldings().listen((result) {
      switch (result) {
        case Ok(value: final list):
          final holdings = {for (final h in list) h.symbol: h};
          emit(
            state.copyWith(
              status: HoldingsStatus.loaded,
              holdings: holdings,
              order: HoldingsSorter.sort(list, _quotes, state.sort),
              failureMessage: () => null,
            ),
          );
        case Err(:final failure):
          emit(
            state.copyWith(
              status: HoldingsStatus.failure,
              failureMessage: () => failure.message,
            ),
          );
      }
    });
  }

  void retry() {
    emit(state.copyWith(status: HoldingsStatus.loading));
    _subscribe();
  }

  void changeSort(HoldingsSort sort) {
    emit(
      state.copyWith(
        sort: sort,
        order: HoldingsSorter.sort(state.holdings.values, _quotes, sort),
      ),
    );
  }

  void _resort() {
    if (state.status != HoldingsStatus.loaded) return;
    emit(
      state.copyWith(
        order: HoldingsSorter.sort(state.holdings.values, _quotes, state.sort),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _holdingsSub?.cancel();
    await _quotesSub.cancel();
    return super.close();
  }
}
