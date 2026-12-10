import 'package:equatable/equatable.dart';
import 'package:stock_trader/core/money/money.dart';

class Holding extends Equatable {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.investedPaise,
  });

  final String symbol;
  final int quantity;

  /// Total cost of the shares held (quantity × average cost, kept exact).
  final int investedPaise;

  /// Average cost per share, rounded half-up to a paisa.
  int get averagePricePaise =>
      quantity == 0 ? 0 : Money.roundDiv(investedPaise, quantity);

  @override
  List<Object?> get props => [symbol, quantity, investedPaise];
}
