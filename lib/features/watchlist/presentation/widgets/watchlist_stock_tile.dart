import 'package:flutter/material.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/live_price.dart';
import 'package:stock_trader/core/widgets/stock_avatar.dart';

/// One stock in a watchlist: avatar, symbol and % change, a sparkline, and
/// the live price with its ₹ change.
///
/// The avatar and symbol are built once. The change, sparkline and price
/// each select this symbol from the central quotes, so a tick for another
/// stock rebuilds nothing here. Long-press anywhere on the row to drag it;
/// swipe left to remove it.
class WatchlistStockTile extends StatelessWidget {
  const WatchlistStockTile({
    super.key,
    required this.symbol,
    required this.index,
    required this.onTap,
    required this.onRemove,
  });

  final String symbol;

  /// Current position, needed only by the drag listener.
  final int index;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('dismiss-$symbol'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        color: context.marketColors.lossFill,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.l),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline, color: Colors.white),
            SizedBox(width: AppSpace.xs),
            Text(
              'Remove',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      child: ReorderableDelayedDragStartListener(
        index: index,
        child: Material(
          color: context.colors.surface,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.m,
                vertical: AppSpace.s + AppSpace.xs,
              ),
              child: Row(
                children: [
                  StockAvatar(symbol: symbol),
                  const SizedBox(width: AppSpace.s + AppSpace.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        LiveQuoteBuilder(
                          symbol: symbol,
                          builder: (context, quote) => quote == null
                              ? const PriceUnavailable()
                              : PriceChangeText(
                                  quote: quote,
                                  format: ChangeFormat.percent,
                                ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 72,
                    height: 32,
                    child: LiveSparkline(symbol: symbol),
                  ),
                  const SizedBox(width: AppSpace.s),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 104),
                    child: LiveQuoteBuilder(
                      symbol: symbol,
                      builder: (context, quote) => quote == null
                          ? const SizedBox.shrink()
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                FlashingPrice(quote: quote),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    right: AppSpace.s,
                                  ),
                                  child: PriceChangeText(
                                    quote: quote,
                                    format: ChangeFormat.amount,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
