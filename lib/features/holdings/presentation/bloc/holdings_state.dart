import 'package:equatable/equatable.dart';

import '../../data/models/holding.dart';
import '../../domain/holdings_math.dart';

enum HoldingsStatus { loading, loaded, failure }

class HoldingsState extends Equatable {
  const HoldingsState({
    this.status = HoldingsStatus.loading,
    this.holdings = const {},
    this.order = const [],
    this.sort = HoldingsSort.pnl,
    this.failureMessage,
  });

  final HoldingsStatus status;

  /// Holdings keyed by symbol. Rows select their own entry from here.
  final Map<String, Holding> holdings;

  /// Symbols in the current sort order. This changes only when the order
  /// itself changes, so the list rebuilds only then and not on every tick.
  final List<String> order;

  final HoldingsSort sort;
  final String? failureMessage;

  HoldingsState copyWith({
    HoldingsStatus? status,
    Map<String, Holding>? holdings,
    List<String>? order,
    HoldingsSort? sort,
    String? Function()? failureMessage,
  }) => HoldingsState(
    status: status ?? this.status,
    holdings: holdings ?? this.holdings,
    order: order ?? this.order,
    sort: sort ?? this.sort,
    failureMessage: failureMessage != null
        ? failureMessage()
        : this.failureMessage,
  );

  @override
  List<Object?> get props => [status, holdings, order, sort, failureMessage];
}
