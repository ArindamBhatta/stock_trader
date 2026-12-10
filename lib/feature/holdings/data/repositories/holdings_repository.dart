import 'package:stock_trader/core/db/app_database.dart';
import 'package:stock_trader/core/result.dart';

import '../models/holding.dart';

/// Read access to holdings. Only `TradingRepository` writes them, inside the
/// order transaction.
class HoldingsRepository {
  HoldingsRepository(this._db);

  final AppDatabase _db;

  Stream<Result<List<Holding>>> watchHoldings() => _db
      .select(_db.holdings)
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            Holding(
              symbol: r.symbol,
              quantity: r.quantity,
              investedPaise: r.investedPaise,
            ),
        ],
      )
      .asResult();
}
