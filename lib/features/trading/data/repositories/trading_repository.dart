import 'package:drift/drift.dart';
import 'package:stock_trader/core/db/app_database.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/result.dart';

import '../../domain/order_validator.dart';
import '../../domain/position_math.dart';

/// Executes orders. Wallet, holding and order history change together in
/// **one SQLite transaction**. If any check fails or any write throws, drift
/// rolls the whole transaction back, so there is never a debited wallet
/// without a holding, or a holding without an order record.
class TradingRepository {
  TradingRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// Shares held of [symbol] (0 if none). Updates after every order.
  Stream<Result<int>> watchHeldQuantity(String symbol) =>
      (_db.select(_db.holdings)..where((h) => h.symbol.equals(symbol)))
          .watchSingleOrNull()
          .map((row) => row?.quantity ?? 0)
          .asResult();

  Future<Result<Order>> executeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required int pricePaise,
  }) => guard(
    () => _db.transaction(() async {
      if (quantity <= 0 || quantity > OrderValidator.maxQuantity) {
        throw const FailureException(
          ValidationFailure('Quantity must be a positive whole number.'),
        );
      }
      if (pricePaise <= 0) {
        throw const FailureException(
          ValidationFailure('Price is not available.'),
        );
      }

      final wallet = await (_db.select(
        _db.wallet,
      )..where((w) => w.id.equals(AppDatabase.walletId))).getSingle();
      final row = await (_db.select(
        _db.holdings,
      )..where((h) => h.symbol.equals(symbol))).getSingleOrNull();
      final current = row == null
          ? Position.empty
          : Position(quantity: row.quantity, investedPaise: row.investedPaise);

      // The same rules the ticket shows, checked again here against the
      // stored data, because this is the step that counts.
      final problem = OrderValidator.checkAffordable(
        side: side,
        quantity: quantity,
        pricePaise: pricePaise,
        balancePaise: wallet.balancePaise,
        heldQuantity: current.quantity,
      );
      if (problem != null) throw FailureException(problem);

      final value = quantity * pricePaise;
      final Position next;
      final int newBalance;
      switch (side) {
        case OrderSide.buy:
          next = PositionMath.buy(current, quantity, pricePaise);
          newBalance = wallet.balancePaise - value;
        case OrderSide.sell:
          next = PositionMath.sell(current, quantity);
          newBalance = wallet.balancePaise + value;
      }

      // 1. Wallet
      await (_db.update(_db.wallet)
            ..where((w) => w.id.equals(AppDatabase.walletId)))
          .write(WalletCompanion(balancePaise: Value(newBalance)));

      // 2. Holding (a holding that drops to zero shares is deleted)
      if (next.quantity == 0) {
        await (_db.delete(
          _db.holdings,
        )..where((h) => h.symbol.equals(symbol))).go();
      } else {
        await _db
            .into(_db.holdings)
            .insertOnConflictUpdate(
              HoldingsCompanion.insert(
                symbol: symbol,
                quantity: next.quantity,
                investedPaise: next.investedPaise,
              ),
            );
      }

      // 3. Order history
      final executedAt = _clock();
      final id = await _db
          .into(_db.orders)
          .insert(
            OrdersCompanion.insert(
              symbol: symbol,
              side: side.name,
              quantity: quantity,
              pricePaise: pricePaise,
              valuePaise: value,
              executedAt: executedAt,
            ),
          );

      return Order(
        id: id,
        symbol: symbol,
        side: side,
        quantity: quantity,
        pricePaise: pricePaise,
        valuePaise: value,
        executedAt: executedAt,
      );
    }),
  );
}
