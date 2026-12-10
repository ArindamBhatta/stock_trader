import 'package:drift/drift.dart';
import 'package:stock_trader/core/db/app_database.dart';
import 'package:stock_trader/core/result.dart';

import '../models/watchlist.dart';

/// Watchlists and their ordered stocks, stored in SQLite.
///
/// Every multi-row write runs in one transaction, so a reorder or a delete
/// is never half applied.
class WatchlistRepository {
  WatchlistRepository(this._db, this._knownSymbols);

  static const int maxNameLength = 30;

  final AppDatabase _db;
  final Set<String> _knownSymbols;

  /// All watchlists (oldest first) with their symbols in saved order.
  /// Emits again after every change.
  Stream<Result<List<Watchlist>>> watchWatchlists() {
    final query =
        _db.select(_db.watchlists).join([
          leftOuterJoin(
            _db.watchlistItems,
            _db.watchlistItems.watchlistId.equalsExp(_db.watchlists.id),
          ),
        ])..orderBy([
          OrderingTerm.asc(_db.watchlists.id),
          OrderingTerm.asc(_db.watchlistItems.position),
        ]);

    return query.watch().map((rows) {
      final names = <int, String>{};
      final symbols = <int, List<String>>{};
      for (final row in rows) {
        final list = row.readTable(_db.watchlists);
        names[list.id] = list.name;
        final item = row.readTableOrNull(_db.watchlistItems);
        final listSymbols = symbols.putIfAbsent(list.id, () => []);
        if (item != null) listSymbols.add(item.symbol);
      }
      return [
        for (final id in names.keys)
          Watchlist(
            id: id,
            name: names[id]!,
            symbols: List.unmodifiable(symbols[id]!),
          ),
      ];
    }).asResult();
  }

  Future<Result<int>> createWatchlist(String name) => guard(
    () => _db.transaction(() async {
      final cleaned = await _validateName(name);
      return _db
          .into(_db.watchlists)
          .insert(WatchlistsCompanion.insert(name: cleaned));
    }),
  );

  Future<Result<void>> renameWatchlist(int id, String name) => guard(
    () => _db.transaction(() async {
      final cleaned = await _validateName(name, excludeId: id);
      final updated =
          await (_db.update(_db.watchlists)..where((w) => w.id.equals(id)))
              .write(WatchlistsCompanion(name: Value(cleaned)));
      if (updated == 0) throw _watchlistNotFound;
    }),
  );

  Future<Result<void>> deleteWatchlist(int id) => guard(
    () => _db.transaction(() async {
      // Foreign-key CASCADE also does this; deleting explicitly keeps the
      // behaviour correct even if the pragma were ever off.
      await (_db.delete(
        _db.watchlistItems,
      )..where((i) => i.watchlistId.equals(id))).go();
      final deleted = await (_db.delete(
        _db.watchlists,
      )..where((w) => w.id.equals(id))).go();
      if (deleted == 0) throw _watchlistNotFound;
    }),
  );

  Future<Result<void>> addStock(int watchlistId, String symbol) => guard(
    () => _db.transaction(() async {
      if (!_knownSymbols.contains(symbol)) {
        throw FailureException(NotFoundFailure('Unknown stock "$symbol".'));
      }
      final items = await _items(watchlistId);
      if (items.any((i) => i.symbol == symbol)) {
        throw FailureException(
          DuplicateStockFailure('$symbol is already in this watchlist.'),
        );
      }
      final nextPosition = items.isEmpty ? 0 : items.last.position + 1;
      await _db
          .into(_db.watchlistItems)
          .insert(
            WatchlistItemsCompanion.insert(
              watchlistId: watchlistId,
              symbol: symbol,
              position: nextPosition,
            ),
          );
    }),
  );

  Future<Result<void>> removeStock(int watchlistId, String symbol) =>
      guard(() async {
        await (_db.delete(_db.watchlistItems)..where(
              (i) =>
                  i.watchlistId.equals(watchlistId) & i.symbol.equals(symbol),
            ))
            .go();
      });

  /// Saves a new order. [orderedSymbols] must contain exactly the stocks
  /// currently in the watchlist; otherwise (for example if a stock was
  /// removed meanwhile) nothing is changed and a failure is returned.
  Future<Result<void>> reorderStocks(
    int watchlistId,
    List<String> orderedSymbols,
  ) => guard(
    () => _db.transaction(() async {
      final items = await _items(watchlistId);
      final current = items.map((i) => i.symbol).toSet();
      final requested = orderedSymbols.toSet();
      if (orderedSymbols.length != current.length ||
          requested.length != current.length ||
          !current.containsAll(requested)) {
        throw const FailureException(
          ValidationFailure('The watchlist changed. Please try again.'),
        );
      }
      for (final (position, symbol) in orderedSymbols.indexed) {
        await (_db.update(_db.watchlistItems)..where(
              (i) =>
                  i.watchlistId.equals(watchlistId) & i.symbol.equals(symbol),
            ))
            .write(WatchlistItemsCompanion(position: Value(position)));
      }
    }),
  );

  Future<List<WatchlistItemRow>> _items(int watchlistId) async {
    final exists = await (_db.select(
      _db.watchlists,
    )..where((w) => w.id.equals(watchlistId))).getSingleOrNull();
    if (exists == null) throw _watchlistNotFound;
    return (_db.select(_db.watchlistItems)
          ..where((i) => i.watchlistId.equals(watchlistId))
          ..orderBy([(i) => OrderingTerm.asc(i.position)]))
        .get();
  }

  Future<String> _validateName(String name, {int? excludeId}) async {
    final cleaned = name.trim();
    if (cleaned.isEmpty) {
      throw const FailureException(
        ValidationFailure('Watchlist name cannot be empty.'),
      );
    }
    if (cleaned.length > maxNameLength) {
      throw const FailureException(
        ValidationFailure(
          'Watchlist name can be at most $maxNameLength characters.',
        ),
      );
    }
    final all = await _db.select(_db.watchlists).get();
    final taken = all.any(
      (w) => w.id != excludeId && w.name.toLowerCase() == cleaned.toLowerCase(),
    );
    if (taken) {
      throw FailureException(
        ValidationFailure('A watchlist named "$cleaned" already exists.'),
      );
    }
    return cleaned;
  }

  static const _watchlistNotFound = FailureException(
    NotFoundFailure('This watchlist no longer exists.'),
  );
}
