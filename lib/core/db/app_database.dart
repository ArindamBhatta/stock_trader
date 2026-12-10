import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// All persisted state: watchlists, wallet, holdings and order history.
// Market prices are not stored; they are simulated again on every start.
//
// Money columns are integer paise (see `Money`). CHECK constraints guard the
// invariants (quantity > 0, balance >= 0) even if a code path forgets to.

@DataClassName('WatchlistRow')
class Watchlists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 30)();
}

/// One stock in one watchlist. The primary key (watchlist, symbol) makes
/// duplicates in the same watchlist impossible; `position` stores the order.
@DataClassName('WatchlistItemRow')
class WatchlistItems extends Table {
  IntColumn get watchlistId =>
      integer().references(Watchlists, #id, onDelete: KeyAction.cascade)();
  TextColumn get symbol => text()();
  IntColumn get position => integer()();

  @override
  Set<Column<Object>> get primaryKey => {watchlistId, symbol};
}

/// A single row (id = [AppDatabase.walletId]) holding the cash balance.
@DataClassName('WalletRow')
class Wallet extends Table {
  IntColumn get id => integer()();
  IntColumn get balancePaise => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (balance_paise >= 0)'];
}

/// Holding per symbol. Stores the total cost (invested paise), not an
/// average, so the weighted average stays exact (see `PositionMath`).
@DataClassName('HoldingRow')
class Holdings extends Table {
  TextColumn get symbol => text()();
  IntColumn get quantity => integer()();
  IntColumn get investedPaise => integer()();

  @override
  Set<Column<Object>> get primaryKey => {symbol};

  @override
  List<String> get customConstraints => [
    'CHECK (quantity > 0)',
    'CHECK (invested_paise >= 0)',
  ];
}

@DataClassName('OrderRow')
class Orders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get symbol => text()();
  TextColumn get side => text()();
  IntColumn get quantity => integer()();
  IntColumn get pricePaise => integer()();
  IntColumn get valuePaise => integer()();
  DateTimeColumn get executedAt => dateTime()();

  @override
  List<String> get customConstraints => [
    'CHECK (quantity > 0)',
    "CHECK (side IN ('buy', 'sell'))",
  ];
}

@DriftDatabase(tables: [Watchlists, WatchlistItems, Wallet, Holdings, Orders])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The on-device database file (`stock_trader.sqlite` in the app's
  /// documents directory).
  factory AppDatabase.onDevice() =>
      AppDatabase(driftDatabase(name: 'stock_trader'));

  static const int walletId = 1;

  /// Starting cash for a new install: ₹10,00,000.
  static const int initialBalancePaise = 100000000;

  /// Watchlists created on first launch. HDFCBANK and ICICIBANK are in both
  /// on purpose, to show that the same stock in two watchlists shows the
  /// same central price.
  static const Map<String, List<String>> seedWatchlists = {
    'Watchlist 1': ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK'],
    'Banks': ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
  };

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seed();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Opens the database and runs migrations now, so a broken database is
  /// found at startup (and shown with a retry button) rather than on the
  /// first screen that reads it.
  Future<void> ensureOpen() => customSelect('SELECT 1').get();

  Future<void> _seed() => transaction(() async {
    await into(wallet).insert(
      WalletCompanion.insert(
        id: const Value(walletId),
        balancePaise: initialBalancePaise,
      ),
    );
    for (final entry in seedWatchlists.entries) {
      final id = await into(watchlists)
          .insert(WatchlistsCompanion.insert(name: entry.key));
      for (final (index, symbol) in entry.value.indexed) {
        await into(watchlistItems).insert(
          WatchlistItemsCompanion.insert(
            watchlistId: id,
            symbol: symbol,
            position: index,
          ),
        );
      }
    }
  });
}
