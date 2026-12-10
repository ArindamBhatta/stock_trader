import 'package:equatable/equatable.dart';
import 'package:stock_trader/core/market_data/stock.dart';
import 'package:stock_trader/core/models/ui_message.dart';
import 'package:stock_trader/features/holdings/data/models/holding.dart';
import 'package:stock_trader/features/watchlist/data/models/watchlist.dart';

/// How much recent history the chart shows. Points are
/// `PriceHistory.bucket` (500 ms) apart.
enum ChartRange {
  s30('30s', 60),
  m1('1m', 120),
  m5('5m', 600);

  const ChartRange(this.label, this.points);

  final String label;
  final int points;
}

class StockDetailsState extends Equatable {
  const StockDetailsState({
    required this.symbol,
    this.stock,
    this.range = ChartRange.m1,
    this.watchlists = const [],
    this.holding,
    this.message,
  });

  final String symbol;

  /// Null when [symbol] is not a listed stock.
  final Stock? stock;
  final ChartRange range;

  /// All watchlists, to show and toggle which ones contain this stock.
  final List<Watchlist> watchlists;

  /// The user's position in this stock, if any.
  final Holding? holding;
  final UiMessage? message;

  bool get isInAnyWatchlist =>
      watchlists.any((w) => w.symbols.contains(symbol));

  StockDetailsState copyWith({
    ChartRange? range,
    List<Watchlist>? watchlists,
    Holding? Function()? holding,
    UiMessage? message,
  }) => StockDetailsState(
    symbol: symbol,
    stock: stock,
    range: range ?? this.range,
    watchlists: watchlists ?? this.watchlists,
    holding: holding != null ? holding() : this.holding,
    message: message ?? this.message,
  );

  @override
  List<Object?> get props => [
    symbol,
    stock,
    range,
    watchlists,
    holding,
    message,
  ];
}
