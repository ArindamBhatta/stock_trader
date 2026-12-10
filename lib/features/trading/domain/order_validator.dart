import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/money/money.dart';
import 'package:stock_trader/core/result.dart';

/// Order rules, kept out of widgets so they can be unit tested and are the
/// same on screen and at submission.
abstract final class OrderValidator {
  /// Largest quantity accepted in one order. It keeps quantity × price well
  /// inside 64-bit integers and catches typos like an extra zero.
  static const int maxQuantity = 100000;

  /// Parses the quantity typed by the user. Rejects empty input, non-numbers,
  /// negatives, fractions, zero and anything above [maxQuantity].
  static Result<int> parseQuantity(String input) {
    final text = input.trim();
    if (text.isEmpty) {
      return const Err(ValidationFailure('Enter a quantity.'));
    }
    if (!RegExp(r'^-?(\d+(\.\d*)?|\.\d+)$').hasMatch(text)) {
      return const Err(ValidationFailure('Quantity must be a number.'));
    }
    if (text.startsWith('-')) {
      return const Err(ValidationFailure('Quantity cannot be negative.'));
    }
    if (text.contains('.')) {
      return const Err(
        ValidationFailure('Quantity must be a whole number of shares.'),
      );
    }
    // Ignore leading zeros. More than 9 digits is over the limit anyway
    // (and could overflow int).
    final digits = text.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final value = digits.length > 9 ? null : int.parse(digits);
    if (value == null || value > maxQuantity) {
      return const Err(
        ValidationFailure(
          'Quantity cannot be more than $maxQuantity shares per order.',
        ),
      );
    }
    if (value == 0) {
      return const Err(
        ValidationFailure('Quantity must be greater than zero.'),
      );
    }
    return Ok(value);
  }

  /// Checks a valid quantity against the wallet (buy) or the holding (sell).
  /// Returns null if the order can be placed.
  static Failure? checkAffordable({
    required OrderSide side,
    required int quantity,
    required int pricePaise,
    required int balancePaise,
    required int heldQuantity,
  }) {
    switch (side) {
      case OrderSide.buy:
        final value = quantity * pricePaise;
        if (value > balancePaise) {
          return InsufficientFundsFailure(
            'Insufficient balance: this order needs '
            '${Money.formatInr(value)}, available '
            '${Money.formatInr(balancePaise)}.',
          );
        }
      case OrderSide.sell:
        if (heldQuantity == 0) {
          return const InsufficientHoldingsFailure(
            'You do not hold this stock, so you cannot sell it.',
          );
        }
        if (quantity > heldQuantity) {
          return InsufficientHoldingsFailure(
            'You can sell at most $heldQuantity '
            '${heldQuantity == 1 ? 'share' : 'shares'}.',
          );
        }
    }
    return null;
  }
}
