import 'package:equatable/equatable.dart';

import '../money/money.dart';

enum PriceDirection { up, down, unchanged }

// Holds the latest price and useful details such as:
// Last traded price
// Previous price
// Change from the opening price
// Session high and low
// Whether the latest move was up or down
class Quote extends Equatable {
  const Quote({
    required this.symbol,
    required this.ltpPaise,
    required this.previousPaise,
    required this.prevClosePaise,
    required this.highPaise,
    required this.lowPaise,
  });

  /// A quote that has not moved yet: every price equals [pricePaise].
  factory Quote.initial(String symbol, int pricePaise) => Quote(
    symbol: symbol,
    ltpPaise: pricePaise,
    previousPaise: pricePaise,
    prevClosePaise: pricePaise,
    highPaise: pricePaise,
    lowPaise: pricePaise,
  );

  final String symbol;

  /// Last traded price.
  final int ltpPaise;

  /// LTP before the latest tick; used for the up/down flash.
  final int previousPaise;

  /// Reference price for the day's change (the simulation's start price).
  final int prevClosePaise;

  final int highPaise;
  final int lowPaise;

  /// Change since the reference price, in paise.
  int get changePaise => ltpPaise - prevClosePaise;

  /// Change since the reference price, in basis points.
  int get changeBps => Money.ratioBps(changePaise, prevClosePaise);

  /// Direction of the latest tick.
  PriceDirection get lastMove => ltpPaise > previousPaise
      ? PriceDirection.up
      : ltpPaise < previousPaise
      ? PriceDirection.down
      : PriceDirection.unchanged;

  /// The quote after a new trade at [pricePaise].
  Quote withPrice(int pricePaise) => Quote(
    symbol: symbol,
    ltpPaise: pricePaise,
    previousPaise: ltpPaise,
    prevClosePaise: prevClosePaise,
    highPaise: pricePaise > highPaise ? pricePaise : highPaise,
    lowPaise: pricePaise < lowPaise ? pricePaise : lowPaise,
  );

  @override
  List<Object?> get props => [
    symbol,
    ltpPaise,
    previousPaise,
    prevClosePaise,
    highPaise,
    lowPaise,
  ];
}
