import 'package:equatable/equatable.dart';
import 'package:stock_trader/core/models/ui_message.dart';

import '../../data/models/watchlist.dart';

enum WatchlistStatus { loading, loaded, failure }

class WatchlistState extends Equatable {
  const WatchlistState({
    this.status = WatchlistStatus.loading,
    this.watchlists = const [],
    this.selectedId,
    this.failureMessage,
    this.message,
  });

  final WatchlistStatus status;
  final List<Watchlist> watchlists;
  final int? selectedId;

  /// Why loading failed (shown full screen with retry).
  final String? failureMessage;

  /// One-off feedback for a user action (shown as a snackbar).
  final UiMessage? message;

  Watchlist? get selected {
    for (final w in watchlists) {
      if (w.id == selectedId) return w;
    }
    return null;
  }

  WatchlistState copyWith({
    WatchlistStatus? status,
    List<Watchlist>? watchlists,
    int? Function()? selectedId,
    String? Function()? failureMessage,
    UiMessage? message,
  }) => WatchlistState(
    status: status ?? this.status,
    watchlists: watchlists ?? this.watchlists,
    selectedId: selectedId != null ? selectedId() : this.selectedId,
    failureMessage: failureMessage != null
        ? failureMessage()
        : this.failureMessage,
    message: message ?? this.message,
  );

  @override
  List<Object?> get props => [
    status,
    watchlists,
    selectedId,
    failureMessage,
    message,
  ];
}
