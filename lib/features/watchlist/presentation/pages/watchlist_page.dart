import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/market_data/stock.dart';
import 'package:stock_trader/core/router/app_routes.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/widgets/pill_chip.dart';
import 'package:stock_trader/core/widgets/state_views.dart';

import '../../data/models/watchlist.dart';
import '../../data/repositories/watchlist_repository.dart';
import '../bloc/watchlist_cubit.dart';
import '../bloc/watchlist_state.dart';
import '../widgets/stock_picker_sheet.dart';
import '../widgets/watchlist_name_dialog.dart';
import '../widgets/watchlist_stock_tile.dart';
import '../widgets/watchlist_switcher_sheet.dart';

class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => WatchlistCubit(context.read<WatchlistRepository>()),
      child: const WatchlistView(),
    );
  }
}

class WatchlistView extends StatelessWidget {
  const WatchlistView({super.key});

  @override
  Widget build(BuildContext context) {
    final stocks = context.read<MarketDataRepository>().stocks;

    return BlocListener<WatchlistCubit, WatchlistState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) {
        final message = state.message!;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(message.text),
              backgroundColor: message.isError ? context.colors.error : null,
            ),
          );
      },
      child: BlocBuilder<WatchlistCubit, WatchlistState>(
        // Rebuilds on list structure changes only; prices update inside the
        // rows.
        buildWhen: (a, b) =>
            a.status != b.status ||
            a.watchlists != b.watchlists ||
            a.selectedId != b.selectedId ||
            a.failureMessage != b.failureMessage,
        builder: (context, state) {
          final selected = state.selected;
          return Scaffold(
            appBar: AppBar(
              title: _TitleButton(enabled: state.watchlists.isNotEmpty),
              actions: [
                if (selected != null)
                  IconButton(
                    tooltip: 'Add stocks',
                    icon: const Icon(Icons.add),
                    onPressed: () => StockPickerSheet.show(context, stocks),
                  ),
                _WatchlistMenu(watchlist: selected),
                const SizedBox(width: AppSpace.xs),
              ],
              bottom:
                  state.status == WatchlistStatus.loaded &&
                      state.watchlists.isNotEmpty
                  ? PreferredSize(
                      preferredSize: const Size.fromHeight(56),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.s),
                        child: _WatchlistTabs(state: state),
                      ),
                    )
                  : null,
            ),
            body: switch (state.status) {
              WatchlistStatus.loading => const LoadingView(),
              WatchlistStatus.failure => ErrorStateView(
                message: state.failureMessage ?? 'Could not load watchlists.',
                onRetry: context.read<WatchlistCubit>().retry,
              ),
              WatchlistStatus.loaded =>
                selected == null
                    ? EmptyStateView(
                        icon: Icons.playlist_add,
                        title: 'No watchlists yet',
                        message: 'Create a watchlist to track stock prices.',
                        action: FilledButton.icon(
                          onPressed: () => createWatchlist(context),
                          icon: const Icon(Icons.add),
                          label: const Text('Create watchlist'),
                        ),
                      )
                    : _WatchlistBody(watchlist: selected, stocks: stocks),
            },
          );
        },
      ),
    );
  }
}

/// Asks for a name and creates a watchlist.
Future<void> createWatchlist(BuildContext context) async {
  final cubit = context.read<WatchlistCubit>();
  final name = await WatchlistNameDialog.show(
    context,
    title: 'New watchlist',
    confirmLabel: 'Create',
  );
  if (name != null) await cubit.createWatchlist(name);
}

