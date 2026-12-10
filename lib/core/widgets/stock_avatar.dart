import 'package:flutter/material.dart';

import '../theme/app_color.dart';

/// A round badge with the stock's initials. Real company logos are
/// trademarks and would need bundled assets, so each stock gets a stable
/// colour (picked from its symbol) and its first letters instead.
class StockAvatar extends StatelessWidget {
  const StockAvatar({super.key, required this.symbol, this.size = 40});

  final String symbol;
  final double size;

  static Color colorFor(String symbol) {
    var hash = 0;
    for (final unit in symbol.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return AppColors.avatarPalette[hash % AppColors.avatarPalette.length];
  }

  static String initialsOf(String symbol) =>
      symbol.length <= 2 ? symbol : symbol.substring(0, 2);

  @override
  Widget build(BuildContext context) {
    final color = colorFor(symbol);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Text(
          initialsOf(symbol),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.34,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
  }
}
