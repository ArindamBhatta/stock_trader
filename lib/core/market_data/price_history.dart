/// Recent prices of one stock, oldest first, for sparklines and the chart.
///
/// Prices are kept in fixed time buckets (the last price in each bucket),
/// so the history covers the same span of time whatever the tick rate is.
/// Immutable: each change returns a new instance, so a widget selecting one
/// symbol's history rebuilds only when that symbol moves.
class PriceHistory {
  PriceHistory._(this.points, this._bucketIndex);

  /// A history holding just [pricePaise], recorded at [at].
  factory PriceHistory.start(int pricePaise, DateTime at) =>
      PriceHistory._(List.unmodifiable([pricePaise]), _bucketOf(at));

  /// Width of one point on the chart.
  static const Duration bucket = Duration(milliseconds: 500);

  /// Points kept: 5 minutes of history.
  static const int capacity = 600;

  /// Prices in paise, oldest first. Never empty.
  final List<int> points;
  final int _bucketIndex;

  int get latest => points.last;

  /// The history after a trade at [pricePaise] at time [at]. A trade in the
  /// current bucket replaces its last point instead of adding one.
  PriceHistory add(int pricePaise, DateTime at) {
    final index = _bucketOf(at);
    if (index <= _bucketIndex) {
      final next = List.of(points)..[points.length - 1] = pricePaise;
      return PriceHistory._(List.unmodifiable(next), _bucketIndex);
    }
    final start = points.length >= capacity ? points.length - capacity + 1 : 0;
    return PriceHistory._(
      List.unmodifiable([...points.skip(start), pricePaise]),
      index,
    );
  }

  /// The most recent [count] points (or all, if there are fewer).
  List<int> lastPoints(int count) =>
      points.length <= count ? points : points.sublist(points.length - count);

  static int _bucketOf(DateTime at) =>
      at.microsecondsSinceEpoch ~/ bucket.inMicroseconds;
}