/// "Watchlist ▾": opens the list switcher.
class _TitleButton extends StatelessWidget {
  const _TitleButton({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.s),
      onTap: enabled
          ? () => WatchlistSwitcherSheet.show(
              context,
              onCreate: () => createWatchlist(context),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Watchlist'),
            if (enabled) ...[
              const SizedBox(width: AppSpace.xs),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: context.colors.onSurface,
                semanticLabel: 'Switch watchlist',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({required this.state});

  final WatchlistState state;

  @override
  Widget build(BuildContext context) {
    return PillChipBar(
      children: [
        for (final w in state.watchlists)
          PillChip(
            key: ValueKey('watchlist-${w.id}'),
            label: w.name,
            selected: w.id == state.selectedId,
            onTap: () => context.read<WatchlistCubit>().selectWatchlist(w.id),
          ),
        Tooltip(
          message: 'Create watchlist',
          child: PillChip(
            label: 'New',
            icon: Icons.add,
            selected: false,
            onTap: () => createWatchlist(context),
          ),
        ),
      ],
    );
  }
}

enum _MenuAction { create, rename, delete }

class _WatchlistMenu extends StatelessWidget {
  const _WatchlistMenu({required this.watchlist});

  /// The selected watchlist; null when there are none.
  final Watchlist? watchlist;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_MenuAction>(
      tooltip: 'Watchlist options',
      icon: const Icon(Icons.more_vert),
      onSelected: (action) => switch (action) {
        _MenuAction.create => createWatchlist(context),
        _MenuAction.rename => _rename(context, watchlist!),
        _MenuAction.delete => _delete(context, watchlist!),
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: _MenuAction.create,
          child: ListTile(
            leading: Icon(Icons.playlist_add),
            title: Text('New watchlist'),
          ),
        ),
        if (watchlist != null) ...const [
          PopupMenuItem(
            value: _MenuAction.rename,
            child: ListTile(
              leading: Icon(Icons.edit_outlined),
              title: Text('Rename watchlist'),
            ),
          ),
          PopupMenuItem(
            value: _MenuAction.delete,
            child: ListTile(
              leading: Icon(Icons.delete_outline),
              title: Text('Delete watchlist'),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _rename(BuildContext context, Watchlist watchlist) async {
    final cubit = context.read<WatchlistCubit>();
    final name = await WatchlistNameDialog.show(
      context,
      title: 'Rename watchlist',
      confirmLabel: 'Save',
      initialName: watchlist.name,
    );
    if (name != null && name != watchlist.name) {
      await cubit.renameWatchlist(watchlist.id, name);
    }
  }

  Future<void> _delete(BuildContext context, Watchlist watchlist) async {
    final cubit = context.read<WatchlistCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete watchlist?'),
        content: Text(
          '"${watchlist.name}" and its ${watchlist.symbols.length} stocks '
          'will be removed. Your holdings are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.deleteWatchlist(watchlist.id);
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody({required this.watchlist, required this.stocks});

  final Watchlist watchlist;
  final List<Stock> stocks;

  @override
  Widget build(BuildContext context) {
    if (watchlist.symbols.isEmpty) {
      return EmptyStateView(
        icon: Icons.add_chart,
        title: '${watchlist.name} is empty',
        message: 'Add stocks to see their live prices here.',
        action: FilledButton.icon(
          onPressed: () => StockPickerSheet.show(context, stocks),
          icon: const Icon(Icons.add),
          label: const Text('Add stocks'),
        ),
      );
    }

    final cubit = context.read<WatchlistCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.m,
            AppSpace.xs,
            AppSpace.m,
            AppSpace.s,
          ),
          child: Text(
            'Long-press to reorder · swipe left to remove',
            style: context.textTheme.bodySmall?.copyWith(
              color: context.colors.outline,
            ),
          ),
        ),
        const Divider(),
        Expanded(
          child: ReorderableListView.builder(
            // A new key per watchlist resets scroll position when switching.
            key: PageStorageKey('watchlist-${watchlist.id}'),
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.only(bottom: AppSpace.xl),
            itemCount: watchlist.symbols.length,
            onReorderItem: (oldIndex, newIndex) =>
                cubit.moveStock(watchlist.symbols[oldIndex], newIndex),
            proxyDecorator: (child, _, animation) => Material(
              elevation: 6,
              shadowColor: Colors.black26,
              borderRadius: BorderRadius.circular(AppRadius.m),
              clipBehavior: Clip.antiAlias,
              child: child,
            ),
            itemBuilder: (context, index) {
              final symbol = watchlist.symbols[index];
              return Column(
                // The symbol is the row's identity, never the index.
                key: ValueKey(symbol),
                mainAxisSize: MainAxisSize.min,
                children: [
                  WatchlistStockTile(
                    symbol: symbol,
                    index: index,
                    onTap: () => context.push(AppRoutes.trade(symbol)),
                    onRemove: () => cubit.removeStock(symbol),
                  ),
                  const Divider(indent: 68),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
