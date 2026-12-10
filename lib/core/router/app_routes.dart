import '../models/order.dart';

/// Route paths. Kept apart from `app_router.dart` so feature pages can link
/// to each other without importing the router (and every other feature).
abstract final class AppRoutes {
  static const watchlist = '/watchlist';
  static const market = '/market';
  static const holdings = '/holdings';
  static const orders = '/orders';
  static const tradePath = '/trade';
  static const stockPath = '/stock/:symbol';

  /// Details (chart, day range, position) for one stock.
  static String stock(String symbol) => '/stock/${Uri.encodeComponent(symbol)}';

  /// The Buy/Sell ticket with [symbol] and [side] preselected.
  static String trade(String symbol, {OrderSide side = OrderSide.buy}) => Uri(
    path: tradePath,
    queryParameters: {'symbol': symbol, 'side': side.name},
  ).toString();
}
