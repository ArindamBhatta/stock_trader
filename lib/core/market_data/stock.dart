import 'package:equatable/equatable.dart';

/// A tradable stock. The [symbol] is its identity everywhere in the app
/// (database rows, price subscriptions, widget keys). List positions are
/// never used to identify a stock.
class Stock extends Equatable {
  const Stock({
    required this.symbol,
    required this.name,
    required this.sector,
    required this.initialPricePaise,
  });

  final String symbol;
  final String name;

  /// Used for the sector filters on the Market tab.
  final String sector;

  /// Opening reference price ("previous close") for the simulation, in paise.
  final int initialPricePaise;

  @override
  List<Object?> get props => [symbol, name, sector, initialPricePaise];
}

/// The 10 stocks available in the app, with realistic starting prices.
///
/// Reference data is a compile-time constant: it is typed, needs no parsing
/// or loading step, and cannot fail at runtime.
const List<Stock> kStocks = [
  Stock(
    symbol: 'RELIANCE',
    name: 'Reliance Industries',
    sector: 'Energy',
    initialPricePaise: 142050,
  ),
  Stock(
    symbol: 'TCS',
    name: 'Tata Consultancy Services',
    sector: 'IT',
    initialPricePaise: 312540,
  ),
  Stock(
    symbol: 'INFY',
    name: 'Infosys',
    sector: 'IT',
    initialPricePaise: 155820,
  ),
  Stock(
    symbol: 'HDFCBANK',
    name: 'HDFC Bank',
    sector: 'Banking',
    initialPricePaise: 98765,
  ),
  Stock(
    symbol: 'ICICIBANK',
    name: 'ICICI Bank',
    sector: 'Banking',
    initialPricePaise: 139480,
  ),
  Stock(
    symbol: 'SBIN',
    name: 'State Bank of India',
    sector: 'Banking',
    initialPricePaise: 85215,
  ),
  Stock(symbol: 'ITC', name: 'ITC', sector: 'FMCG', initialPricePaise: 41290),
  Stock(
    symbol: 'LT',
    name: 'Larsen & Toubro',
    sector: 'Infra',
    initialPricePaise: 371260,
  ),
  Stock(
    symbol: 'BHARTIARTL',
    name: 'Bharti Airtel',
    sector: 'Telecom',
    initialPricePaise: 201435,
  ),
  Stock(
    symbol: 'AXISBANK',
    name: 'Axis Bank',
    sector: 'Banking',
    initialPricePaise: 115670,
  ),
];
