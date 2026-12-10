import 'package:equatable/equatable.dart';
import 'package:stock_trader/core/market_data/quote.dart';
import 'package:stock_trader/core/market_data/stock.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/models/ui_message.dart';
import 'package:stock_trader/core/result.dart';

import '../../domain/order_validator.dart';

enum SubmitStatus { idle, submitting, success }

class TradeState extends Equatable {
  const TradeState({
    required this.symbol,
    required this.side,
    this.stock,
    this.quote,
    this.quantityInput = '1',
    this.showErrors = false,
    this.balancePaise,
    this.heldQuantity,
    this.submitStatus = SubmitStatus.idle,
    this.executedOrder,
    this.message,
    this.loadError,
  });

  final String symbol;
  final OrderSide side;

  /// Null when [symbol] is not a known stock.
  final Stock? stock;

  /// Live quote for [symbol]; null until known.
  final Quote? quote;

  final String quantityInput;

  /// Validation messages are hidden until the user edits the quantity or
  /// tries to submit, so the ticket does not open with errors showing.
  final bool showErrors;

  final int? balancePaise;
  final int? heldQuantity;
  final SubmitStatus submitStatus;

  /// Set when an order succeeded, for the confirmation dialog.
  final Order? executedOrder;

  /// One-off error from a failed submission.
  final UiMessage? message;

  /// Problem that stops the ticket from working (unknown stock, storage).
  final String? loadError;

  Result<int> get parsedQuantity => OrderValidator.parseQuantity(quantityInput);

  int? get quantity => parsedQuantity.valueOrNull;

  /// quantity × live LTP. Shown on screen only; the order itself is priced
  /// again at submission.
  int? get projectedValuePaise {
    final q = quantity;
    final ltp = quote?.ltpPaise;
    return q == null || ltp == null ? null : q * ltp;
  }

  bool get isReady =>
      loadError == null &&
      quote != null &&
      balancePaise != null &&
      heldQuantity != null;

  /// The first problem with the order as it stands, or null if it can be
  /// placed.
  String? get validationError {
    final parsed = parsedQuantity;
    if (parsed case Err(:final failure)) return failure.message;
    if (!isReady) return null;
    return OrderValidator.checkAffordable(
      side: side,
      quantity: parsed.valueOrNull!,
      pricePaise: quote!.ltpPaise,
      balancePaise: balancePaise!,
      heldQuantity: heldQuantity!,
    )?.message;
  }

  bool get canSubmit =>
      isReady && submitStatus == SubmitStatus.idle && validationError == null;

  TradeState copyWith({
    String? symbol,
    OrderSide? side,
    Stock? Function()? stock,
    Quote? Function()? quote,
    String? quantityInput,
    bool? showErrors,
    int? Function()? balancePaise,
    int? Function()? heldQuantity,
    SubmitStatus? submitStatus,
    Order? Function()? executedOrder,
    UiMessage? message,
    String? Function()? loadError,
  }) => TradeState(
    symbol: symbol ?? this.symbol,
    side: side ?? this.side,
    stock: stock != null ? stock() : this.stock,
    quote: quote != null ? quote() : this.quote,
    quantityInput: quantityInput ?? this.quantityInput,
    showErrors: showErrors ?? this.showErrors,
    balancePaise: balancePaise != null ? balancePaise() : this.balancePaise,
    heldQuantity: heldQuantity != null ? heldQuantity() : this.heldQuantity,
    submitStatus: submitStatus ?? this.submitStatus,
    executedOrder: executedOrder != null ? executedOrder() : this.executedOrder,
    message: message ?? this.message,
    loadError: loadError != null ? loadError() : this.loadError,
  );

  @override
  List<Object?> get props => [
    symbol,
    side,
    stock,
    quote,
    quantityInput,
    showErrors,
    balancePaise,
    heldQuantity,
    submitStatus,
    executedOrder,
    message,
    loadError,
  ];
}
