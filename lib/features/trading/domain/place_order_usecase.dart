import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/result.dart';

import '../data/repositories/trading_repository.dart';

/// Places a market order at the latest price.
///
/// This needs two repositories (prices and trading). Repositories do not
/// depend on each other, so the use-case connects them. It reads the LTP at
/// the moment of submission, not the price the screen showed a moment ago,
/// and passes it to the transactional [TradingRepository.executeOrder].
class PlaceOrderUseCase {
  PlaceOrderUseCase(this._market, this._trading);

  final MarketDataRepository _market;
  final TradingRepository _trading;

  Future<Result<Order>> call({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) async {
    final quote = _market.latestQuote(symbol);
    switch (quote) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final q):
        return _trading.executeOrder(
          symbol: symbol,
          side: side,
          quantity: quantity,
          pricePaise: q.ltpPaise,
        );
    }
  }
}
