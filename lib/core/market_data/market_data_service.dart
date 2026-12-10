import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';

// Simulates live market updates by changing stock prices periodically. It creates a continuous stream of simulated trades.
class PriceTick extends Equatable {
  const PriceTick({required this.symbol, required this.pricePaise});

  final String symbol;
  final int pricePaise;

  @override
  List<Object?> get props => [symbol, pricePaise];
}

/// The simulated exchange feed: the only price source in the app.
///
/// A **single** periodic timer drives every stock. On each timer tick every
/// stock gets a new price, and the whole batch is emitted as one event. So
/// with the default 200 ms interval the app receives 5 ticks per second per
/// stock, which is 50 price updates per second across the 10 stocks.
///
/// Price model: a random walk with mild mean reversion.
///
///     return = θ·dt·(ref − p)/p + σ·√dt·z,   z ~ N(0, 1)
///
/// * σ (volatility per √second) is scaled by √dt, so changing the tick rate
///   changes how often prices update, not how much they move per minute.
/// * The pull back towards the reference price keeps prices plausible during
///   long sessions instead of drifting without limit.
/// * Prices are rounded to the NSE tick size of ₹0.05 (5 paise).
///
/// Like a real exchange connection, this service only produces raw ticks.
/// Quote state (previous price, change, high/low) is kept by
/// `MarketDataRepository`.
class MarketDataService {
  MarketDataService({
    required Map<String, int> referencePricesPaise,
    Duration initialTickInterval = const Duration(milliseconds: 200),
    math.Random? random,
    this.volatilityPerSqrtSecond = 0.0008,
    this.meanReversionPerSecond = 0.001,
  }) : assert(referencePricesPaise.isNotEmpty),
       _reference = Map.unmodifiable(referencePricesPaise),
       _prices = Map.of(referencePricesPaise),
       _tickInterval = initialTickInterval,
       _random = random ?? math.Random();

  static const int tickSizePaise = 5;
  static const Duration minTickInterval = Duration(milliseconds: 20);

  final double volatilityPerSqrtSecond;
  final double meanReversionPerSecond;

  final Map<String, int> _reference;
  final Map<String, int> _prices;
  final math.Random _random;
  final StreamController<List<PriceTick>> _controller =
      StreamController<List<PriceTick>>.broadcast();

  Timer? _timer;
  Duration _tickInterval;
  bool _disposed = false;

  /// Batches of ticks (one per stock) emitted on every timer tick.
  Stream<List<PriceTick>> get ticks => _controller.stream;

  Duration get tickInterval => _tickInterval;
  bool get isRunning => _timer != null;

  void start() {
    if (_disposed || _timer != null) return;
    _timer = Timer.periodic(_tickInterval, (_) => emitTick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Changes the tick interval. If the feed is running it restarts with the
  /// new interval, so there is still exactly one timer.
  void setTickInterval(Duration interval) {
    if (interval < minTickInterval) {
      throw ArgumentError.value(interval, 'interval', 'below $minTickInterval');
    }
    _tickInterval = interval;
    if (isRunning) {
      stop();
      start();
    }
  }

  /// Generates the next batch of prices (one per stock) without emitting.
  List<PriceTick> nextTick() {
    final dt = _tickInterval.inMicroseconds / Duration.microsecondsPerSecond;
    final batch = <PriceTick>[];
    for (final entry in _prices.entries) {
      final symbol = entry.key;
      final price = entry.value;
      final reference = _reference[symbol]!;
      final pullBack =
          meanReversionPerSecond * dt * (reference - price) / price;
      final shock = volatilityPerSqrtSecond * math.sqrt(dt) * _gaussian();
      final next = _roundToTick(price * (1 + pullBack + shock));
      _prices[symbol] = next;
      batch.add(PriceTick(symbol: symbol, pricePaise: next));
    }
    return batch;
  }

  /// Generates one batch and emits it on [ticks]. The timer calls this;
  /// tests call it directly for deterministic ticks.
  void emitTick() {
    if (_controller.isClosed) return;
    _controller.add(List.unmodifiable(nextTick()));
  }

  int _roundToTick(double paise) {
    final ticks = (paise / tickSizePaise).round();
    return math.max(1, ticks) * tickSizePaise;
  }

  /// Standard normal sample (Box–Muller).
  double _gaussian() {
    final u1 = 1.0 - _random.nextDouble(); // (0, 1], avoids log(0)
    final u2 = _random.nextDouble();
    return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }

  Future<void> dispose() async {
    _disposed = true;
    stop();
    await _controller.close();
  }
}
