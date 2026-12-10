import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/market_data/stock.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/stock_avatar.dart';

import '../bloc/watchlist_cubit.dart';
import '../bloc/watchlist_state.dart';

/// Bottom sheet for adding stocks to the selected watchlist. Stocks already
/// in the list show a tick and cannot be added again (duplicates are also
/// refused by the repository).
class StockPickerSheet extends StatefulWidget {
  const StockPickerSheet({super.key, required this.stocks});

  final List<Stock> stocks;

  static Future<void> show(BuildContext context, List<Stock> stocks) {
    final cubit = context.read<WatchlistCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: StockPickerSheet(stocks: stocks),
      ),
    );
  }

  @override
  State<StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<StockPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toUpperCase();
    final matches = widget.stocks
        .where(
          (s) =>
              query.isEmpty ||
              s.symbol.contains(query) ||
              s.name.toUpperCase().contains(query),
        )
        .toList();

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: BlocBuilder<WatchlistCubit, WatchlistState>(
          buildWhen: (a, b) => a.selected != b.selected,
          builder: (context, state) {
            final watchlist = state.selected;
            if (watchlist == null) {
              return const Padding(
                padding: EdgeInsets.all(AppSpace.l),
                child: Text('This watchlist no longer exists.'),
              );
            }
            final added = watchlist.symbols.toSet();
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
                  child: Text(
                    'Add to ${watchlist.name}',
                    style: context.textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpace.m),
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search stocks',
                      isDense: true,
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                Flexible(
                  child: matches.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(AppSpace.l),
                          child: Text('No stocks match your search.'),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: matches.length,
                          itemBuilder: (context, i) {
                            final stock = matches[i];
                            final isAdded = added.contains(stock.symbol);
                            return ListTile(
                              key: ValueKey(stock.symbol),
                              leading: StockAvatar(
                                symbol: stock.symbol,
                                size: 36,
                              ),
                              title: Text(
                                stock.symbol,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                isAdded
                                    ? '${stock.name} · already in this list'
                                    : stock.name,
                              ),
                              trailing: isAdded
                                  ? Icon(
                                      Icons.check_circle,
                                      color: context.colors.primary,
                                      semanticLabel: 'Added',
                                    )
                                  : Icon(
                                      Icons.add_circle_outline,
                                      color: context.colors.primary,
                                    ),
                              // A stock already in the list cannot be
                              // added again; the subtitle says why.
                              onTap: isAdded
                                  ? null
                                  : () => context
                                        .read<WatchlistCubit>()
                                        .addStock(stock.symbol),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
