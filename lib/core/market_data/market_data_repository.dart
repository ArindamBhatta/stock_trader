import 'dart:async';

import '../result.dart';
import 'market_data_service.dart';
import 'price_history.dart';
import 'quote.dart';
import 'stock.dart';

/// The app's single source of truth for prices.
///
/// It subscribes **once** to [MarketDataService], folds each tick into an
/// immutable [Quote] per symbol, and re-broadcasts:
///
/// * [watchQuotes]: a snapshot of all quotes after every batch. The global
///   `QuotesCubit` listens to this, and widgets select one symbol from it.
/// * [watchUpdates]: only the quotes that changed in a batch (for the feed
///   statistics on the Market screen).
///
/// Alongside the quotes it keeps a short [PriceHistory] per symbol for the
/// sparklines and the price chart. It is updated in the same step as the
/// quotes, before they are broadcast, so the two always agree.
///
/// Every screen reads the same quotes, so the same stock always shows the
/// same price everywhere, including in two watchlists. Prices keep updating
/// while you move between screens, and a screen you come back to reads the
/// current snapshot straight away.
/// 
/// Acts as the central market state. It ensures every screen shows the same current price, supports individual stock subscriptions, and feeds data to watchlists and charts.
/// 
class MarketDataRepository {
  MarketDataRepository(
    this._service, {
    List<Stock> stocks = kStocks,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _stocks = {for (final s in stocks) s.symbol: s},
       _quotes = {
         for (final s in stocks)
           s.symbol: Quote.initial(s.symbol, s.initialPricePaise),
       } {
    final now = _clock();
    _histories = Map.unmodifiable({
      for (final s in stocks)
        s.symbol: PriceHistory.start(s.initialPricePaise, now),
    });
    _subscription = _service.ticks.listen(_onTicks);
  }

  final MarketDataService _service;
  final DateTime Function() _clock;
  final Map<String, Stock> _stocks;
  Map<String, Quote> _quotes;
  late Map<String, PriceHistory> _histories;
  late final StreamSubscription<List<PriceTick>> _subscription;

  final StreamController<Map<String, Quote>> _quotesController =
      StreamController<Map<String, Quote>>.broadcast();
  final StreamController<List<Quote>> _updatesController =
      StreamController<List<Quote>>.broadcast();

  /// All stocks in display order.
  List<Stock> get stocks => List.unmodifiable(_stocks.values);

  /// The latest quotes, keyed by symbol. Immutable.
  Map<String, Quote> get snapshot => _quotes;

  /// Recent price history per symbol, matching [snapshot]. Immutable.
  Map<String, PriceHistory> get histories => _histories;

  Stream<Map<String, Quote>> watchQuotes() => _quotesController.stream;

  Stream<List<Quote>> watchUpdates() => _updatesController.stream;

  /// Stream of one stock's quote, starting with its current value.
  ///
  /// It subscribes to the central stream in the same moment it is listened
  /// to, so no tick can fall between "current value" and "updates" (an
  /// `async*` generator would subscribe one microtask late).
  Stream<Quote> watchQuote(String symbol) {
    StreamSubscription<Map<String, Quote>>? source;
    Quote? last;
    late final StreamController<Quote> controller;
    void push(Quote? quote) {
      if (quote == null || quote == last) return;
      last = quote;
      controller.add(quote);
    }

    controller = StreamController<Quote>(
      onListen: () {
        push(_quotes[symbol]);
        source = _quotesController.stream.listen(
          (quotes) => push(quotes[symbol]),
          onDone: controller.close,
        );
      },
      onCancel: () => source?.cancel(),
    );
    return controller.stream;
  }

  Result<Stock> stock(String symbol) {
    final stock = _stocks[symbol];
    return stock == null
        ? Err(NotFoundFailure('Unknown stock "$symbol".'))
        : Ok(stock);
  }

  /// The price an order executes at: the latest LTP when this is called.
  Result<Quote> latestQuote(String symbol) {
    final quote = _quotes[symbol];
    return quote == null
        ? Err(NotFoundFailure('No market price for "$symbol".'))
        : Ok(quote);
  }

  bool get isFeedRunning => _service.isRunning;
  Duration get tickInterval => _service.tickInterval;

  void startFeed() => _service.start();
  void stopFeed() => _service.stop();

  /// Sets how many price updates each stock gets per second.
  void setTicksPerSecond(int ticksPerSecond) {
    if (ticksPerSecond <= 0) {
      throw ArgumentError.value(ticksPerSecond, 'ticksPerSecond');
    }
    _service.setTickInterval(
      Duration(microseconds: Duration.microsecondsPerSecond ~/ ticksPerSecond),
    );
  }

  void _onTicks(List<PriceTick> ticks) {
    final now = _clock();
    final next = Map.of(_quotes);
    final nextHistories = Map.of(_histories);
    final changed = <Quote>[];
    for (final tick in ticks) {
      final old = next[tick.symbol];
      if (old == null) continue; // a symbol we do not list; ignore it
      final updated = old.withPrice(tick.pricePaise);
      next[tick.symbol] = updated;
      nextHistories[tick.symbol] = nextHistories[tick.symbol]!.add(
        tick.pricePaise,
        now,
      );
      changed.add(updated);
    }
    _quotes = Map.unmodifiable(next);
    _histories = Map.unmodifiable(nextHistories);
    if (!_quotesController.isClosed) _quotesController.add(_quotes);
    if (!_updatesController.isClosed) _updatesController.add(changed);
  }

  Future<void> dispose() async {
    await _subscription.cancel();
    await _quotesController.close();
    await _updatesController.close();
  }
}
