import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'market_data_repository.dart';
import 'price_history.dart';
import 'quote.dart';

class QuotesState extends Equatable {
  const QuotesState(this.quotes, {this.histories = const {}});

  final Map<String, Quote> quotes;

  /// Recent prices per symbol, for sparklines and charts.
  final Map<String, PriceHistory> histories;

  Quote? operator [](String symbol) => quotes[symbol];

  @override
  List<Object?> get props => [quotes, histories];
}

/// The central price state for the UI, provided once at the app root.
///
/// Widgets never listen to all of it. Each price widget uses
/// `BlocSelector<QuotesCubit, QuotesState, Quote?>` to pick out **one**
/// symbol, and `Quote` is `Equatable`. So on each tick only the widgets whose
/// stock changed rebuild, and the lists around them do not.
class QuotesCubit extends Cubit<QuotesState> {
  QuotesCubit(MarketDataRepository repository)
    : super(QuotesState(repository.snapshot, histories: repository.histories)) {
    // The repository updates histories before it broadcasts quotes, so
    // reading them here gives the matching snapshot.
    _subscription = repository.watchQuotes().listen(
      (quotes) => emit(QuotesState(quotes, histories: repository.histories)),
    );
  }

  late final StreamSubscription<Map<String, Quote>> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
