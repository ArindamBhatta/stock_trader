import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/money/money.dart';
import 'package:stock_trader/core/router/app_routes.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/live_price.dart';
import 'package:stock_trader/core/widgets/pill_chip.dart';
import 'package:stock_trader/core/widgets/state_views.dart';
import 'package:stock_trader/core/widgets/stock_avatar.dart';
import 'package:stock_trader/features/holdings/data/repositories/holdings_repository.dart';
import 'package:stock_trader/features/holdings/domain/holdings_math.dart';
import 'package:stock_trader/features/watchlist/data/repositories/watchlist_repository.dart';

import '../bloc/stock_details_cubit.dart';
import '../bloc/stock_details_state.dart';
import '../widgets/watchlist_membership_sheet.dart';

/// One stock: live price, intraday chart, day range, the user's position,
/// and Buy/Sell. Opened from the Watchlist and Market tabs.
class StockDetailsPage extends StatelessWidget {
  const StockDetailsPage({super.key, required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => StockDetailsCubit(
        symbol: symbol,
        market: context.read<MarketDataRepository>(),
        watchlists: context.read<WatchlistRepository>(),
        holdings: context.read<HoldingsRepository>(),
      ),
      child: const StockDetailsView(),
    );
  }
}

class StockDetailsView extends StatelessWidget {
  const StockDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.read<StockDetailsCubit>().state;
    final stock = state.stock;
    if (stock == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyStateView(
          icon: Icons.search_off,
          title: 'Stock not found',
          message: '"${state.symbol}" is not a listed stock.',
        ),
      );
    }

    final symbol = stock.symbol;
    return BlocListener<StockDetailsCubit, StockDetailsState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(state.message!.text),
            backgroundColor: state.message!.isError
                ? context.colors.error
                : null,
          ),
        ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Stock Details'),
          titleTextStyle: context.textTheme.titleLarge,
          actions: const [
            _BookmarkButton(),
            SizedBox(width: AppSpace.s),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.m,
                  AppSpace.s,
                  AppSpace.m,
                  AppSpace.xl,
                ),
                children: [
                  Row(
                    children: [
                      StockAvatar(symbol: symbol, size: 56),
                      const SizedBox(width: AppSpace.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              symbol,
                              style: context.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'NSE · ${stock.name}',
                              style: context.textTheme.bodyMedium?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.l),
                  _LivePriceHeader(symbol: symbol),
                  const SizedBox(height: AppSpace.m),
                  _Chart(symbol: symbol),
                  const SizedBox(height: AppSpace.l),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          key: const ValueKey('details-buy'),
                          style: FilledButton.styleFrom(
                            backgroundColor: context.marketColors.gainFill,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => context.push(
                            AppRoutes.trade(symbol, side: OrderSide.buy),
                          ),
                          child: const Text('Buy'),
                        ),
                      ),
                      const SizedBox(width: AppSpace.m),
                      Expanded(
                        child: FilledButton(
                          key: const ValueKey('details-sell'),
                          style: FilledButton.styleFrom(
                            backgroundColor: context.marketColors.lossFill,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => context.push(
                            AppRoutes.trade(symbol, side: OrderSide.sell),
                          ),
                          child: const Text('Sell'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.l),
                  _DayStats(symbol: symbol, sector: stock.sector),
                  const _PositionCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookmarkButton extends StatelessWidget {
  const _BookmarkButton();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StockDetailsCubit, StockDetailsState, bool>(
      selector: (state) => state.isInAnyWatchlist,
      builder: (context, saved) => IconButton(
        tooltip: saved ? 'In your watchlists' : 'Add to watchlist',
        icon: Icon(
          saved ? Icons.bookmark : Icons.bookmark_border,
          color: saved ? context.colors.primary : null,
        ),
        onPressed: () => WatchlistMembershipSheet.show(context),
      ),
    );
  }
}

class _LivePriceHeader extends StatelessWidget {
  const _LivePriceHeader({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return LiveQuoteBuilder(
      symbol: symbol,
      builder: (context, quote) {
        if (quote == null) return const PriceUnavailable();
        return Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.s,
          children: [
            // Shifted left by the flash padding so the digits line up with
            // the stock name above.
            Transform.translate(
              offset: const Offset(-AppSpace.s, 0),
              child: FlashingPrice(
                quote: quote,
                style: context.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 34,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            PriceChangeText(
              quote: quote,
              showArrow: true,
              style: context.textTheme.titleMedium,
            ),
          ],
        );
      },
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<StockDetailsCubit, StockDetailsState, ChartRange>(
      selector: (state) => state.range,
      builder: (context, range) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 200,
            child: LiveSparkline(
              symbol: symbol,
              points: range.points,
              strokeWidth: 2.2,
              showBaseline: true,
              showLastDot: true,
            ),
          ),
          const SizedBox(height: AppSpace.s),
          Text(
            'Live session · dashed line is the previous close',
            style: context.textTheme.bodySmall?.copyWith(
              color: context.colors.outline,
            ),
          ),
          const SizedBox(height: AppSpace.m),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final r in ChartRange.values)
                PillChip(
                  key: ValueKey('range-${r.name}'),
                  label: r.label.toUpperCase(),
                  dense: true,
                  selected: r == range,
                  onTap: () => context.read<StockDetailsCubit>().selectRange(r),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayStats extends StatelessWidget {
  const _DayStats({required this.symbol, required this.sector});

  final String symbol;
  final String sector;

  @override
  Widget build(BuildContext context) {
    return LiveQuoteBuilder(
      symbol: symbol,
      builder: (context, quote) {
        String money(int? paise) =>
            paise == null ? '—' : Money.formatInr(paise);
        return _StatsCard(
          rows: [
            [
              ('Day Low', money(quote?.lowPaise)),
              ('Day High', money(quote?.highPaise)),
            ],
            [('Prev. Close', money(quote?.prevClosePaise)), ('Sector', sector)],
          ],
        );
      },
    );
  }
}

/// The user's holding in this stock with live value and P&L. Hidden when
/// they hold none.
class _PositionCard extends StatelessWidget {
  const _PositionCard();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StockDetailsCubit, StockDetailsState>(
      buildWhen: (a, b) => a.holding != b.holding,
      builder: (context, state) {
        final holding = state.holding;
        if (holding == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: AppSpace.m),
          child: LiveQuoteBuilder(
            symbol: holding.symbol,
            builder: (context, quote) {
              final value = HoldingValuation.at(holding, quote);
              final pnlColor = context.marketColors.forValue(
                value.pnlPaise,
                context.colors.onSurface,
              );
              return _StatsCard(
                title: 'Your position',
                rows: [
                  [
                    ('Shares', '${holding.quantity}'),
                    ('Avg. price', Money.formatInr(holding.averagePricePaise)),
                  ],
                  [
                    ('Invested', Money.formatInr(value.investedPaise)),
                    ('Current value', Money.formatInr(value.currentPaise)),
                  ],
                ],
                footer: Row(
                  children: [
                    Expanded(
                      child: Text('P&L', style: context.textTheme.titleSmall),
                    ),
                    Text(
                      '${Money.formatInr(value.pnlPaise, showPlusSign: true)}'
                      ' (${Money.formatBps(value.pnlBps)})',
                      style: AppText.numeric(
                        context.textTheme.titleSmall?.copyWith(
                          color: pnlColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.rows, this.title, this.footer});

  final String? title;

  /// Each row has a left and a right (label, value) pair.
  final List<List<(String, String)>> rows;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final label = context.textTheme.bodySmall?.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    final value = AppText.numeric(
      context.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    );
    Widget cell((String, String) item, {required bool end}) => Expanded(
      child: Column(
        crossAxisAlignment: end
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(item.$1, style: label),
          const SizedBox(height: 2),
          Text(item.$2, style: value),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpace.m),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.l),
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(title!, style: context.textTheme.titleSmall),
            const SizedBox(height: AppSpace.m),
          ],
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpace.m),
            Row(
              children: [
                cell(rows[i][0], end: false),
                cell(rows[i][1], end: true),
              ],
            ),
          ],
          if (footer != null) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpace.m),
              child: Divider(),
            ),
            footer!,
          ],
        ],
      ),
    );
  }
}
