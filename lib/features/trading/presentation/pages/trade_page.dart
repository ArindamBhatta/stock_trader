import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/money/money.dart';
import 'package:stock_trader/core/theme/app_theme.dart';
import 'package:stock_trader/core/wallet/wallet_repository.dart';
import 'package:stock_trader/core/widgets/live_price.dart';
import 'package:stock_trader/core/widgets/stock_avatar.dart';

import '../../data/repositories/trading_repository.dart';
import '../../domain/place_order_usecase.dart';
import '../bloc/trade_cubit.dart';
import '../bloc/trade_state.dart';
import '../widgets/order_confirmation_dialog.dart';
import '../widgets/trade_stock_picker_sheet.dart';

/// Buy/Sell ticket. Opened as its own route on top of the tabs, with the
/// stock and side preselected from the query string.
class TradePage extends StatelessWidget {
  const TradePage({super.key, required this.symbol, required this.side});

  final String symbol;
  final OrderSide side;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => TradeCubit(
        symbol: symbol,
        side: side,
        placeOrder: context.read<PlaceOrderUseCase>(),
        market: context.read<MarketDataRepository>(),
        trading: context.read<TradingRepository>(),
        wallet: context.read<WalletRepository>(),
      ),
      child: const TradeView(),
    );
  }
}

class TradeView extends StatelessWidget {
  const TradeView({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<TradeCubit, TradeState>(
          listenWhen: (a, b) => b.message != null && a.message != b.message,
          listener: (context, state) => ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(state.message!.text),
                backgroundColor: context.colors.error,
              ),
            ),
        ),
        BlocListener<TradeCubit, TradeState>(
          listenWhen: (a, b) =>
              b.submitStatus == SubmitStatus.success &&
              a.submitStatus != SubmitStatus.success,
          listener: (context, state) async {
            await OrderConfirmationDialog.show(context, state.executedOrder!);
            if (context.mounted) context.pop();
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Buy / Sell'),
          titleTextStyle: context.textTheme.titleLarge,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              // Keeps the form readable on tablets and desktop.
              constraints: const BoxConstraints(maxWidth: 560),
              child: const _TradeForm(),
            ),
          ),
        ),
      ),
    );
  }
}

class _TradeForm extends StatefulWidget {
  const _TradeForm();

  @override
  State<_TradeForm> createState() => _TradeFormState();
}

class _TradeFormState extends State<_TradeForm> {
  late final TextEditingController _quantity = TextEditingController(
    text: context.read<TradeCubit>().state.quantityInput,
  );

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TradeCubit>();

