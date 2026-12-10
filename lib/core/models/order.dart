import 'package:equatable/equatable.dart';

enum OrderSide {
  buy,
  sell;

  String get label => this == buy ? 'Buy' : 'Sell';

  static OrderSide fromName(String? name) =>
      OrderSide.values.firstWhere((s) => s.name == name, orElse: () => buy);
}

/// An executed order. Shared because the trading feature creates orders and
/// the orders feature lists them.
class Order extends Equatable {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.pricePaise,
    required this.valuePaise,
    required this.executedAt,
  });

  final int id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// Execution price: the LTP at the moment the order was submitted.
  final int pricePaise;

  /// quantity × price, in paise.
  final int valuePaise;
  final DateTime executedAt;

  @override
  List<Object?> get props => [
    id,
    symbol,
    side,
    quantity,
    pricePaise,
    valuePaise,
    executedAt,
  ];
}
