import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:stock_trader/features/holdings/presentation/pages/holdings_page.dart';
import 'package:stock_trader/features/market/presentation/pages/market_page.dart';
import 'package:stock_trader/features/orders/presentation/pages/orders_page.dart';
import 'package:stock_trader/features/stock_details/presentation/pages/stock_details_page.dart';
import 'package:stock_trader/features/trading/presentation/pages/trade_page.dart';
import 'package:stock_trader/features/watchlist/presentation/pages/watchlist_page.dart';

import '../models/order.dart';
import '../theme/app_theme.dart';
import '../widgets/state_views.dart';
import 'app_routes.dart';

/// Four tabs in a [StatefulShellRoute]. Each tab keeps its own navigation
/// stack and its page state (scroll position, selected watchlist, sort)
/// while you switch tabs. Stock details and the trade ticket are top-level
/// routes, so they cover the bottom bar.
GoRouter createAppRouter() => GoRouter(
  initialLocation: AppRoutes.watchlist,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.watchlist,
              builder: (_, _) => const WatchlistPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.market,
              builder: (_, _) => const MarketPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.holdings,
              builder: (_, _) => const HoldingsPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.orders,
              builder: (_, _) => const OrdersPage(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.stockPath,
      builder: (context, state) =>
          StockDetailsPage(symbol: state.pathParameters['symbol']!),
    ),
    GoRoute(
      path: AppRoutes.tradePath,
      builder: (context, state) {
        final symbol = state.uri.queryParameters['symbol'];
        if (symbol == null || symbol.isEmpty) {
          return const _NotFoundPage(message: 'No stock was selected.');
        }
        return TradePage(
          symbol: symbol,
          side: OrderSide.fromName(state.uri.queryParameters['side']),
        );
      },
    ),
  ],
  errorBuilder: (context, state) =>
      _NotFoundPage(message: 'Page not found: ${state.uri.path}'),
);

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          // Tapping the current tab again returns it to its first page.
          onDestinationSelected: (index) => shell.goBranch(
            index,
            initialLocation: index == shell.currentIndex,
          ),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.star_outline_rounded),
              selectedIcon: Icon(Icons.star_rounded),
              label: 'Watchlist',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_rounded),
              label: 'Market',
            ),
            NavigationDestination(
              icon: Icon(Icons.work_outline_rounded),
              selectedIcon: Icon(Icons.work_rounded),
              label: 'Holdings',
            ),
            NavigationDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description_rounded),
              label: 'Orders',
            ),
          ],
        ),
      ),
    );
  }
}

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: EmptyStateView(
        icon: Icons.search_off,
        title: 'Nothing here',
        message: message,
        action: FilledButton.tonal(
          onPressed: () => context.go(AppRoutes.watchlist),
          child: const Text('Back to watchlist'),
        ),
      ),
    );
  }
}