    return BlocConsumer<TradeCubit, TradeState>(
      // Keep the text field in step when the − / + buttons change the value.
      listenWhen: (a, b) => b.quantityInput != _quantity.text,
      listener: (context, state) => _quantity.value = TextEditingValue(
        text: state.quantityInput,
        selection: TextSelection.collapsed(offset: state.quantityInput.length),
      ),
      builder: (context, state) {
        final isBuy = state.side == OrderSide.buy;
        final market = context.marketColors;
        final sideColor = isBuy ? market.gainFill : market.lossFill;
        final error = state.showErrors ? state.validationError : null;
        final submitting = state.submitStatus != SubmitStatus.idle;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.m,
                  AppSpace.xs,
                  AppSpace.m,
                  AppSpace.m,
                ),
                children: [
                  _StockHeader(state: state, enabled: !submitting),
                  if (state.loadError != null) ...[
                    const SizedBox(height: AppSpace.m),
                    _Banner(message: state.loadError!),
                  ],
                  const SizedBox(height: AppSpace.l),
                  _SideToggle(
                    side: state.side,
                    onChanged: submitting ? null : cubit.selectSide,
                  ),
                  const SizedBox(height: AppSpace.l),
                  Text('Quantity', style: context.textTheme.titleSmall),
                  const SizedBox(height: AppSpace.s),
                  TextField(
                    key: const ValueKey('quantity-field'),
                    controller: _quantity,
                    enabled: !submitting,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                      decimal: true,
                    ),
                    // Typing is not restricted to digits, so a negative or
                    // fractional entry gets a clear message instead of being
                    // silently dropped.
                    inputFormatters: [LengthLimitingTextInputFormatter(12)],
                    style: AppText.numeric(
                      context.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    decoration: InputDecoration(
                      hintText: '0',
                      errorText: error,
                      errorMaxLines: 3,
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: AppSpace.s),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _StepButton(
                              icon: Icons.remove,
                              tooltip: 'Decrease quantity',
                              onPressed: submitting
                                  ? null
                                  : () => cubit.stepQuantity(-1),
                            ),
                            const SizedBox(width: AppSpace.s),
                            _StepButton(
                              icon: Icons.add,
                              tooltip: 'Increase quantity',
                              onPressed: submitting
                                  ? null
                                  : () => cubit.stepQuantity(1),
                            ),
                          ],
                        ),
                      ),
                    ),
                    onChanged: cubit.quantityChanged,
                    onSubmitted: (_) => cubit.submit(),
                  ),
                  const SizedBox(height: AppSpace.l),
                  _OrderSummary(state: state),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.m,
                AppSpace.s,
                AppSpace.m,
                AppSpace.m,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Market order: fills at the last traded price at the '
                    'moment you submit.',
                    textAlign: TextAlign.center,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: context.colors.outline,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s),
                  FilledButton(
                    key: const ValueKey('submit-order'),
                    style: FilledButton.styleFrom(
                      backgroundColor: sideColor,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(54),
                    ),
                    onPressed: submitting || !state.isReady
                        ? null
                        : cubit.submit,
                    child: submitting
                        ? const SizedBox.square(
                            dimension: AppSpace.l,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text('${state.side.label} ${state.symbol}'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Avatar, symbol, company and live price. Tap to switch stock.
class _StockHeader extends StatelessWidget {
  const _StockHeader({required this.state, required this.enabled});

  final TradeState state;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final quote = state.quote;
    return InkWell(
      key: const ValueKey('stock-picker'),
      borderRadius: BorderRadius.circular(AppRadius.m),
      onTap: enabled
          ? () async {
              final cubit = context.read<TradeCubit>();
              final stocks = context.read<MarketDataRepository>().stocks;
              final symbol = await TradeStockPickerSheet.show(
                context,
                stocks: stocks,
                selected: state.symbol,
              );
              if (symbol != null) cubit.selectStock(symbol);
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s),
        child: Row(
          children: [
            StockAvatar(symbol: state.symbol, size: 48),
            const SizedBox(width: AppSpace.s + AppSpace.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.symbol,
                    style: context.textTheme.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'NSE · ${state.stock?.name ?? 'Unknown stock'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: context.colors.primary,
                          ),
                        ),
                      ),
                      if (enabled)
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: context.colors.primary,
                          semanticLabel: 'Change stock',
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (quote == null)
              const PriceUnavailable()
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FlashingPrice(
                    quote: quote,
                    style: context.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpace.s),
                    child: PriceChangeText(
                      quote: quote,
                      format: ChangeFormat.percent,
                      showArrow: true,
                      style: context.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Buy | Sell switch: the chosen side fills green or red.
class _SideToggle extends StatelessWidget {
  const _SideToggle({required this.side, required this.onChanged});

  final OrderSide side;
  final ValueChanged<OrderSide>? onChanged;

  @override
  Widget build(BuildContext context) {
    final market = context.marketColors;
    Widget segment(OrderSide value, Color color) {
      final selected = value == side;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            key: ValueKey('side-${value.name}'),
            behavior: HitTestBehavior.opaque,
            onTap: onChanged == null ? null : () => onChanged!(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? color : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.s + 2),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                value.label,
                style: context.textTheme.titleMedium?.copyWith(
                  color: selected ? Colors.white : context.colors.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpace.xs),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.m + 2),
      ),
      child: Row(
        children: [
          segment(OrderSide.buy, market.gainFill),
          segment(OrderSide.sell, market.lossFill),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.outlined(
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        side: BorderSide(color: context.colors.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.s),
        ),
      ),
      icon: Icon(icon, size: 20),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.state});

  final TradeState state;

  @override
  Widget build(BuildContext context) {
    String money(int? paise) => paise == null ? '—' : Money.formatInr(paise);
    final value = state.projectedValuePaise;
    final balance = state.balancePaise;
    final held = state.heldQuantity;

    final int? balanceAfter;
    if (value == null || balance == null) {
      balanceAfter = null;
    } else {
      balanceAfter = state.side == OrderSide.buy
          ? balance - value
          : balance + value;
    }

    final strong = context.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    final normal = context.textTheme.bodyLarge;
    final subtle = context.textTheme.bodyMedium?.copyWith(
      color: context.colors.onSurfaceVariant,
    );

    return Column(
      children: [
        _SummaryRow('Order Value', money(value), style: strong),
        _SummaryRow('Available Balance', money(balance), style: normal),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpace.s),
          child: Divider(),
        ),
        _SummaryRow('Shares held', held == null ? '—' : '$held', style: subtle),
        _SummaryRow(
          'Balance after order',
          balanceAfter == null || balanceAfter < 0
              ? '—'
              : Money.formatInr(balanceAfter),
          style: subtle,
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value, {required this.style});

  final String label;
  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs + 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: AppText.numeric(style)),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.m),
      decoration: BoxDecoration(
        color: context.colors.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.m),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: context.colors.onErrorContainer),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: context.colors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
