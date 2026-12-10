import '../db/app_database.dart';
import '../result.dart';

/// Read access to the cash balance. Only `TradingRepository` changes the
/// balance, inside the same transaction as the order and the holding.
class WalletRepository {
  WalletRepository(this._db);

  final AppDatabase _db;

  Stream<Result<int>> watchBalancePaise() =>
      (_db.select(_db.wallet)..where((w) => w.id.equals(AppDatabase.walletId)))
          .watchSingle()
          .map((row) => row.balancePaise)
          .asResult();
}
