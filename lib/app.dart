import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stock_trader/core/db/app_database.dart';
import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/market_data/market_data_service.dart';
import 'package:stock_trader/core/market_data/quotes_cubit.dart';
import 'package:stock_trader/core/market_data/stock.dart';
import 'package:stock_trader/core/router/app_router.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/wallet/wallet_repository.dart';
import 'package:stock_trader/features/holdings/data/repositories/holdings_repository.dart';
import 'package:stock_trader/features/orders/data/repositories/orders_repository.dart';
import 'package:stock_trader/features/trading/data/repositories/trading_repository.dart';
import 'package:stock_trader/features/trading/domain/place_order_usecase.dart';
import 'package:stock_trader/features/watchlist/data/repositories/watchlist_repository.dart';

/// Every long-lived object in the app, created once at startup (in
/// `main.dart`) and disposed once. There are no global singletons; tests
/// build their own [AppDependencies] with an in-memory database.
class AppDependencies {
  AppDependencies._({
    required this.database,
    required this.marketDataService,
    required this.marketData,
    required this.wallet,
    required this.watchlists,
    required this.trading,
    required this.holdings,
    required this.orders,
    required this.placeOrder,
  });

  /// Opens [database] (failing here if it is broken) and wires up the
  /// repositories. The price feed is started unless [startFeed] is false.
  static Future<AppDependencies> create({
    required AppDatabase database,
    MarketDataService? marketDataService,
    bool startFeed = true,
    DateTime Function()? clock,
  }) async {
    await database.ensureOpen();

    final service =
        marketDataService ??
        MarketDataService(
          referencePricesPaise: {
            for (final s in kStocks) s.symbol: s.initialPricePaise,
          },
        );
    final marketData = MarketDataRepository(
      service,
      stocks: kStocks,
      clock: clock,
    );
    final trading = TradingRepository(database);
    final deps = AppDependencies._(
      database: database,
      marketDataService: service,
      marketData: marketData,
      wallet: WalletRepository(database),
      watchlists: WatchlistRepository(database, {
        for (final s in kStocks) s.symbol,
      }),
      trading: trading,
      holdings: HoldingsRepository(database),
      orders: OrdersRepository(database),
      placeOrder: PlaceOrderUseCase(marketData, trading),
    );
    if (startFeed) service.start();
    return deps;
  }

  final AppDatabase database;
  final MarketDataService marketDataService;
  final MarketDataRepository marketData;
  final WalletRepository wallet;
  final WatchlistRepository watchlists;
  final TradingRepository trading;
  final HoldingsRepository holdings;
  final OrdersRepository orders;
  final PlaceOrderUseCase placeOrder;

  Future<void> dispose() async {
    await marketData.dispose();
    await marketDataService.dispose();
    await database.close();
  }
}

class StockTraderApp extends StatefulWidget {
  const StockTraderApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<StockTraderApp> createState() => _StockTraderAppState();
}

class _StockTraderAppState extends State<StockTraderApp> {
  // Created once, so hot reloads and rebuilds keep the navigation state.
  late final GoRouter _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.dependencies;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: deps.marketData),
        RepositoryProvider.value(value: deps.wallet),
        RepositoryProvider.value(value: deps.watchlists),
        RepositoryProvider.value(value: deps.trading),
        RepositoryProvider.value(value: deps.holdings),
        RepositoryProvider.value(value: deps.orders),
        RepositoryProvider.value(value: deps.placeOrder),
      ],
      child: BlocProvider(
        // The central price state for the whole app.
        create: (_) => QuotesCubit(deps.marketData),
        child: MaterialApp.router(
          title: 'Stock Trader',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          routerConfig: _router,
        ),
      ),
    );
  }
}
