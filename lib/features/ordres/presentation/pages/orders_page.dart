import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/money/money.dart';
import 'package:stock_trader/core/router/app_routes.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/wallet/wallet_repository.dart';
import 'package:stock_trader/core/widgets/pill_chip.dart';
import 'package:stock_trader/core/widgets/state_views.dart';

import '../../data/repositories/orders_repository.dart';
import '../bloc/orders_cubit.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => OrdersCubit(
        context.read<OrdersRepository>(),
        context.read<WalletRepository>(),
      ),
      child: const OrdersView(),
    );
  }
}

class OrdersView extends StatelessWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: BlocBuilder<OrdersCubit, OrdersState>(
        builder: (context, state) {
          switch (state.status) {
            case OrdersStatus.loading:
              return const LoadingView();
            case OrdersStatus.failure:
              return ErrorStateView(
                message: state.failureMessage ?? 'Could not load orders.',
                onRetry: context.read<OrdersCubit>().retry,
              );
            case OrdersStatus.loaded:
              final visible = state.visibleOrders;
              return CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.m,
                      AppSpace.xs,
                      AppSpace.m,
                      AppSpace.m,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _FundsStrip(balancePaise: state.balancePaise),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _FilterChips(current: state.filter),
                  ),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: AppSpace.s),
                      child: Divider(),
                    ),
                  ),
                  if (state.orders.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyStateView(
                        icon: Icons.receipt_long_outlined,
                        title: 'No orders yet',
                        message: 'Orders you place will be listed here.',
                        action: FilledButton.tonal(
                          onPressed: () => context.go(AppRoutes.market),
                          child: const Text('Explore market'),
                        ),
                      ),
                    )
                  else if (visible.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyStateView(
                        icon: Icons.filter_alt_off_outlined,
                        title: 'No ${state.filter!.label.toLowerCase()} orders',
                        message: 'Try another filter.',
                      ),
                    )
                  else
                    SliverList.separated(
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const Divider(indent: 84),
                      itemBuilder: (context, i) {
                        final order = visible[i];
                        return _OrderTile(
                          key: ValueKey(order.id),
                          order: order,
                        );
                      },
                    ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpace.xl),
                  ),
                ],
              );
          }
        },
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.current});

  final OrderSide? current;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrdersCubit>();
    return PillChipBar(
      children: [
        PillChip(
          key: const ValueKey('filter-all'),
          label: 'All',
          selected: current == null,
          onTap: () => cubit.setFilter(null),
        ),
        for (final side in OrderSide.values)
          PillChip(
            key: ValueKey('filter-${side.name}'),
            label: side.label,
            selected: current == side,
            onTap: () => cubit.setFilter(side),
          ),
      ],
    );
  }
}

class _FundsStrip extends StatelessWidget {
  const _FundsStrip({required this.balancePaise});

  final int? balancePaise;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.m,
        vertical: AppSpace.s + AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: context.colors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            color: context.colors.primary,
          ),
          const SizedBox(width: AppSpace.s + AppSpace.xs),
          Expanded(
            child: Text(
              'Available funds',
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            balancePaise == null ? '—' : Money.formatInr(balancePaise!),
            style: AppText.numeric(
              context.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({super.key, required this.order});

  final Order order;

  static final _clock = DateFormat('h:mm a');
  static final _date = DateFormat('d MMM');

  /// "Today, 3:45 PM", "Yesterday, 1:20 PM" or "8 Dec, 9:15 AM".
  static String _when(DateTime at, DateTime now) {
    final day = DateTime(at.year, at.month, at.day);
    final today = DateTime(now.year, now.month, now.day);
    final days = today.difference(day).inDays;
    final prefix = switch (days) {
      0 => 'Today',
      1 => 'Yesterday',
      _ => _date.format(at),
    };
    return '$prefix, ${_clock.format(at)}';
  }

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy
        ? context.marketColors.gain
        : context.marketColors.loss;
    final subtle = AppText.numeric(
      context.textTheme.bodySmall?.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
    );
    final shares = order.quantity == 1 ? 'share' : 'shares';
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.m,
        vertical: AppSpace.s + AppSpace.xs,
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: sideColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.s - 2),
              border: Border.all(color: sideColor.withValues(alpha: 0.35)),
            ),
            child: Text(
              order.side.label.toUpperCase(),
              style: context.textTheme.labelSmall?.copyWith(
                color: sideColor,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.symbol,
                  style: context.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${order.quantity} $shares · '
                  '${Money.formatInr(order.pricePaise)}',
                  style: subtle,
                ),
                Text(
                  'Value ${Money.formatInr(order.valuePaise)} · #${order.id}',
                  style: AppText.numeric(
                    context.textTheme.bodySmall?.copyWith(
                      color: context.colors.outline,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Executed',
                style: context.textTheme.labelLarge?.copyWith(
                  color: context.marketColors.gain,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(_when(order.executedAt, DateTime.now()), style: subtle),
            ],
          ),
        ],
      ),
    );
  }
}
