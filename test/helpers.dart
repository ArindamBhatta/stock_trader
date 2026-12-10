import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:stock_trader/core/db/app_database.dart';
import 'package:stock_trader/core/market_data/market_data_service.dart';
import 'package:stock_trader/core/market_data/stock.dart';

/// A fresh in-memory database, created and seeded like a first install.
AppDatabase testDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

/// A market service with a fixed seed, not started.
MarketDataService testMarketService({
  Duration interval = const Duration(milliseconds: 200),
  int seed = 42,
}) => MarketDataService(
  referencePricesPaise: {
    for (final s in kStocks) s.symbol: s.initialPricePaise,
  },
  initialTickInterval: interval,
  random: math.Random(seed),
);

/// Gives the repository's stream listeners a chance to run.
Future<void> flushMicrotasks() => Future<void>.delayed(Duration.zero);

/// Emits one tick batch (as the timer would) and lets listeners run.
Future<void> tickOnce(MarketDataService service) async {
  service.emitTick();
  await flushMicrotasks();
}
