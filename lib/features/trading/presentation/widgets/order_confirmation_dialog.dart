import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/money/money.dart';
import 'package:stock_trader/core/theme/app_theme.dart';

class OrderConfirmationDialog extends StatelessWidget {
  const OrderConfirmationDialog({super.key, required this.order});

  final Order order;

  static Future<void> show(BuildContext context, Order order) =>
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => OrderConfirmationDialog(order: order),
      );

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final color = isBuy ? context.marketColors.gain : context.marketColors.loss;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: AppText.numeric(
              context.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    return AlertDialog(
      icon: Container(
        padding: const EdgeInsets.all(AppSpace.s + AppSpace.xs),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.12),
        ),
        child: Icon(Icons.check_rounded, color: color, size: AppSpace.xl),
      ),
      title: Text('${isBuy ? 'Bought' : 'Sold'} ${order.symbol}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row('Order no.', '#${order.id}'),
          row('Quantity', '${order.quantity}'),
          row('Executed price', Money.formatInr(order.pricePaise)),
          row(
            isBuy ? 'Amount debited' : 'Amount credited',
            Money.formatInr(order.valuePaise),
          ),
          row('Time', DateFormat('d MMM, h:mm:ss a').format(order.executedAt)),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpace.l,
        0,
        AppSpace.l,
        AppSpace.l,
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: isBuy
                  ? context.marketColors.gainFill
                  : context.marketColors.lossFill,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ),
      ],
    );
  }
}
