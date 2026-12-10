import 'package:equatable/equatable.dart';
import 'package:stock_trader/core/market_data/quote.dart';
import 'package:stock_trader/core/money/money.dart';

import '../data/models/holding.dart';

/// Value and P&L of one holding at a given LTP. All amounts are paise.
///
///     Invested = Quantity × Average cost   (stored exactly as investedPaise)
///     Current  = Quantity × LTP
///     P&L      = Current − Invested
///     P&L %    = P&L / Invested × 100      (kept as basis points)
class HoldingValuation extends Equatable {
  const HoldingValuation({
    required this.investedPaise,
    required this.currentPaise,
  });

  factory HoldingValuation.of(Holding holding, int ltpPaise) =>
      HoldingValuation(
        investedPaise: holding.investedPaise,
        currentPaise: holding.quantity * ltpPaise,
      );

  /// Valuation at the quote's LTP. With no quote, the holding is valued at
  /// cost (P&L 0) rather than hidden.
  factory HoldingValuation.at(Holding holding, Quote? quote) => quote == null
      ? HoldingValuation(
          investedPaise: holding.investedPaise,
          currentPaise: holding.investedPaise,
        )
      : HoldingValuation.of(holding, quote.ltpPaise);

  final int investedPaise;
  final int currentPaise;

  int get pnlPaise => currentPaise - investedPaise;
  int get pnlBps => Money.ratioBps(pnlPaise, investedPaise);

  @override
  List<Object?> get props => [investedPaise, currentPaise];
}

/// Portfolio totals. The total P&L % is total P&L / total invested, not an
/// average of the per-holding percentages.
class PortfolioSummary extends Equatable {
  const PortfolioSummary({
    required this.investedPaise,
    required this.currentPaise,
  });

  static const empty = PortfolioSummary(investedPaise: 0, currentPaise: 0);

  final int investedPaise;
  final int currentPaise;

  int get pnlPaise => currentPaise - investedPaise;
  int get pnlBps => Money.ratioBps(pnlPaise, investedPaise);

  /// Holdings with no quote are valued at cost, so they add nothing to P&L
  /// and do not hide the other holdings.
  static PortfolioSummary of(
    Iterable<Holding> holdings,
    Map<String, Quote> quotes,
  ) {
    var invested = 0;
    var current = 0;
    for (final h in holdings) {
      final value = HoldingValuation.at(h, quotes[h.symbol]);
      invested += value.investedPaise;
      current += value.currentPaise;
    }
    return PortfolioSummary(investedPaise: invested, currentPaise: current);
  }

  @override
  List<Object?> get props => [investedPaise, currentPaise];
}

enum HoldingsSort {
  pnl('P&L'),
  symbol('Symbol'),
  currentValue('Current value');

  const HoldingsSort(this.label);
  final String label;
}

abstract final class HoldingsSorter {
  /// Symbols in display order:
  /// * [HoldingsSort.pnl]: highest P&L (₹) first
  /// * [HoldingsSort.symbol]: A → Z
  /// * [HoldingsSort.currentValue]: largest current value first
  ///
  /// Ties are broken by symbol, so the order is stable and does not flicker
  /// between equal values.
  static List<String> sort(
    Iterable<Holding> holdings,
    Map<String, Quote> quotes,
    HoldingsSort by,
  ) {
    final entries = [
      for (final h in holdings) (h, HoldingValuation.at(h, quotes[h.symbol])),
    ];
    entries.sort((a, b) {
      final primary = switch (by) {
        HoldingsSort.pnl => b.$2.pnlPaise.compareTo(a.$2.pnlPaise),
        HoldingsSort.symbol => 0,
        HoldingsSort.currentValue => b.$2.currentPaise.compareTo(
          a.$2.currentPaise,
        ),
      };
      return primary != 0 ? primary : a.$1.symbol.compareTo(b.$1.symbol);
    });
    return [for (final e in entries) e.$1.symbol];
  }
}
