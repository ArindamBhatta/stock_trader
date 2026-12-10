import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/router/app_routes.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/state_views.dart';

import '../../data/repositories/holdings_repository.dart';
import '../../domain/holdings_math.dart';
import '../bloc/holdings_cubit.dart';
import '../bloc/holdings_state.dart';
import '../widgets/holding_tile.dart';
import '../widgets/portfolio_summary_card.dart';

class HoldingsPage extends StatelessWidget {
  const HoldingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => HoldingsCubit(
        context.read<HoldingsRepository>(),
        context.read<MarketDataRepository>(),
      ),
      child: const HoldingsView(),
    );
  }
}

class HoldingsView extends StatelessWidget {
  const HoldingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        actions: [
          BlocSelector<HoldingsCubit, HoldingsState, HoldingsSort>(
            selector: (state) => state.sort,
            builder: (context, sort) => _SortMenu(current: sort),
          ),
          const SizedBox(width: AppSpace.xs),
        ],
      ),
      body: BlocBuilder<HoldingsCubit, HoldingsState>(
        // Rebuild the list only when the order, sort or status changes.
        // Row contents update through their own selectors.
        buildWhen: (a, b) =>
            a.status != b.status ||
            a.order != b.order ||
            a.sort != b.sort ||
            a.failureMessage != b.failureMessage,
        builder: (context, state) {
          switch (state.status) {
            case HoldingsStatus.loading:
              return const LoadingView();
            case HoldingsStatus.failure:
              return ErrorStateView(
                message: state.failureMessage ?? 'Could not load holdings.',
                onRetry: context.read<HoldingsCubit>().retry,
              );
            case HoldingsStatus.loaded:
              if (state.order.isEmpty) {
                return EmptyStateView(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'No holdings yet',
                  message:
                      'Stocks you buy appear here with live value and P&L.',
                  action: FilledButton.tonal(
                    onPressed: () => context.go(AppRoutes.market),
                    child: const Text('Explore market'),
                  ),
                );
              }
              return _HoldingsList(state: state);
          }
        },
      ),
    );
  }
}

class _HoldingsList extends StatelessWidget {
  const _HoldingsList({required this.state});

  final HoldingsState state;

  @override
  Widget build(BuildContext context) {
    final order = state.order;
    return CustomScrollView(
      slivers: [
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpace.m,
            AppSpace.xs,
            AppSpace.m,
            AppSpace.m,
          ),
          sliver: SliverToBoxAdapter(child: PortfolioSummaryCard()),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.m,
            0,
            AppSpace.m,
            AppSpace.xs,
          ),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Text(
                  '${order.length} ${order.length == 1 ? 'holding' : 'holdings'}',
                  style: context.textTheme.labelLarge?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Text(
                  'Sorted by ${state.sort.label}',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colors.outline,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: Divider()),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final symbol = order[index];
              return Column(
                key: ValueKey(symbol),
                mainAxisSize: MainAxisSize.min,
                children: [
                  HoldingTile(
                    symbol: symbol,
                    onTap: () => context.push(
                      AppRoutes.trade(symbol, side: OrderSide.sell),
                    ),
                  ),
                  const Divider(indent: 68),
                ],
              );
            },
            childCount: order.length,
            // Lets Flutter move existing rows (with their state) when the
            // sort order changes, instead of rebuilding them.
            findChildIndexCallback: (key) {
              final index = order.indexOf((key as ValueKey<String>).value);
              return index < 0 ? null : index;
            },
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.xl)),
      ],
    );
  }
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.current});

  final HoldingsSort current;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<HoldingsSort>(
      tooltip: 'Sort holdings',
      initialValue: current,
      onSelected: context.read<HoldingsCubit>().changeSort,
      itemBuilder: (_) => [
        for (final sort in HoldingsSort.values)
          CheckedPopupMenuItem(
            value: sort,
            checked: sort == current,
            child: Text(switch (sort) {
              HoldingsSort.pnl => 'P&L (high to low)',
              HoldingsSort.symbol => 'Symbol (A to Z)',
              HoldingsSort.currentValue => 'Current value (high to low)',
            }),
          ),
      ],
      icon: const Icon(Icons.filter_alt_outlined),
    );
  }
}
