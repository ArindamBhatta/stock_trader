import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/router/app_routes.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/pill_chip.dart';
import 'package:stock_trader/core/widgets/state_views.dart';

import '../bloc/market_cubit.dart';
import '../widgets/feed_controls_card.dart';
import '../widgets/market_stock_tile.dart';

class MarketPage extends StatelessWidget {
  const MarketPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => MarketCubit(context.read<MarketDataRepository>()),
      child: const MarketView(),
    );
  }
}

class MarketView extends StatefulWidget {
  const MarketView({super.key});

  @override
  State<MarketView> createState() => _MarketViewState();
}

class _MarketViewState extends State<MarketView> {
  // Whether the search field replaces the title: view-only state.
  bool _searching = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _closeSearch() {
    _searchController.clear();
    context.read<MarketCubit>().search('');
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MarketCubit>();
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                key: const ValueKey('market-search'),
                controller: _searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                style: context.textTheme.titleMedium,
                decoration: const InputDecoration(
                  hintText: 'Search symbol or company',
                  isDense: true,
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: cubit.search,
              )
            : const Text('Market'),
        actions: [
          if (_searching)
            IconButton(
              tooltip: 'Close search',
              icon: const Icon(Icons.close),
              onPressed: _closeSearch,
            )
          else
            IconButton(
              tooltip: 'Search',
              icon: const Icon(Icons.search),
              onPressed: () => setState(() => _searching = true),
            ),
          IconButton(
            tooltip: 'Feed settings',
            icon: const Icon(Icons.tune),
            onPressed: () => FeedControlsSheet.show(context),
          ),
          const SizedBox(width: AppSpace.xs),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.m,
              AppSpace.xs,
              AppSpace.m,
              AppSpace.s,
            ),
            child: FeedStatusStrip(),
          ),
          const _SectorChips(),
          const SizedBox(height: AppSpace.s),
          const _TableHeader(),
          const Divider(),
          Expanded(
            // Rebuilds only when the filter changes (a record compares by
            // value), not on the cubit's update-rate emits. Prices update
            // inside the rows.
            child: BlocSelector<MarketCubit, MarketState, (String?, String)>(
              selector: (state) => (state.sector, state.query),
              builder: (context, _) {
                final stocks = cubit.state.visibleStocks;
                if (stocks.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.search_off,
                    title: 'No matching stocks',
                    message: 'Try another name or sector.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: AppSpace.xl),
                  itemCount: stocks.length,
                  separatorBuilder: (_, _) =>
                      const Divider(indent: AppSpace.m, endIndent: AppSpace.m),
                  itemBuilder: (context, index) {
                    final stock = stocks[index];
                    return MarketStockTile(
                      key: ValueKey(stock.symbol),
                      stock: stock,
                      onTap: () => context.push(AppRoutes.stock(stock.symbol)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SectorChips extends StatelessWidget {
  const _SectorChips();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MarketCubit>();
    final sectors = cubit.state.sectors;
    return BlocSelector<MarketCubit, MarketState, String?>(
      selector: (state) => state.sector,
      builder: (context, selected) => PillChipBar(
        children: [
          PillChip(
            key: const ValueKey('sector-all'),
            label: 'All',
            selected: selected == null,
            onTap: () => cubit.selectSector(null),
          ),
          for (final sector in sectors)
            PillChip(
              key: ValueKey('sector-$sector'),
              label: sector,
              selected: selected == sector,
              onTap: () => cubit.selectSector(sector),
            ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    final style = context.textTheme.labelLarge?.copyWith(
      color: context.colors.onSurfaceVariant,
      fontWeight: FontWeight.w500,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.m,
        AppSpace.s,
        AppSpace.m,
        AppSpace.s,
      ),
      child: Row(
        children: [
          Expanded(
            flex: MarketStockTile.symbolFlex,
            child: Text('Symbol', style: style),
          ),
          Expanded(
            flex: MarketStockTile.priceFlex,
            child: Padding(
              padding: const EdgeInsets.only(right: AppSpace.s),
              child: Text('LTP', style: style, textAlign: TextAlign.end),
            ),
          ),
          Expanded(
            flex: MarketStockTile.changeFlex,
            child: Text('Change %', style: style, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}
