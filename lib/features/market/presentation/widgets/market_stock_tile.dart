import 'package:flutter/material.dart';
import 'package:stock_trader/core/market_data/stock.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/live_price.dart';

/// One row of the Market table: symbol and company, LTP, and % change with
/// an arrow. Only the two price cells rebuild on ticks.
class MarketStockTile extends StatelessWidget {
  const MarketStockTile({super.key, required this.stock, required this.onTap});

  final Stock stock;
  final VoidCallback onTap;

  /// Column widths, shared with the table header.
  static const symbolFlex = 5;
  static const priceFlex = 4;
  static const changeFlex = 3;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.m,
          vertical: AppSpace.s + AppSpace.xs,
        ),
        child: Row(
          children: [
            Expanded(
              flex: symbolFlex,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stock.symbol,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stock.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: priceFlex,
              child: Align(
                alignment: Alignment.centerRight,
                child: LiveQuoteBuilder(
                  symbol: stock.symbol,
                  builder: (context, quote) => quote == null
                      ? const PriceUnavailable()
                      : FlashingPrice(quote: quote),
                ),
              ),
            ),
            Expanded(
              flex: changeFlex,
              child: Align(
                alignment: Alignment.centerRight,
                child: LiveQuoteBuilder(
                  symbol: stock.symbol,
                  builder: (context, quote) => quote == null
                      ? const SizedBox.shrink()
                      : PriceChangeText(
                          quote: quote,
                          format: ChangeFormat.percent,
                          showArrow: true,
                          style: context.textTheme.bodyMedium,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
