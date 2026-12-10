import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/money/money.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/live_price.dart';
import 'package:stock_trader/core/widgets/stock_avatar.dart';

import 'package:stock_trader/core/market_data/quote.dart';

import '../../data/models/holding.dart';
import '../../domain/holdings_math.dart';
import '../bloc/holdings_cubit.dart';
import '../bloc/holdings_state.dart';

/// One holding. It selects its own [Holding] (changes after a trade) and its
/// own quote (changes on ticks), so a tick for one stock rebuilds only that
/// stock's row.
class HoldingTile extends StatelessWidget {
  const HoldingTile({super.key, required this.symbol, required this.onTap});

  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<HoldingsCubit, HoldingsState, Holding?>(
      selector: (state) => state.holdings[symbol],
      builder: (context, holding) {
        if (holding == null) return const SizedBox.shrink();
        return Material(
          color: context.colors.surface,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.m,
                vertical: AppSpace.s + AppSpace.xs,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StockAvatar(symbol: symbol),
                  const SizedBox(width: AppSpace.s + AppSpace.xs),
                  Expanded(
                    child: LiveQuoteBuilder(
                      symbol: symbol,
                      builder: (context, quote) =>
                          _HoldingDetails(holding: holding, quote: quote),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HoldingDetails extends StatelessWidget {
  const _HoldingDetails({required this.holding, required this.quote});

  final Holding holding;
  final Quote? quote;

  @override
  Widget build(BuildContext context) {
    final value = HoldingValuation.at(holding, quote);
    final pnlColor = context.marketColors.forValue(
      value.pnlPaise,
      context.colors.onSurfaceVariant,
    );
    final subtle = AppText.numeric(
      context.textTheme.bodySmall?.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
    );
    final shares = holding.quantity == 1 ? 'share' : 'shares';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                holding.symbol,
                style: context.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (quote == null)
              const PriceUnavailable()
            else
              Transform.translate(
                // Lines the digits up with the P&L below (the flash has
                // side padding).
                offset: const Offset(AppSpace.s, 0),
                child: FlashingPrice(quote: quote!),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: Text(
                '${holding.quantity} $shares · Avg. '
                '${Money.formatInr(holding.averagePricePaise)}',
                style: subtle,
              ),
            ),
            Text(
              '${Money.formatInr(value.pnlPaise, showPlusSign: true)} '
              '(${Money.formatBps(value.pnlBps)})',
              style: AppText.numeric(
                context.textTheme.bodySmall?.copyWith(
                  color: pnlColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          'Invested ${Money.formatInr(value.investedPaise)} · '
          'Current ${Money.formatInr(value.currentPaise)}',
          style: AppText.numeric(
            context.textTheme.bodySmall?.copyWith(
              color: context.colors.outline,
            ),
          ),
        ),
      ],
    );
  }
}
