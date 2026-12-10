import 'package:equatable/equatable.dart';
import 'package:stock_trader/core/money/money.dart';

/// Quantity and total cost of a holding, in paise.
///
/// We store the **total invested amount** instead of an average price. The
/// weighted average from the brief,
///
///     newAvg = (oldQty × oldAvg + newQty × newPrice) / (oldQty + newQty)
///
/// is exactly `(oldInvested + newQty × newPrice) / totalQty`. Keeping the
/// numerator as an integer means it is never rounded. The average is only
/// rounded (to the nearest paisa) when it is shown.
class Position extends Equatable {
  const Position({required this.quantity, required this.investedPaise});

  static const empty = Position(quantity: 0, investedPaise: 0);

  final int quantity;
  final int investedPaise;

  /// Average cost per share, rounded half-up to a paisa, for display.
  int get averagePricePaise =>
      quantity == 0 ? 0 : Money.roundDiv(investedPaise, quantity);

  @override
  List<Object?> get props => [quantity, investedPaise];
}

abstract final class PositionMath {
  /// Position after buying [quantity] shares at [pricePaise] each.
  static Position buy(Position current, int quantity, int pricePaise) {
    _checkQuantity(quantity);
    return Position(
      quantity: current.quantity + quantity,
      investedPaise: current.investedPaise + quantity * pricePaise,
    );
  }

  /// Position after selling [quantity] shares. Selling does not change the
  /// average cost of the shares that are left, so the cost removed is the
  /// sold share of the total cost. Selling everything removes the whole
  /// cost, so a closed position never leaves a stray paisa behind.
  static Position sell(Position current, int quantity) {
    _checkQuantity(quantity);
    if (quantity > current.quantity) {
      throw ArgumentError.value(quantity, 'quantity', 'more than held');
    }
    if (quantity == current.quantity) return Position.empty;
    final costRemoved = Money.roundDiv(
      current.investedPaise * quantity,
      current.quantity,
    );
    return Position(
      quantity: current.quantity - quantity,
      investedPaise: current.investedPaise - costRemoved,
    );
  }

  static void _checkQuantity(int quantity) {
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'must be positive');
    }
  }
}
