import 'package:drift/drift.dart';
import 'package:stock_trader/core/db/app_database.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/result.dart';

/// Read access to the order history (newest first).
class OrdersRepository {
  OrdersRepository(this._db);

  final AppDatabase _db;

  Stream<Result<List<Order>>> watchOrders() =>
      (_db.select(_db.orders)..orderBy([(o) => OrderingTerm.desc(o.id)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                Order(
                  id: r.id,
                  symbol: r.symbol,
                  side: OrderSide.fromName(r.side),
                  quantity: r.quantity,
                  pricePaise: r.pricePaise,
                  valuePaise: r.valuePaise,
                  executedAt: r.executedAt,
                ),
            ],
          )
          .asResult();
}
