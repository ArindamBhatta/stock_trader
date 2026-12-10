import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/models/order.dart';
import 'package:stock_trader/core/result.dart';
import 'package:stock_trader/core/wallet/wallet_repository.dart';

import '../../data/repositories/orders_repository.dart';

enum OrdersStatus { loading, loaded, failure }

class OrdersState extends Equatable {
  const OrdersState({
    this.status = OrdersStatus.loading,
    this.orders = const [],
    this.balancePaise,
    this.failureMessage,
    this.filter,
  });

  final OrdersStatus status;

  /// All orders, newest first.
  final List<Order> orders;

  /// Side filter; null shows all orders.
  final OrderSide? filter;

  List<Order> get visibleOrders => filter == null
      ? orders
      : [
          for (final o in orders)
            if (o.side == filter) o,
        ];

  final int? balancePaise;
  final String? failureMessage;

  OrdersState copyWith({
    OrdersStatus? status,
    List<Order>? orders,
    int? balancePaise,
    String? Function()? failureMessage,
    OrderSide? Function()? filter,
  }) => OrdersState(
    filter: filter != null ? filter() : this.filter,
    status: status ?? this.status,
    orders: orders ?? this.orders,
    balancePaise: balancePaise ?? this.balancePaise,
    failureMessage: failureMessage != null
        ? failureMessage()
        : this.failureMessage,
  );

  @override
  List<Object?> get props => [
    status,
    orders,
    balancePaise,
    failureMessage,
    filter,
  ];
}

/// ViewModel for the Orders tab: order history (with a Buy/Sell filter) and
/// available funds.
class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit(this._orders, this._wallet) : super(const OrdersState()) {
    _subscribe();
  }

  final OrdersRepository _orders;
  final WalletRepository _wallet;
  StreamSubscription<Result<List<Order>>>? _ordersSub;
  StreamSubscription<Result<int>>? _walletSub;

  void _subscribe() {
    _ordersSub?.cancel();
    _walletSub?.cancel();
    _ordersSub = _orders.watchOrders().listen((result) {
      switch (result) {
        case Ok(value: final orders):
          emit(
            state.copyWith(
              status: OrdersStatus.loaded,
              orders: orders,
              failureMessage: () => null,
            ),
          );
        case Err(:final failure):
          _fail(failure);
      }
    });
    _walletSub = _wallet.watchBalancePaise().listen((result) {
      switch (result) {
        case Ok(value: final balance):
          emit(state.copyWith(balancePaise: balance));
        case Err(:final failure):
          _fail(failure);
      }
    });
  }

  void _fail(Failure failure) => emit(
    state.copyWith(
      status: OrdersStatus.failure,
      failureMessage: () => failure.message,
    ),
  );

  void setFilter(OrderSide? side) => emit(state.copyWith(filter: () => side));

  void retry() {
    emit(state.copyWith(status: OrdersStatus.loading));
    _subscribe();
  }

  @override
  Future<void> close() async {
    await _ordersSub?.cancel();
    await _walletSub?.cancel();
    return super.close();
  }
}
