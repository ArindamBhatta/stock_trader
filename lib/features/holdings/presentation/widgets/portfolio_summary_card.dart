import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/market_data/quotes_cubit.dart';
import 'package:stock_trader/core/money/money.dart';
import 'package:stock_trader/core/theme/app_theme.dart';

import '../../data/models/holding.dart';
import '../../domain/holdings_math.dart';
import '../bloc/holdings_cubit.dart';
import '../bloc/holdings_state.dart';

/// Total invested, current value and P&L for all holdings. It rebuilds on
/// ticks (the totals change), but it is one small card and is the only
/// part of the screen that depends on every price.
class PortfolioSummaryCard extends StatelessWidget {
  const PortfolioSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    // Outer: rebuilds when holdings change (after a trade). Inner: rebuilds
    // when the totals change on a tick.
    return BlocSelector<HoldingsCubit, HoldingsState, Map<String, Holding>>(
      selector: (state) => state.holdings,
      builder: (context, holdings) =>
          BlocSelector<QuotesCubit, QuotesState, PortfolioSummary>(
            selector: (quotes) =>
                PortfolioSummary.of(holdings.values, quotes.quotes),
            builder: (context, summary) => _SummaryContent(summary: summary),
          ),
    );
  }
}

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({required this.summary});

  final PortfolioSummary summary;

  @override
  Widget build(BuildContext context) {
    final pnlColor = context.marketColors.forValue(
      summary.pnlPaise,
      context.colors.onSurface,
    );
    final divider = VerticalDivider(
      width: AppSpace.l,
      color: context.colors.outlineVariant,
    );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.m,
        vertical: AppSpace.m,
      ),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.l),
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Metric(
                label: 'Total Invested',
                value: Money.formatInr(summary.investedPaise),
              ),
            ),
            divider,
            Expanded(
              child: _Metric(
                label: 'Current Value',
                value: Money.formatInr(summary.currentPaise),
              ),
            ),
            divider,
            Expanded(
              child: _Metric(
                label: 'Total P&L',
                value: Money.formatInr(summary.pnlPaise, showPlusSign: true),
                detail: '(${Money.formatBps(summary.pnlBps)})',
                color: pnlColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    this.detail,
    this.color,
  });

  final String label;
  final String value;
  final String? detail;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final valueStyle = AppText.numeric(
      context.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: color,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.bodySmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        // Large portfolios shrink to fit instead of wrapping mid-number.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: valueStyle),
        ),
        if (detail != null)
          Text(
            detail!,
            style: AppText.numeric(
              context.textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}
