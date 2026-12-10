import 'package:flutter/material.dart';
import 'package:stock_trader/core/market_data/stock.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/live_price.dart';
import 'package:stock_trader/core/widgets/stock_avatar.dart';

/// Picks the stock to trade. Returns the chosen symbol, or null if closed.
class TradeStockPickerSheet extends StatelessWidget {
  const TradeStockPickerSheet({
    super.key,
    required this.stocks,
    required this.selected,
  });

  final List<Stock> stocks;
  final String selected;

  static Future<String?> show(
    BuildContext context, {
    required List<Stock> stocks,
    required String selected,
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => TradeStockPickerSheet(stocks: stocks, selected: selected),
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.m,
                0,
                AppSpace.m,
                AppSpace.s,
              ),
              child: Text(
                'Choose a stock',
                style: context.textTheme.titleMedium,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final s in stocks)
                    ListTile(
                      key: ValueKey('pick-${s.symbol}'),
                      leading: StockAvatar(symbol: s.symbol, size: 36),
                      title: Text(
                        s.symbol,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(s.name),
                      selected: s.symbol == selected,
                      trailing: LiveQuoteBuilder(
                        symbol: s.symbol,
                        builder: (context, quote) => quote == null
                            ? const SizedBox.shrink()
                            : PriceChangeText(
                                quote: quote,
                                format: ChangeFormat.percent,
                                showArrow: true,
                              ),
                      ),
                      onTap: () => Navigator.of(context).pop(s.symbol),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
