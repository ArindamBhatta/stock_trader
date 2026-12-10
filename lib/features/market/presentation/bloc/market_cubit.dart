import 'dart:async';
import 'dart:collection';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/market_data/quote.dart';
import 'package:stock_trader/core/market_data/stock.dart';

class MarketState extends Equatable {
  const MarketState({
    required this.isRunning,
    required this.ticksPerSecond,
    required this.stocks,
    this.measuredUpdatesPerSecond = 0,
    this.sector,
    this.query = '',
  });

  final bool isRunning;

  /// Every listed stock, in display order.
  final List<Stock> stocks;

  /// Sector filter; null shows all sectors.
  final String? sector;

  /// Search text, matched against symbol and company name.
  final String query;

  int get stockCount => stocks.length;

  /// Sectors in the order they first appear in the stock list.
  List<String> get sectors => {for (final s in stocks) s.sector}.toList();

  /// The stocks matching [sector] and [query].
  List<Stock> get visibleStocks {
    final q = query.trim().toUpperCase();
    return [
      for (final s in stocks)
        if ((sector == null || s.sector == sector) &&
            (q.isEmpty ||
                s.symbol.contains(q) ||
                s.name.toUpperCase().contains(q)))
          s,
    ];
  }

  /// Configured ticks per second for each stock.
  final int ticksPerSecond;

  /// Expected price updates per second across all stocks.
  int get targetUpdatesPerSecond => ticksPerSecond * stockCount;

  /// Price updates (all stocks) actually received in the last second.
  final int measuredUpdatesPerSecond;

  MarketState copyWith({
    bool? isRunning,
    int? ticksPerSecond,
    int? measuredUpdatesPerSecond,
    String? Function()? sector,
    String? query,
  }) => MarketState(
    isRunning: isRunning ?? this.isRunning,
    ticksPerSecond: ticksPerSecond ?? this.ticksPerSecond,
    stocks: stocks,
    measuredUpdatesPerSecond:
        measuredUpdatesPerSecond ?? this.measuredUpdatesPerSecond,
    sector: sector != null ? sector() : this.sector,
    query: query ?? this.query,
  );

  @override
  List<Object?> get props => [
    isRunning,
    ticksPerSecond,
    stocks,
    measuredUpdatesPerSecond,
    sector,
    query,
  ];
}

/// ViewModel for the Market tab: sector filter and search, plus the feed
/// controls (start/stop, tick rate, measured update rate).
///
/// It does not create a price timer. It changes the single shared feed
/// through `MarketDataRepository`. The measured rate is counted over a
/// sliding one-second window of received updates.
class MarketCubit extends Cubit<MarketState> {
  MarketCubit(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(
        MarketState(
          isRunning: _repository.isFeedRunning,
          ticksPerSecond:
              Duration.microsecondsPerSecond ~/
              _repository.tickInterval.inMicroseconds,
          stocks: _repository.stocks,
        ),
      ) {
    _subscription = _repository.watchUpdates().listen(_onUpdates);
  }

  /// Rates offered on screen. 5/s per stock (50/s total) is the required
  /// stress level; 20/s (200/s total) is well beyond it.
  static const List<int> rateOptions = [1, 2, 5, 10, 20];

  final MarketDataRepository _repository;
  final DateTime Function() _clock;
  late final StreamSubscription<List<Quote>> _subscription;
  final Queue<(DateTime, int)> _window = Queue();

  void _onUpdates(List<Quote> updates) {
    final now = _clock();
    _window.add((now, updates.length));
    final cutoff = now.subtract(const Duration(seconds: 1));
    while (_window.isNotEmpty && !_window.first.$1.isAfter(cutoff)) {
      _window.removeFirst();
    }
    final count = _window.fold<int>(0, (sum, e) => sum + e.$2);
    emit(state.copyWith(measuredUpdatesPerSecond: count));
  }

  void selectSector(String? sector) =>
      emit(state.copyWith(sector: () => sector));

  void search(String query) => emit(state.copyWith(query: query));

  void setTicksPerSecond(int ticksPerSecond) {
    _repository.setTicksPerSecond(ticksPerSecond);
    emit(state.copyWith(ticksPerSecond: ticksPerSecond));
  }

  void toggleFeed() {
    if (_repository.isFeedRunning) {
      _repository.stopFeed();
      _window.clear();
      emit(state.copyWith(isRunning: false, measuredUpdatesPerSecond: 0));
    } else {
      _repository.startFeed();
      emit(state.copyWith(isRunning: true));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
