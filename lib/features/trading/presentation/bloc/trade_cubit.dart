import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/market_data/market_data_repository.dart';
import 'package:stock_trader/core/market_data/quote.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/models/ui_message.dart';
import 'package:stock_trader/core/result.dart';
import 'package:stock_trader/core/wallet/wallet_repository.dart';

import '../../data/repositories/trading_repository.dart';
import '../../domain/order_validator.dart';
import '../../domain/place_order_usecase.dart';
import 'trade_state.dart';

/// ViewModel for the Buy/Sell ticket.
///
/// It follows the live LTP, wallet balance and held quantity, so the
/// projected value and the validation update while the user types or the
/// price moves. All subscriptions are cancelled in [close].
class TradeCubit extends Cubit<TradeState> {
  TradeCubit({
    required String symbol,
    required OrderSide side,
    required this._placeOrder,
    required this._market,
    required this._trading,
    required WalletRepository wallet,
  }) : super(TradeState(symbol: symbol, side: side)) {
    _walletSub = wallet.watchBalancePaise().listen(_onBalance);
    _watchSymbol(symbol);
  }

  final PlaceOrderUseCase _placeOrder;
  final MarketDataRepository _market;
  final TradingRepository _trading;

  late final StreamSubscription<Result<int>> _walletSub;
  StreamSubscription<Quote>? _quoteSub;
  StreamSubscription<Result<int>>? _heldSub;
  int _messageId = 0;

  void _watchSymbol(String symbol) {
    _quoteSub?.cancel();
    _heldSub?.cancel();
    switch (_market.stock(symbol)) {
      case Err(:final failure):
        emit(
          state.copyWith(
            symbol: symbol,
            stock: () => null,
            quote: () => null,
            heldQuantity: () => null,
            loadError: () => failure.message,
          ),
        );
      case Ok(value: final stock):
        emit(
          state.copyWith(
            symbol: symbol,
            stock: () => stock,
            quote: () => _market.latestQuote(symbol).valueOrNull,
            heldQuantity: () => null,
            loadError: () => null,
          ),
        );
        _quoteSub = _market
            .watchQuote(symbol)
            .listen((quote) => emit(state.copyWith(quote: () => quote)));
        _heldSub = _trading.watchHeldQuantity(symbol).listen((result) {
          switch (result) {
            case Ok(value: final held):
              emit(state.copyWith(heldQuantity: () => held));
            case Err(:final failure):
              emit(state.copyWith(loadError: () => failure.message));
          }
        });
    }
  }

  void _onBalance(Result<int> result) {
    switch (result) {
      case Ok(value: final balance):
        emit(state.copyWith(balancePaise: () => balance));
      case Err(:final failure):
        emit(state.copyWith(loadError: () => failure.message));
    }
  }

  void selectStock(String symbol) {
    if (symbol == state.symbol) return;
    _watchSymbol(symbol);
  }

  void selectSide(OrderSide side) => emit(state.copyWith(side: side));

  void quantityChanged(String input) =>
      emit(state.copyWith(quantityInput: input, showErrors: true));

  /// For the − / + buttons. Starts from 0 if the current input is invalid.
  void stepQuantity(int delta) {
    final current = state.quantity ?? 0;
    final next = (current + delta).clamp(1, OrderValidator.maxQuantity);
    emit(state.copyWith(quantityInput: '$next', showErrors: true));
  }

  Future<void> submit() async {
    if (state.submitStatus != SubmitStatus.idle) return; // no double submit
    final quantity = state.quantity;
    if (!state.canSubmit || quantity == null) {
      emit(state.copyWith(showErrors: true));
      return;
    }

    emit(state.copyWith(submitStatus: SubmitStatus.submitting));
    final result = await _placeOrder(
      symbol: state.symbol,
      side: state.side,
      quantity: quantity,
    );
    // The user may have left the screen while the order was running. The
    // order is still saved (it shows in Orders), but this cubit is gone.
    if (isClosed) return;

    switch (result) {
      case Ok(value: final order):
        emit(
          state.copyWith(
            submitStatus: SubmitStatus.success,
            executedOrder: () => order,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            submitStatus: SubmitStatus.idle,
            message: UiMessage(++_messageId, failure.message),
          ),
        );
    }
  }

  @override
  Future<void> close() async {
    await _walletSub.cancel();
    await _quoteSub?.cancel();
    await _heldSub?.cancel();
    return super.close();
  }
}
