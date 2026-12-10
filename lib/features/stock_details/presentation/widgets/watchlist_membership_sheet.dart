import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/theme/app_theme.dart';

import '../bloc/stock_details_cubit.dart';
import '../bloc/stock_details_state.dart';

/// Lists every watchlist with a checkbox showing whether it contains the
/// stock; tapping one adds or removes it.
class WatchlistMembershipSheet extends StatelessWidget {
  const WatchlistMembershipSheet({super.key});

  static Future<void> show(BuildContext context) {
    final cubit = context.read<StockDetailsCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const WatchlistMembershipSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: BlocBuilder<StockDetailsCubit, StockDetailsState>(
          buildWhen: (a, b) => a.watchlists != b.watchlists,
          builder: (context, state) {
            return Column(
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
                    'Save ${state.symbol} to',
                    style: context.textTheme.titleMedium,
                  ),
                ),
                if (state.watchlists.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpace.m),
                    child: Text(
                      'You have no watchlists yet. Create one on the '
                      'Watchlist tab.',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final w in state.watchlists)
                          CheckboxListTile(
                            key: ValueKey('membership-${w.id}'),
                            value: w.symbols.contains(state.symbol),
                            title: Text(w.name),
                            subtitle: Text(
                              '${w.symbols.length} '
                              '${w.symbols.length == 1 ? 'stock' : 'stocks'}',
                            ),
                            onChanged: (_) => context
                                .read<StockDetailsCubit>()
                                .toggleWatchlist(w),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpace.m),
              ],
            );
          },
        ),
      ),
    );
  }
}
