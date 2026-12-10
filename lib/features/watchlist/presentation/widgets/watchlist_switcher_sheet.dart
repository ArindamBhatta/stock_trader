import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/theme/app_theme.dart';

import '../bloc/watchlist_cubit.dart';
import '../bloc/watchlist_state.dart';

/// Opened from the "Watchlist ▾" title: pick a watchlist or create one.
class WatchlistSwitcherSheet extends StatelessWidget {
  const WatchlistSwitcherSheet({super.key, required this.onCreate});

  /// Called after the sheet closes when the user taps "New watchlist". It is
  /// bound to the page's context, which outlives the sheet.
  final VoidCallback onCreate;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onCreate,
  }) {
    final cubit = context.read<WatchlistCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: WatchlistSwitcherSheet(onCreate: onCreate),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: BlocBuilder<WatchlistCubit, WatchlistState>(
          buildWhen: (a, b) =>
              a.watchlists != b.watchlists || a.selectedId != b.selectedId,
          builder: (context, state) => Column(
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
                  'Your watchlists',
                  style: context.textTheme.titleMedium,
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final w in state.watchlists)
                      ListTile(
                        key: ValueKey('switch-${w.id}'),
                        title: Text(w.name),
                        subtitle: Text(
                          '${w.symbols.length} '
                          '${w.symbols.length == 1 ? 'stock' : 'stocks'}',
                        ),
                        selected: w.id == state.selectedId,
                        trailing: w.id == state.selectedId
                            ? Icon(
                                Icons.check_circle,
                                color: context.colors.primary,
                              )
                            : null,
                        onTap: () {
                          context.read<WatchlistCubit>().selectWatchlist(w.id);
                          Navigator.of(context).pop();
                        },
                      ),
                  ],
                ),
              ),
              const Divider(),
              ListTile(
                leading: Icon(Icons.add, color: context.colors.primary),
                title: Text(
                  'New watchlist',
                  style: TextStyle(
                    color: context.colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  onCreate();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
