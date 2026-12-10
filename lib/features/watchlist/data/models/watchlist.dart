import 'package:equatable/equatable.dart';

class Watchlist extends Equatable {
  const Watchlist({
    required this.id,
    required this.name,
    required this.symbols,
  });

  final int id;
  final String name;

  /// Stock symbols in display order. Symbols are the identity of each row.
  final List<String> symbols;

  Watchlist copyWith({String? name, List<String>? symbols}) => Watchlist(
    id: id,
    name: name ?? this.name,
    symbols: symbols ?? this.symbols,
  );

  @override
  List<Object?> get props => [id, name, symbols];
}
